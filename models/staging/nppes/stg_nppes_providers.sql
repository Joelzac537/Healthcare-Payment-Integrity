with source as(
    select * from {{ source('payment_integrity', 'nppes_providers')}}
),
renamed as(
    select
        nullif(trim(NPI),'') as npi,
        nullif(trim(Entity_Type_Code),'') as entity_type_code,
        upper(nullif(trim(Provider_Last_Name_Legal_Name),'')) as last_name,
        upper(nullif(trim(Provider_First_Name),'')) as first_name,
        upper(nullif(trim(Provider_Middle_Name),'')) as middle_name,
        nullif(trim(Provider_Credential_Text),'') as credentials,
        upper(nullif(trim(Provider_Business_Practice_Location_Address_City_Name),'')) as city,
        
        case
            when upper(trim(Provider_Business_Practice_Location_Address_State_Name)) = 'FLORIDA' then 'FL'
            when upper(trim(Provider_Business_Practice_Location_Address_State_Name)) = 'MASSACHUSETTS' then 'MA'
            else upper(trim(Provider_Business_Practice_Location_Address_State_Name))
        end as state,

        left(nullif(trim(Provider_Business_Practice_Location_Address_Postal_Code),''),5) as zip_code,
        parse_date('%m/%d/%Y', nullif(trim(Provider_Enumeration_Date),'')) as enumeration_date,
        parse_date('%m/%d/%Y', nullif(trim(Last_Update_Date),'')) as last_update_date,
        nullif(trim(NPI_Deactivation_Reason_Code),'') as deactivation_reason_code,
        parse_date('%m/%d/%Y', nullif(trim(NPI_Deactivation_Date),'')) as deactivation_date,
        parse_date('%m/%d/%Y', nullif(trim(NPI_Reactivation_Date),'')) as reactivation_date
    from source 

),
individuals as(
    select * from renamed
    where entity_type_code = '1'
),
taxonomy_long as (
    select
        nullif(trim(NPI), '') as npi,
        slot,
        taxonomy_code,
        primary_switch
    from source
    unpivot (
        (taxonomy_code, primary_switch)
        for slot in (
            {% for i in range(1, 16) %}
            (Healthcare_Provider_Taxonomy_Code_{{ i }}, Healthcare_Provider_Primary_Taxonomy_Switch_{{ i }}) as {{ i }}{% if not loop.last %},{% endif %}
            {% endfor %}
        )
    )
),
primary_taxonomy as(
 select
        npi,
        nullif(trim(taxonomy_code), '') as primary_taxonomy_code
    from taxonomy_long
    where trim(primary_switch) = 'Y'
),
final as(
        select
        individuals.*,
        primary_taxonomy.primary_taxonomy_code
    from individuals
    left join primary_taxonomy
        on individuals.npi = primary_taxonomy.npi
)

select * from final