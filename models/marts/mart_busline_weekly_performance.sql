{{ config(materialized='external', location='data/data_output/mart_busline_weekly_performance.csv') }}

with bookings as (

    select
        busline_id,
        busline_name,
        week_ride,
        cast(scheduled_pickup_at as date) as ride_date,
        case
            when dayofweek(scheduled_pickup_at) in (0, 6) then 'weekend'
            else 'weekday'
        end as day_type,
        booking_id,
        driver_rating,
        service_rating,
        -- null status is treated as NOT cancelled
        coalesce(lower(trim(booking_status)), '') = 'cancelled' as is_cancelled
    from {{ ref('int_bookings_enriched') }}

),

trips as (

    select
        busline_id,
        busline_name,
        trip_id,
        seats_booked,
        seats_capacity,
        cast(actual_departure as date) as ride_date,
        date_trunc('week', actual_departure) as week_ride,
        case
            when dayofweek(actual_departure) in (0, 6) then 'weekend'
            else 'weekday'
        end as day_type,
        -- on time = departed at most 3 minutes after scheduled departure
        -- (early departures count as on time)
        date_diff('second', scheduled_departure, actual_departure) <= 180
            as is_on_time
    from {{ ref('int_trips_enriched') }}

),

-- 1. WEEKLY BOOKING METRICS
--    cancelled bookings only feed the cancellation metrics

weekly_bookings as (

    select
        busline_id,
        busline_name,
        week_ride,
        day_type,

        -- cancellation metrics (all bookings)
        count(distinct booking_id) as all_bookings,
        count(distinct booking_id) filter (where is_cancelled) as cancelled_bookings,

        -- booking metrics (valid bookings only)
        count(distinct booking_id) filter (where not is_cancelled) as total_bookings,
        count(distinct ride_date) filter (where not is_cancelled) as num_days_with_bookings,
        avg(driver_rating) filter (where not is_cancelled) as avg_driver_rating,
        avg(service_rating) filter (where not is_cancelled) as avg_service_rating
    from bookings
    group by 1, 2, 3, 4

),

-- 2. WEEKLY TRIP METRICS
--    fill rate + on-time rate, both trip-based

weekly_trips as (

    select
        busline_id,
        busline_name,
        week_ride,
        day_type,

        count(distinct ride_date) as num_days_with_trips,
        count(distinct trip_id) as total_trips,
        count(distinct trip_id) filter (where is_on_time) as on_time_trips,

        sum(seats_booked) as total_seats_booked,
        sum(seats_capacity) as total_seats_capacity
    from trips
    group by 1, 2, 3, 4

),

-- 3. COMBINE + RATES

combined as (

    select
        coalesce(t.busline_id, b.busline_id) as busline_id,
        coalesce(t.busline_name, b.busline_name) as busline_name,
        coalesce(t.week_ride, b.week_ride) as week_ride,
        coalesce(t.day_type, b.day_type) as day_type,

        coalesce(b.num_days_with_bookings, 0) as num_days_with_bookings,
        coalesce(t.num_days_with_trips, 0) as num_days_with_trips,

        coalesce(t.total_trips, 0) as total_trips,
        coalesce(t.total_seats_booked, 0) as total_seats_booked,
        coalesce(t.total_seats_capacity, 0) as total_seats_capacity,

        round(1.0 * t.total_seats_booked / nullif(t.total_seats_capacity, 0), 2) as avg_fill_rate,

        round(1.0 * t.on_time_trips / nullif(t.total_trips, 0), 2) as on_time_rate,

        coalesce(b.all_bookings, 0) as all_bookings,
        coalesce(b.total_bookings, 0) as total_bookings,
        coalesce(b.cancelled_bookings, 0) as cancelled_bookings,

        round(1.0 * b.cancelled_bookings / nullif(b.all_bookings, 0), 2) as cancellation_rate,

        round(b.avg_driver_rating, 2) as avg_driver_rating,
        round(b.avg_service_rating, 2) as avg_service_rating

    from weekly_trips as t

    full outer join weekly_bookings as b
        on
            t.busline_id = b.busline_id
            and t.week_ride = b.week_ride
            and t.day_type = b.day_type

)

select
    *,
    extract(isoyear from week_ride) as iso_year,
    extract(week from week_ride) as week_number,
    rank() over (
        partition by week_ride, day_type
        order by avg_fill_rate desc nulls last
    ) as line_rank

from combined
