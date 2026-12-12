{{ config(materialized='external', location='data/data_output/int_users_enriched.csv') }}

with validated_bookings as (
    select
        user_id,
        actual_pickup_at,
        date_trunc('week', actual_pickup_at) as week_ride,
        date_trunc('month', actual_pickup_at) as month_ride,
        busline_id,
        busline_name
    from {{ ref('stg_bookings') }}
    where
        booking_status = 'completed'
        and actual_pickup_at is not null
),


user_bookings_stats as (
    select
        user_id,
        min(actual_pickup_at) as date_first_ride,
        min(week_ride) as week_first_ride,
        min(month_ride) as month_first_ride,
        max(actual_pickup_at) as date_last_ride,
        max(week_ride) as week_last_ride,
        max(month_ride) as month_last_ride,
        count(*) as count_confirmed_rides,
        sum(case when actual_pickup_at >= current_timestamp - interval 30 day then 1 else 0 end) as count_confirmed_rides_last_30_days,
        arg_min(busline_id, actual_pickup_at) as busline_id_first_ride,
        arg_min(busline_name, actual_pickup_at) as busline_name_first_ride,
        arg_max(busline_id, actual_pickup_at) as busline_id_last_ride,
        arg_max(busline_name, actual_pickup_at) as busline_name_last_ride
    from validated_bookings
    {{ dbt_utils.group_by(1) }}
),

user_engagement_stats as (

    select
        b.user_id,
        sum(case when date_diff('day', s.date_first_ride, b.actual_pickup_at) = 0 then 1 else 0 end) as count_bookings_1st_day,
        -- Calendar week of first ride
        sum(case when date_diff('day', s.week_first_ride, b.week_ride) = 0 then 1 else 0 end) as count_bookings_1st_week,
        sum(case when date_diff('day', s.week_first_ride, b.week_ride) = 7 then 1 else 0 end) as count_bookings_2nd_week,
        -- First 7 and 30 days after first ride
        sum(case when date_diff('day', s.date_first_ride, b.actual_pickup_at) between 1 and 7 then 1 else 0 end) as count_bookings_next_7_days,
        sum(case when date_diff('day', s.date_first_ride, b.actual_pickup_at) between 1 and 30 then 1 else 0 end) as count_bookings_next_30_days
    from validated_bookings as b
    inner join user_bookings_stats as s
        on b.user_id = s.user_id
    {{ dbt_utils.group_by(1) }}
)


select
    -- User information
    u.user_id,
    u.first_name,
    u.last_name,
    u.email,
    u.phone_number,
    u.date_joined,
    u.home_address,
    u.work_address,
    u.device,
    u.acquisition_channel,
    u.preferred_language,
    u.account_status,

    -- Customer information
    c.customer_id,
    c.customer_type,
    c.company_name,
    c.industry,
    c.contract_start_date,
    c.contract_discount_rate,
    c.billing_mode,
    c.account_manager,
    c.contracted_employees,
    c.created_at,

    -- Basic booking statistics
    s.date_first_ride,
    s.week_first_ride,
    s.month_first_ride,
    s.date_last_ride,
    s.week_last_ride,
    s.month_last_ride,
    coalesce(s.count_confirmed_rides, 0) as count_confirmed_rides,
    --coalesce(s.count_confirmed_rides_last_30_days, 0) as count_confirmed_rides_last_30_days,

    s.busline_id_first_ride,
    s.busline_name_first_ride,
    s.busline_id_last_ride,
    s.busline_name_last_ride,

    -- First-use engagement statistics
    coalesce(e.count_bookings_1st_day, 0) as count_bookings_1st_day,
    coalesce(e.count_bookings_1st_week, 0) as count_bookings_1st_week,
    coalesce(e.count_bookings_2nd_week, 0) as count_bookings_2nd_week,
    coalesce(e.count_bookings_next_7_days, 0) as count_bookings_next_7_days,
    coalesce(e.count_bookings_next_30_days, 0) as count_bookings_next_30_days

from {{ ref('stg_users') }} as u

left join {{ ref('stg_customers') }} as c
    on u.customer_id = c.customer_id

left join user_bookings_stats as s
    on u.user_id = s.user_id

left join user_engagement_stats as e
    on u.user_id = e.user_id
