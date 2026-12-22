-- Origin -> destination flows: one row per pickup stop, dropoff stop, busline and month.
-- Completed rides only, month of the scheduled pickup. Pairs with no ride have no row.

with completed_rides as (
    select
        booking_id,
        user_id,
        busline_id,
        busline_name,
        pickup_stop_id,
        pickup_address as pickup_stop_name, -- the booking's Pickup column is the stop name
        pickup_zone,
        dropoff_stop_id,
        dropoff_address as dropoff_stop_name, -- the booking's Dropoff column is the stop name
        dropoff_zone,
        ride_duration_min,
        paid_amount,
        cast(month_ride as date) as month_ride
    from {{ ref('int_bookings_enriched') }}
    where
        booking_status = 'completed'
        and actual_pickup_at is not null
        and pickup_stop_id is not null
        and dropoff_stop_id is not null
)

select
    month_ride,
    busline_id,
    busline_name,
    pickup_stop_id,
    pickup_stop_name,
    pickup_zone,
    dropoff_stop_id,
    dropoff_stop_name,
    dropoff_zone,
    count(distinct booking_id) as count_rides,
    count(distinct user_id) as count_users,
    round(avg(ride_duration_min), 1) as avg_ride_duration_min,
    round(avg(paid_amount), 2) as avg_paid_amount
from completed_rides
{{ dbt_utils.group_by(9) }}
