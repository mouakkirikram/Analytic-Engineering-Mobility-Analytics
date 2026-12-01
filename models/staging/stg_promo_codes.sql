with rename_columns as (
    select
        -- noqa: disable=RF06
        "Discount Code" as discount_code,
        "Discount Type" as discount_type,
        "Discount Value" as discount_value,
        "Valid From" as valid_from,
        "Valid To" as valid_to,
        "Target Audience" as target_audience,
        "Campaign" as campaign,
        "Max Uses Per User" as max_uses_per_user
    from {{ source('raw', 'promo_codes') }}
),

processed_data as (
    select
        upper(trim(discount_code)) as discount_code,
        lower(trim(discount_type)) as discount_type,
        cast(discount_value as decimal(10, 2)) as discount_value,
        cast(valid_from as date) as valid_from,
        cast(valid_to as date) as valid_to,
        lower(trim(target_audience)) as target_audience,
        trim(campaign) as campaign,
        cast(max_uses_per_user as integer) as max_uses_per_user
    from rename_columns
)

select *
from processed_data
