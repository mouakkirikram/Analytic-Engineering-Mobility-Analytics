with rename_columns as (
    select
        -- noqa: disable=RF06
        "Customer ID" as customer_id,
        "User ID" as user_id,
        "First Name" as first_name,
        "Last Name" as last_name,
        "Email" as email,
        "Phone Number" as phone_number,
        "Date Joined" as date_joined,
        "Home Address" as home_address,
        "Work Address" as work_address,
        "Device" as device,
        "Acquisition Channel" as acquisition_channel,
        "Preferred Language" as preferred_language,
        "Account Status" as account_status
    from {{ source('raw', 'users') }}
),

processed_data as (
    select
        customer_id,
        user_id,
        trim(first_name) as first_name,
        trim(last_name) as last_name,
        trim(email) as email,
        phone_number,
        try_strptime(date_joined, '%Y-%m-%d %H:%M:%S') as date_joined,
        trim(home_address) as home_address,
        trim(work_address) as work_address,
        trim(device) as device,
        trim(acquisition_channel) as acquisition_channel,
        trim(preferred_language) as preferred_language,
        trim(account_status) as account_status
    from rename_columns
)

select *
from processed_data
