with payments as(
    select * from {{ ref('stg_open_payments') }} where npi is not null
),
payments_with_group as (
    select
        payments.*,
        nature_groups.nature_group
    from payments
    left join {{ ref('payment_nature_groups') }} as nature_groups
        on payments.payment_nature = nature_groups.payment_nature
),
aggregated as(
    select 
    npi,
    sum(payment_amount) as total_payment_amount,
    count(*) as payment_record_count,
    count(distinct manufacturer_id) as manufacturer_count,
    logical_or(has_ownership_interest) as has_any_ownership_interest,
    min(payment_date) as first_payment_date,
    max(payment_date) as last_payment_date,
    sum(case when nature_group = 'meals' then payment_amount else 0 end) as meals_amount,
    sum(case when nature_group = 'travel' then payment_amount else 0 end) as travel_amount,
    sum(case when nature_group = 'speaking_consulting' then payment_amount else 0 end) as speaking_consulting_amount,
    sum(case when nature_group = 'education_grants' then payment_amount else 0 end) as education_grants_amount,
    sum(case when nature_group = 'royalty_ownership' then payment_amount else 0 end) as royalty_ownership_amount,
    sum(case when nature_group = 'other' then payment_amount else 0 end) as other_amount
    from payments_with_group  group by npi
)

select * from aggregated