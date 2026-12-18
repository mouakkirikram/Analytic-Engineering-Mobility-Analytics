{{ config(materialized='external', location='data/data_output/mart_peak_hour_demand.csv') }}

with completed_rides as (

    select
        booking_id,
        user_id,
        busline_id,
        busline_name,
        customer_type,
        cast(actual_pickup_at as date) as ride_date,
        cast(extract(hour from actual_pickup_at) as integer) as hour_of_day,
        case
            when dayofweek(cast(actual_pickup_at as date)) in (0, 6) then 'weekend'
            else 'weekday'
        end as day_type
    from {{ ref('int_bookings_enriched') }}
    where
        booking_status = 'completed'
        and actual_pickup_at is not null
        and busline_id is not null

),

hourly as (

    -- Rides and riders per line, day, hour and customer type (the mart grain).
    select
        busline_id,
        busline_name,
        ride_date,
        day_type,
        hour_of_day,
        customer_type,
        count(distinct booking_id) as count_rides,
        count(distinct user_id) as count_users
    from completed_rides
    {{ dbt_utils.group_by(6) }}

),

line_days as (

    select
        busline_id,
        day_type,
        count(distinct ride_date) as line_operating_days
    from completed_rides
    {{ dbt_utils.group_by(2) }}

),

line_hours as (

    -- Average rides per operating day, per line x day type x hour, all customer types.
    select
        h.busline_id,
        h.day_type,
        h.hour_of_day,
        d.line_operating_days,
        sum(h.count_rides) * 1.0 / d.line_operating_days as avg_rides_per_day
    from hourly as h
    inner join line_days as d
        on
            h.busline_id = d.busline_id
            and h.day_type = d.day_type
    {{ dbt_utils.group_by(4) }}

),

line_peaks as (

    -- Rank hours within each line and day type, 1 = busiest.
    select
        busline_id,
        day_type,
        hour_of_day,
        avg_rides_per_day as line_hour_avg_rides_per_day,
        dense_rank() over (
            partition by busline_id, day_type
            order by avg_rides_per_day desc
        ) as line_hour_rank
    from line_hours

)

select
    h.busline_id,
    h.busline_name,
    h.ride_date,
    h.day_type,
    h.hour_of_day,
    case
        -- 05-12 morning, 13-18 afternoon, 19-04 evening
        when h.hour_of_day between 5 and 12 then 'morning'
        when h.hour_of_day between 13 and 18 then 'afternoon'
        else 'evening'
    end as time_period,
    h.customer_type,
    h.count_rides,
    h.count_users,
    -- Share of the line's rides that day; sums to 1 per busline x ride_date.
    1.0 * h.count_rides / sum(h.count_rides) over (
        partition by h.busline_id, h.ride_date
    ) as share_of_line_day_rides,
    -- Line-level benchmarks, repeated on every row: do not sum.
    p.line_hour_avg_rides_per_day,
    p.line_hour_rank,
    p.line_hour_rank <= 3 as is_peak_hour
from hourly as h
inner join line_peaks as p
    on
        h.busline_id = p.busline_id
        and h.day_type = p.day_type
        and h.hour_of_day = p.hour_of_day
