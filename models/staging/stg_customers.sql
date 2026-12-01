with rename_columns as (
    select
        -- noqa: disable=RF06
        "Customer ID" as customer_id,
        "Customer Type" as customer_type,
        "Company Name" as company_name,
        "Industry" as industry,
        "Contract Start Date" as contract_start_date,
        "Contract Discount Rate" as contract_discount_rate,
        "Billing Mode" as billing_mode,
        "Account Manager" as account_manager,
        "Contracted Employees" as contracted_employees,
        "Created At" as created_at
    from {{ source('raw', 'customers') }}
),

processed_data as (
    select
        -- B2C rows have no contract: empty strings become NULL
        customer_id,
        upper(trim(customer_type)) as customer_type,
        nullif(trim(company_name), '') as company_name,
        nullif(trim(industry), '') as industry,
        try_cast(nullif(trim(contract_start_date), '') as date) as contract_start_date,
        try_cast(nullif(trim(contract_discount_rate), '') as decimal(5, 4)) as contract_discount_rate,
        lower(trim(billing_mode)) as billing_mode,
        nullif(trim(account_manager), '') as account_manager,
        try_cast(nullif(trim(contracted_employees), '') as integer) as contracted_employees,
        try_cast(nullif(trim(created_at), '') as timestamp) as created_at
    from rename_columns
)

select *
from processed_data
