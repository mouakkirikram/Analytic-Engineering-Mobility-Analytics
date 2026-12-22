{{ config(materialized='external', location='data/data_output/mart_drivers_monthly.csv') }}

-- One row per driver and month: activity, punctuality, fill rate and rider ratings.
-- Trip metrics come from int_trips_enriched (month of scheduled departure), booking metrics from int_bookings_enriched (month of scheduled pickup), 
-- joined with a full outer join so a driver shows up if they had trips or bookings.

with trips as (
    select
        driver_id,
        driver_first_name || ' ' || driver_last_name as driver_name,
        driver_employment_type as employment_type,
        driver_home_busline_id as home_busline_id,
        driver_status,
        trip_id,
        busline_id,
        seats_booked,
        seats_capacity,
        departure_delay_min,
        cast(date_trunc('month', scheduled_departure) as date) as month_ride,
        cast(scheduled_departure as date) as ride_date,
        -- on time = left at most 3 minutes after schedule (same rule as the busline marts)
        date_diff('second', scheduled_departure, actual_departure) <= 180 as is_on_time
    from {{ ref('int_trips_enriched') }}
    where driver_id is not null
),

monthly_trips as (
    select
        driver_id,
        month_ride,
        -- driver attributes are the same on every trip of a driver: any_value just picks one
        any_value(driver_name) as driver_name,
        any_value(employment_type) as employment_type,
        any_value(home_busline_id) as home_busline_id,
        any_value(driver_status) as driver_status,
        count(distinct trip_id) as count_trips,
        count(distinct trip_id) filter (where is_on_time) as count_on_time_trips,
        count(distinct trip_id) filter (where busline_id = home_busline_id) as count_home_line_trips,
        count(distinct busline_id) as count_buslines,
        count(distinct ride_date) as count_working_days,
        sum(seats_booked) as total_seats_booked,
        sum(seats_capacity) as total_seats_capacity,
        avg(departure_delay_min) as avg_departure_delay_min
    from trips
    {{ dbt_utils.group_by(2) }}
),

monthly_bookings as (
    select
        driver_id,
        cast(month_ride as date) as month_ride,
        count(distinct booking_id) filter (where booking_status = 'completed') as count_completed_rides,
        count(distinct booking_id) filter (where booking_status = 'no_show') as count_no_shows,
        count(distinct booking_id) filter (where booking_status = 'cancelled') as count_cancelled_bookings,
        count(driver_rating) as count_ratings,
        avg(driver_rating) as avg_driver_rating,
        avg(service_rating) as avg_service_rating,
        avg(pickup_delay_min) filter (where booking_status = 'completed') as avg_pickup_delay_min
    from {{ ref('int_bookings_enriched') }}
    where driver_id is not null
    {{ dbt_utils.group_by(2) }}
),

combined as (
    select
        coalesce(t.driver_id, b.driver_id) as driver_id,
        t.driver_name,
        t.employment_type,
        t.home_busline_id,
        t.driver_status,
        coalesce(t.month_ride, b.month_ride) as month_ride,
        coalesce(t.count_trips, 0) as count_trips,
        coalesce(t.count_on_time_trips, 0) as count_on_time_trips,
        coalesce(t.count_home_line_trips, 0) as count_home_line_trips,
        coalesce(t.count_buslines, 0) as count_buslines,
        coalesce(t.count_working_days, 0) as count_working_days,
        coalesce(t.total_seats_booked, 0) as total_seats_booked,
        coalesce(t.total_seats_capacity, 0) as total_seats_capacity,
        round(1.0 * t.total_seats_booked / nullif(t.total_seats_capacity, 0), 4) as fill_rate,
        round(1.0 * t.count_on_time_trips / nullif(t.count_trips, 0), 4) as on_time_rate,
        round(t.avg_departure_delay_min, 1) as avg_departure_delay_min,
        coalesce(b.count_completed_rides, 0) as count_completed_rides,
        coalesce(b.count_no_shows, 0) as count_no_shows,
        coalesce(b.count_cancelled_bookings, 0) as count_cancelled_bookings,
        coalesce(b.count_ratings, 0) as count_ratings,
        round(b.avg_driver_rating, 2) as avg_driver_rating,
        round(b.avg_service_rating, 2) as avg_service_rating,
        round(b.avg_pickup_delay_min, 1) as avg_pickup_delay_min
    from monthly_trips as t
    full outer join monthly_bookings as b
        on
            t.driver_id = b.driver_id
            and t.month_ride = b.month_ride
)

select *
from combined
