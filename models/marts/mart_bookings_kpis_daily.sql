{{ config(materialized='external', location='data/data_output/mart_bookings_kpis_daily.csv') }}

select
    cast(scheduled_pickup_at as date) as date_ride,
    case
        when dayofweek(scheduled_pickup_at) in (0, 6) then 'weekend'
        else 'weekday'
    end as day_type,
    busline_id,
    busline_name,
    customer_type,
    count(distinct booking_id) as count_bookings,
    count(distinct case when booking_status = 'completed' then booking_id end) as count_completed_bookings,
    count(distinct case when booking_status = 'cancelled' then booking_id end) as count_cancelled_bookings,
    count(distinct case when booking_status = 'no_show' then booking_id end) as count_no_show_bookings,
    count(distinct user_id) as count_users,
    round(1.0 * count_completed_bookings / nullif(count_bookings, 0), 4) as completion_rate,
    round(1.0 * count_cancelled_bookings / nullif(count_bookings, 0), 4) as cancellation_rate,
    round(1.0 * count_no_show_bookings / nullif(count_bookings, 0), 4) as no_show_rate,
    round(1.0 * count_bookings / nullif(count_users, 0), 2) as avg_bookings_per_user
from {{ ref('int_bookings_enriched') }}
{{ dbt_utils.group_by(5) }}
