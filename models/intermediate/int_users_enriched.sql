with validated_bookings as (
    select
        user_id,
        actual_pickup_at,
        date_trunc('week', actual_pickup_at) as week_ride, -- Monday's date of the week
        date_trunc('month', actual_pickup_at) as month_ride, -- 01 of the month
        busline_id,
        busline_name
    from {{ ref('stg_bookings')}}
    where booking_status in ('completed', 'no_show')
        and payment_status in ('paid', 'invoiced')
    order by actual_pickup_at
),

user_bookings_stats as (
    select
        user_id,
        min(actual_pickup_at) as date_first_ride,
        min(week_ride) as week_first_ride,
        min(month_ride) as month_first_ride,
        max(date_ride) as date_last_ride,
        max(week_ride) as week_last_ride,
        max(month_ride) as month_last_ride,
        count(*) as count_confirmed_rides,
        sum(case when date_diff('day', actual_pickup_at, today()) <= 30 then 1 else 0 end) as count_confirmed_rides_last_30_days,
        first(busline_id) as busline_id_first_ride,
        first(busline_name) as busline_name_first_ride,
        last(busline_id) as busline_id_last_ride,
        last(busline_name) as busline_name_last_ride
    from validated_bookings
    {{ dbt_utils.group_by(1) }}
)

select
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
    -- Basic users bookings stats
    user_bookings_stats.date_first_ride,
    user_bookings_stats.week_first_ride,
    user_bookings_stats.month_first_ride,
    user_bookings_stats.date_last_ride,
    user_bookings_stats.week_last_ride,
    user_bookings_stats.month_last_ride,
    user_bookings_stats.count_confirmed_rides,
    user_bookings_stats.count_confirmed_rides_last_30_days,
    user_bookings_stats.busline_id_first_ride,
    user_bookings_stats.busline_name_first_ride,
    user_bookings_stats.busline_id_last_ride,
    user_bookings_stats.busline_name_last_ride
from {{ ref('stg_users') }} as u
left join {{ ref('stg_customers') }} as c
    on u.customer_id = c.customer_id
left join user_bookings_stats
    on u.user_id = user_bookings_stats.user_id
