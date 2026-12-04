select
    npi,
    total_payment_amount,
    meals_amount + travel_amount + speaking_consulting_amount
        + education_grants_amount + royalty_ownership_amount + other_amount
        as sum_of_groups
from {{ ref('int_payments_per_provider') }}
where meals_amount + travel_amount + speaking_consulting_amount
    + education_grants_amount + royalty_ownership_amount + other_amount
    != total_payment_amount