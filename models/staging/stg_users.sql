with rename_columns as (
    select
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
    from {{ source('raw', 'users')}}
),

processed_data as (
    select
        customer_id,
        user_id,
        first_name,
        last_name,
        email,
        phone_number,
        try_strptime(date_joined, '%Y-%m-%d %H:%M:%S') as date_joined,
        home_address,
        work_address,
        device,
        acquisition_channel,
        preferred_language,
        account_status
    from rename_columns
)
select *
from processed_data
