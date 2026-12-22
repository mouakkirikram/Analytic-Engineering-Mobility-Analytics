{{ config(materialized='external', location='data/data_output/mart_drivers_performance.csv') }}

-- One row per driver (every driver, active or not): profile and totals over the whole period,
-- built on mart_drivers_monthly so both marts always agree.
-- Drivers are ranked on rating and punctuality among drivers with at least 10 trips.

with totals as (
    select
        driver_id,
        min(month_ride) as first_active_month,
        max(month_ride) as last_active_month,
        count(*) filter (where count_trips > 0) as count_active_months,
        sum(count_trips) as count_trips,
        sum(count_on_time_trips) as count_on_time_trips,
        sum(count_home_line_trips) as count_home_line_trips,
        sum(count_working_days) as count_working_days,
        sum(total_seats_booked) as total_seats_booked,
        sum(total_seats_capacity) as total_seats_capacity,
        sum(count_completed_rides) as count_completed_rides,
        sum(count_no_shows) as count_no_shows,
        sum(count_ratings) as count_ratings,
        -- all ratings added up / number of ratings = exact overall average
        -- (an average of the monthly averages would give quiet months too much weight)
        sum(sum_driver_rating) / nullif(sum(count_ratings), 0) as avg_driver_rating
    from {{ ref('mart_drivers_monthly') }}
    {{ dbt_utils.group_by(1) }}
),

drivers as (
    select
        d.driver_id,
        d.first_name || ' ' || d.last_name as driver_name,
        d.employment_type,
        d.licence_category,
        d.years_of_experience,
        d.hire_date,
        d.termination_date,
        d.status as driver_status,
        date_diff('day', d.hire_date, coalesce(d.termination_date, current_date)) as tenure_days,
        d.home_busline_id,
        bl.busline_name as home_busline_name,
        d.vehicle_id,
        v.make as vehicle_make,
        v.vehicle_model,
        v.seats as vehicle_seats,
        v.fuel_type as vehicle_fuel_type,
        t.first_active_month,
        t.last_active_month,
        coalesce(t.count_active_months, 0) as count_active_months,
        coalesce(t.count_trips, 0) as count_trips,
        coalesce(t.count_working_days, 0) as count_working_days,
        coalesce(t.count_completed_rides, 0) as count_completed_rides,
        coalesce(t.count_no_shows, 0) as count_no_shows,
        coalesce(t.count_ratings, 0) as count_ratings,
        round(1.0 * t.count_on_time_trips / nullif(t.count_trips, 0), 4) as on_time_rate,
        round(1.0 * t.count_home_line_trips / nullif(t.count_trips, 0), 4) as home_line_trip_share,
        round(1.0 * t.total_seats_booked / nullif(t.total_seats_capacity, 0), 4) as fill_rate,
        round(1.0 * t.count_trips / nullif(t.count_working_days, 0), 2) as avg_trips_per_working_day,
        round(t.avg_driver_rating, 2) as avg_driver_rating
    from {{ ref('stg_drivers') }} as d
    left join totals as t
        on d.driver_id = t.driver_id
    left join {{ ref('stg_buslines') }} as bl
        on d.home_busline_id = bl.busline_id
    left join {{ ref('stg_vehicles') }} as v
        on d.vehicle_id = v.vehicle_id
)

select
    *,
    case
        when count_trips >= 10
            then rank() over (partition by count_trips >= 10 order by avg_driver_rating desc nulls last)
    end as rating_rank,
    case
        when count_trips >= 10
            then rank() over (partition by count_trips >= 10 order by on_time_rate desc nulls last)
    end as on_time_rank
from drivers
