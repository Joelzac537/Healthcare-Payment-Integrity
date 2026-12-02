with source as(
    select * from {{ source('payment_integrity','open_payments_general_2024') }}
),
renamed as(
    select
    nullif(trim(Record_ID),'') as record_id,
    nullif(trim(Change_Type),'') as change_type,
    cast(cast(nullif(trim(Program_Year),'') as numeric) as int64) as program_year,
    parse_date('%m/%d/%Y',nullif(trim(Payment_Publication_Date),'')) as publication_date,
    nullif(trim(Dispute_Status_for_Publication),'') as dispute_status,
    nullif(trim(Covered_Recipient_Type),'') as recipient_type,
    nullif(trim(Covered_Recipient_Profile_ID),'') as recipient_profile_id,
    nullif(trim(Covered_Recipient_NPI),'') as npi,
    upper(nullif(trim(Covered_Recipient_First_Name),'')) as first_name,
    upper(nullif(trim(Covered_Recipient_Last_Name),'')) as last_name,
    upper(nullif(trim(Recipient_City),'')) as city,
    nullif(trim(Recipient_State),'') as state,
    nullif(trim(Recipient_Zip_Code),'') as zip_code,
    nullif(trim(Covered_Recipient_Primary_Type_1),'') as primary_type,
    upper(nullif(trim(Covered_Recipient_Specialty_1),'')) as specialty,
    nullif(trim(Applicable_Manufacturer_or_Applicable_GPO_Making_Payment_ID),'') as manufacturer_id,
    nullif(trim(Applicable_Manufacturer_or_Applicable_GPO_Making_Payment_Name),'') as manufacturer_name,
    round(cast(nullif(trim(Total_Amount_of_Payment_USDollars),'') as numeric),2) as payment_amount,
    parse_date('%m/%d/%Y',nullif(trim(Date_of_Payment),'')) as payment_date,
    cast(cast(nullif(trim(Number_of_Payments_Included_in_Total_Amount),'') as numeric) as int64) as number_of_payments,
    nullif(trim(Form_of_Payment_or_Transfer_of_Value),'') as payment_form,
    nullif(trim(Nature_of_Payment_or_Transfer_of_Value),'') as payment_nature,
    nullif(trim(Physician_Ownership_Indicator),'') as has_ownership_interest,
    nullif(trim(Indicate_Drug_or_Biological_or_Device_or_Medical_Supply_1),'') as product_type,
    nullif(trim(Product_Category_or_Therapeutic_Area_1),'') as product_category,
    nullif(trim(Name_of_Drug_or_Biological_or_Device_or_Medical_Supply_1),'') as product_name
    from source
),
final as(
    select * except (has_ownership_interest),
    case
        when has_ownership_interest = 'Yes' then True
        when has_ownership_interest = 'No' then False
        else null
    end as has_ownership_interest,
    from renamed where recipient_type != 'Covered Recipient Teaching Hospital'
)

select * from final