{{ config(materialized='external', location='data/data_output/mart_peak_hour_demand.csv') }}

-- Grain: one row per busline x ride_date x hour_of_day x customer_type
-- (hours with zero completed rides do not appear)

with completed_rides as (

    select
        booking_id,
        user_id,
        busline_id,
        busline_name,
        coalesce(customer_type, 'Unknown')                      as customer_type,
        cast(actual_pickup_at as date)                          as ride_date,
        cast(extract(hour from actual_pickup_at) as integer)    as hour_of_day,
        -- DuckDB: dayofweek() -> Sunday = 0 ... Saturday = 6
        case
            when dayofweek(cast(actual_pickup_at as date)) in (0, 6) then 'weekend'
            else 'weekday'
        end                                                     as day_type
    from {{ ref('int_bookings_enriched') }}
    where booking_status = 'completed'
      and actual_pickup_at is not null

),

hourly as (

    select
        busline_id,
        busline_name,
        ride_date,
        day_type,
        hour_of_day,
        customer_type,
        count(distinct booking_id)  as count_rides,
        count(distinct user_id)     as count_users
    from completed_rides
    group by busline_id, ride_date, day_type, hour_of_day, customer_type

),

-- Peak = busiest hours of a line, judged separately for weekdays and weekends,
-- on the AVERAGE rides per day (fair when hours have a different number of days)
line_hours as (

    select
        busline_id,
        day_type,
        hour_of_day,
        sum(count_rides)                                   as line_hour_rides,
        count(distinct ride_date)                          as line_hour_days,
        sum(count_rides) * 1.0 / count(distinct ride_date) as avg_rides_per_day
    from hourly
    group by busline_id, day_type, hour_of_day

),

line_peaks as (

    select
        busline_id,
        day_type,
        hour_of_day,
        avg_rides_per_day                                  as line_hour_avg_rides_per_day,
        dense_rank() over (
            partition by busline_id, day_type
            order by avg_rides_per_day desc
        )                                                  as line_hour_rank
    from line_hours

)

select
    h.busline_id,
    h.busline_name,
    h.ride_date,
    h.day_type,
    h.hour_of_day,
    case
        when h.hour_of_day < 12 then 'morning'
        when h.hour_of_day < 17 then 'afternoon'
        else 'evening'
    end                                                    as time_period,
    h.customer_type,
    h.count_rides,
    h.count_users,
    1.0 * h.count_rides / sum(h.count_rides) over (
        partition by h.busline_id, h.ride_date
    )                                                      as share_of_line_day_rides,
    p.line_hour_avg_rides_per_day,
    p.line_hour_rank,
    p.line_hour_rank <= {{ var('peak_hours_per_line', 3) }} as is_peak_hour
from hourly as h
join line_peaks as p
    on h.busline_id is not distinct from p.busline_id
    and h.day_type = p.day_type
    and h.hour_of_day = p.hour_of_day
