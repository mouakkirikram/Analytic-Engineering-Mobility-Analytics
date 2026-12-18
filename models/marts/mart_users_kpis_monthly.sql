{{ config(materialized='external', location='data/data_output/mart_users_kpis_monthly.csv') }}

-- Monthly active riders by segment, split between new and returning riders.
-- A rider is a user with at least one completed ride in the month.

with rides as (
    select
        bookings.user_id,
        bookings.booking_id,
        bookings.paid_amount,
        bookings.customer_type,
        bookings.month_ride,
        user_stats.month_first_ride
    from {{ ref('int_bookings_enriched') }} as bookings
    left join {{ ref('int_users_enriched') }} as user_stats
        on bookings.user_id = user_stats.user_id
    where
        bookings.booking_status = 'completed'
        and bookings.actual_pickup_at is not null
)

select
    cast(month_ride as date) as month_ride,
    customer_type,
    case when month_first_ride = month_ride then 'new' else 'returning' end as rider_type,
    count(distinct user_id) as count_riders,
    count(distinct booking_id) as count_completed_rides,
    sum(paid_amount) as total_paid_amount,
    round(1.0 * count_completed_rides / nullif(count_riders, 0), 2) as avg_rides_per_rider,
    round(total_paid_amount / nullif(count_riders, 0), 2) as avg_paid_amount_per_rider
from rides
{{ dbt_utils.group_by(3) }}
