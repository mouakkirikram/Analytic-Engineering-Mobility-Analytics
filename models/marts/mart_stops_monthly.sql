{{ config(materialized='external', location='data/data_output/mart_stops_monthly.csv') }}

-- One row per stop and month: how many passengers boarded and alighted there.
-- Every stop appears every month (0 when unused), so the least used stops show up.
-- Completed rides only. A ride counts as a boarding at its pickup stop and an alighting at its dropoff stop, both in the month of the actual pickup.

with completed_rides as (
    select
        booking_id,
        user_id,
        busline_id,
        customer_type,
        pickup_stop_id,
        dropoff_stop_id,
        month_ride
    from {{ ref('int_bookings_enriched') }}
    where
        booking_status = 'completed'
        and actual_pickup_at is not null
),

stop_events as (
    select
        pickup_stop_id as stop_id,
        month_ride,
        booking_id,
        user_id,
        busline_id,
        customer_type,
        'boarding' as event_type
    from completed_rides
    where pickup_stop_id is not null

    union all

    select
        dropoff_stop_id as stop_id,
        month_ride,
        booking_id,
        user_id,
        busline_id,
        customer_type,
        'alighting' as event_type
    from completed_rides
    where dropoff_stop_id is not null
),

stop_activity as (
    select
        stop_id,
        month_ride,
        count(*) filter (where event_type = 'boarding') as count_boardings,
        count(*) filter (where event_type = 'alighting') as count_alightings,
        count(*) filter (where customer_type = 'B2B') as count_b2b_passengers,
        count(*) filter (where customer_type = 'B2C') as count_b2c_passengers,
        count(distinct user_id) as count_users,
        count(distinct busline_id) as count_buslines
    from stop_events
    {{ dbt_utils.group_by(2) }}
),

-- Stop x month spine, so stops with no activity still get a row with zeros.
months as (
    select distinct month_ride from completed_rides
),

stop_months as (
    select
        s.stop_id,
        s.stop_name,
        s.stop_zone,
        s.zone_type,
        s.latitude,
        s.longitude,
        m.month_ride
    from {{ ref('stg_stops') }} as s
    cross join months as m
),

final as (
    select
        sm.stop_id,
        sm.stop_name,
        sm.stop_zone,
        sm.zone_type,
        sm.latitude,
        sm.longitude,
        sm.month_ride,
        coalesce(a.count_boardings, 0) as count_boardings,
        coalesce(a.count_alightings, 0) as count_alightings,
        coalesce(a.count_boardings, 0) + coalesce(a.count_alightings, 0) as count_passengers,
        coalesce(a.count_b2b_passengers, 0) as count_b2b_passengers,
        coalesce(a.count_b2c_passengers, 0) as count_b2c_passengers,
        coalesce(a.count_users, 0) as count_users,
        coalesce(a.count_buslines, 0) as count_buslines
    from stop_months as sm
    left join stop_activity as a
        on
            sm.stop_id = a.stop_id
            and sm.month_ride = a.month_ride
)

select
    *,
    round(1.0 * count_passengers / nullif(sum(count_passengers) over (partition by month_ride), 0), 4) as share_of_network_passengers,
    rank() over (partition by month_ride order by count_passengers desc) as stop_rank
from final
