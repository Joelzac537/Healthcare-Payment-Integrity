select npi, is_excluded, exclusion_points
from {{ ref('fct_provider_risk_score') }}
where is_excluded and exclusion_points != 20