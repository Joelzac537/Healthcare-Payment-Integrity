with prescribers as (
    select
        npi,
        specialty,
        state,
        total_drug_cost,
        total_claims,
        total_claims >= 50 as is_eligible,
        total_beneficiaries,
        avg_beneficiary_risk_score,
        safe_divide(total_drug_cost, total_beneficiaries) as cost_per_beneficiary,
        safe_divide(total_drug_cost, total_claims) as cost_per_claim,
        safe_divide(brand_claims, brand_claims + generic_claims) as brand_share
    from {{ ref('stg_part_d_prescribers') }}
),

peers as (
    select
        *,
        avg(cost_per_claim)    over (partition by specialty, is_eligible) as specialty_avg_cost_per_claim,
        stddev(cost_per_claim) over (partition by specialty, is_eligible) as specialty_stddev_cost_per_claim,
        count(cost_per_claim)  over (partition by specialty, is_eligible) as specialty_peer_count,
        percent_rank() over (partition by specialty, is_eligible order by cost_per_claim) as specialty_percent_rank
    from prescribers
),

final as (
    select
        * except (specialty_percent_rank),
        case
            when is_eligible and specialty_peer_count >= 30
                then safe_divide(cost_per_claim - specialty_avg_cost_per_claim,
                                 specialty_stddev_cost_per_claim)
        end as cost_per_claim_zscore,
        case
            when is_eligible and specialty_peer_count >= 30
                then specialty_percent_rank
        end as cost_per_claim_percentile
    from peers
)

select * from final