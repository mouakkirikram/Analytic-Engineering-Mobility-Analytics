{{ config(materialized='external', location='data/data_output/mart_promo_usage_monthly.csv') }}

-- How much promo codes weigh each month, per customer type.
-- One row per month (of the scheduled pickup) and customer type.
-- Booking counts include every status; money columns only billed bookings
-- (payment_status paid or invoiced), as in the revenue marts.

with bookings as (
    select
        booking_id,
        user_id,
        discount_code,
        has_promo,
        coalesce(customer_type, 'UNKNOWN') as customer_type,
        cast(month_ride as date) as month_ride,
        payment_status in ('paid', 'invoiced') as is_billed,
        initial_price,
        discount_amount
    from {{ ref('int_bookings_enriched') }}
)

select
    month_ride,
    customer_type,
    count(distinct booking_id) as count_bookings,
    count(distinct booking_id) filter (where has_promo) as count_promo_bookings,
    count(distinct user_id) filter (where has_promo) as count_promo_users,
    count(distinct discount_code) as count_codes_used,
    round(coalesce(sum(initial_price) filter (where is_billed), 0), 2) as total_gross_amount,
    round(coalesce(sum(discount_amount) filter (where is_billed and has_promo), 0), 2) as total_discount_amount,
    round(1.0 * count_promo_bookings / nullif(count_bookings, 0), 4) as promo_booking_rate,
    round(total_discount_amount / nullif(total_gross_amount, 0), 4) as discount_rate,
    round(total_discount_amount / nullif(count(distinct booking_id) filter (where has_promo and is_billed), 0), 2) as avg_discount_per_promo_booking
from bookings
{{ dbt_utils.group_by(2) }}
