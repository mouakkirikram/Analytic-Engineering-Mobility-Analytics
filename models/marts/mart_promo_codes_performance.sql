{{ config(materialized='external', location='data/data_output/mart_promo_codes_performance.csv') }}

-- One row per promo code (every code, used or not), over the whole period.
-- A "use" is a booking with the code, whatever its status. Money columns only
-- count billed bookings (payment_status paid or invoiced), as in the revenue marts.

with promo_bookings as (
    select
        booking_id,
        user_id,
        discount_code,
        booking_status,
        booked_at,
        promo_valid_at_booking,
        max_uses_per_user,
        customer_type,
        payment_status in ('paid', 'invoiced') as is_billed,
        initial_price,
        discount_amount,
        paid_amount
    from {{ ref('int_bookings_enriched') }}
    where discount_code is not null
),

user_uses as (
    -- Uses per user and code, to find users who went over max_uses_per_user
    -- (max_uses_per_user is already on each booking in int_bookings_enriched)
    select
        discount_code,
        user_id,
        any_value(max_uses_per_user) as max_uses_per_user,
        count(*) as count_uses
    from promo_bookings
    {{ dbt_utils.group_by(2) }}
),

code_usage as (
    select
        discount_code,
        count(distinct booking_id) as count_uses,
        count(distinct booking_id) filter (where booking_status = 'completed') as count_completed_uses,
        count(distinct booking_id) filter (where booking_status = 'cancelled') as count_cancelled_uses,
        count(distinct booking_id) filter (where not promo_valid_at_booking) as count_uses_outside_validity,
        count(distinct user_id) as count_users,
        count(distinct user_id) filter (where customer_type = 'B2C') as count_b2c_users,
        count(distinct user_id) filter (where customer_type = 'B2B') as count_b2b_users,
        min(booked_at) as first_used_at,
        max(booked_at) as last_used_at,
        round(coalesce(sum(initial_price) filter (where is_billed), 0), 2) as total_gross_amount,
        round(coalesce(sum(discount_amount) filter (where is_billed), 0), 2) as total_discount_amount,
        coalesce(sum(paid_amount) filter (where is_billed), 0) as total_paid_amount
    from promo_bookings
    {{ dbt_utils.group_by(1) }}
),

over_limit as (
    select
        discount_code,
        count(*) as count_users_over_max_uses
    from user_uses
    where count_uses > max_uses_per_user
    {{ dbt_utils.group_by(1) }}
)

select
    p.discount_code,
    p.campaign,
    p.discount_type,
    p.discount_value,
    p.target_audience,
    p.valid_from,
    p.valid_to,
    date_diff('day', p.valid_from, p.valid_to) + 1 as validity_days,
    p.max_uses_per_user,
    coalesce(u.count_uses, 0) as count_uses,
    coalesce(u.count_completed_uses, 0) as count_completed_uses,
    coalesce(u.count_cancelled_uses, 0) as count_cancelled_uses,
    coalesce(u.count_uses_outside_validity, 0) as count_uses_outside_validity,
    coalesce(u.count_users, 0) as count_users,
    coalesce(u.count_b2c_users, 0) as count_b2c_users,
    coalesce(u.count_b2b_users, 0) as count_b2b_users,
    coalesce(o.count_users_over_max_uses, 0) as count_users_over_max_uses,
    u.first_used_at,
    u.last_used_at,
    coalesce(u.total_gross_amount, 0) as total_gross_amount,
    coalesce(u.total_discount_amount, 0) as total_discount_amount,
    coalesce(u.total_paid_amount, 0) as total_paid_amount,
    round(u.total_discount_amount / nullif(u.total_gross_amount, 0), 4) as discount_rate,
    round(1.0 * u.count_uses / nullif(u.count_users, 0), 2) as avg_uses_per_user,
    round(1.0 * u.count_completed_uses / nullif(u.count_uses, 0), 4) as completion_rate
from {{ ref('stg_promo_codes') }} as p
left join code_usage as u
    on p.discount_code = u.discount_code
left join over_limit as o
    on p.discount_code = o.discount_code
