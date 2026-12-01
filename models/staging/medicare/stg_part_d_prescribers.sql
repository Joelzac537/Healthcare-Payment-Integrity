with source as(
    select * from {{ source('payment_integrity', 'part_d_prescribers_2024') }}
),
renamed as(
    select
        nullif(trim(Prscrbr_NPI),'') as npi,
        nullif(upper(trim(Prscrbr_Last_Org_Name)),'') as last_name,
        nullif(upper(trim(Prscrbr_First_Name)),'') as first_name,
        nullif(upper(trim(Prscrbr_MI)),'') as middle_initial,
        nullif(trim(Prscrbr_Crdntls),'') as credentials,
        nullif(trim(Prscrbr_Ent_Cd),'') as entity_code,
        nullif(upper(trim(Prscrbr_City)),'') as city,
        nullif(trim(Prscrbr_State_Abrvtn),'') as state,
        nullif(trim(Prscrbr_Zip5),'') as zip_code,
        nullif(upper(trim(Prscrbr_Type)),'') as specialty,
        nullif(trim(Prscrbr_Type_Src),'') as specialty_source,
        CAST(CAST(nullif(trim(Tot_Clms),'') as numeric) as int64) as total_claims,
        round(cast(nullif(trim(Tot_30day_Fills), '') as numeric), 2) as total_30day_fills,
        CAST(CAST(nullif(trim(Tot_Day_Suply),'') as numeric) as int64) as total_day_supply,
        round(CAST(nullif(trim(Tot_Drug_Cst),'') as numeric),2) as total_drug_cost,
        CAST(CAST(nullif(trim(Tot_Benes),'') as numeric) as int64) as total_beneficiaries,
        CAST(nullif(trim(Bene_Avg_Risk_Scre),'') as float64) as avg_beneficiary_risk_score,
        CAST(CAST(nullif(trim(Brnd_Tot_Clms),'') as numeric) as int64) as brand_claims,
        CAST(CAST(nullif(trim(Gnrc_Tot_Clms),'') as numeric) as int64) as generic_claims,
        round(CAST(nullif(trim(Brnd_Tot_Drug_Cst),'') as numeric),2) as brand_drug_cost,
        round(CAST(nullif(trim(Gnrc_Tot_Drug_Cst),'') as numeric),2) as generic_drug_cost,
        nullif(trim(Brnd_Sprsn_Flag),'') as brand_suppression_flag,
        nullif(trim(Gnrc_Sprsn_Flag),'') as generic_suppression_flag,
        CAST(CAST(nullif(trim(Opioid_Tot_Clms),'') as numeric) as int64) as opioid_claims,
        CAST(nullif(trim(Opioid_Prscrbr_Rate),'') as float64) as opioid_prescribing_rate
    from source
),
final as(
    select * from renamed where entity_code = 'I'
)
select * from final