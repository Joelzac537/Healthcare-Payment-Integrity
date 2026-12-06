with prescribers as (
    select * from {{ ref('int_billing_vs_peers') }}
),

payments as (
    select * from {{ ref('int_payments_per_provider') }}
),

-- LEIE can have several rows per NPI: summarize to one row first, to avoid a fan-out
exclusions as (
    select
        npi,
        count(*)            as exclusion_count,
        min(exclusion_date) as first_exclusion_date,
        max(exclusion_date) as latest_exclusion_date
    from {{ ref('stg_leie_exclusions') }}
    where npi is not null
    group by npi
),

joined as (
    select
        p.npi,
        p.specialty,
        p.state,
        p.total_claims,
        p.total_drug_cost,
        p.cost_per_claim,
        p.cost_per_claim_zscore,
        p.cost_per_claim_percentile,
        p.cost_per_claim_percentile is not null          as is_prescribing_scored,

        pay.npi is not null                              as has_payments,
        coalesce(pay.total_payment_amount, 0)            as total_payment_amount,
        coalesce(pay.payment_record_count, 0)            as payment_record_count,
        coalesce(pay.manufacturer_count, 0)              as manufacturer_count,
        coalesce(pay.speaking_consulting_amount, 0)      as speaking_consulting_amount,
        coalesce(pay.royalty_ownership_amount, 0)        as royalty_ownership_amount,
        coalesce(pay.meals_amount, 0)                    as meals_amount,
        coalesce(pay.has_any_ownership_interest, false)  as has_any_ownership_interest,

        e.npi is not null                                as is_excluded,
        e.exclusion_count,
        e.first_exclusion_date,
        e.latest_exclusion_date
    from prescribers as p
    left join payments   as pay on p.npi = pay.npi
    left join exclusions as e   on p.npi = e.npi
),

with_payment_percentile as (
    select
        *,
        case
            when has_payments
                then percent_rank() over (partition by has_payments order by total_payment_amount)
        end as payment_percentile
    from joined
),

points as (
    select
        *,
        round(coalesce(payment_percentile, 0) * 40, 1)         as money_points,
        round(coalesce(cost_per_claim_percentile, 0) * 40, 1)  as prescribing_points,
        case when is_excluded then 20 else 0 end               as exclusion_points
    from with_payment_percentile
),

final as (
    select
        *,
        money_points + prescribing_points + exclusion_points  as risk_score
    from points
)

select
    *,
    rank() over (order by risk_score desc)                     as risk_rank,
    rank() over (partition by state order by risk_score desc)  as state_risk_rank
from final