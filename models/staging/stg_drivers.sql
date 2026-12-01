with rename_columns as (
    select
        -- noqa: disable=RF06
        "Driver ID" as driver_id,
        "First Name" as first_name,
        "Last Name" as last_name,
        "Phone Number" as phone_number,
        "Hire Date" as hire_date,
        "Termination Date" as termination_date,
        "Employment Type" as employment_type,
        "Home Busline ID" as home_busline_id,
        "Licence Category" as licence_category,
        "Years of Experience" as years_of_experience,
        "Vehicle ID" as vehicle_id,
        "Status" as status
    from {{ source('raw', 'drivers') }}
),

processed_data as (
    select
        driver_id,
        trim(first_name) as first_name,
        trim(last_name) as last_name,
        trim(phone_number) as phone_number,
        cast(hire_date as date) as hire_date,
        try_cast(nullif(trim(termination_date), '') as date) as termination_date,
        lower(trim(employment_type)) as employment_type,
        home_busline_id,
        upper(trim(licence_category)) as licence_category,
        cast(years_of_experience as integer) as years_of_experience,
        vehicle_id,
        lower(trim(status)) as status
    from rename_columns
)

select *
from processed_data
