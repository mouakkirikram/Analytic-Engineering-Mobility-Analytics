{{ config(materialized='external', location='data/data_output/mart_new_users_activation_monthly.csv') }}

-- Activation of new riders, by the month of their first completed ride (cohort) and segment.
-- active  = at least 1 ride in the window, engaged = at least 5 rides in the window.
-- The 7 / 30 day windows start the day after the first ride.

with new_riders as (
    select
        user_id,
        customer_type,
        cast(month_first_ride as date) as month_first_ride,
        count_bookings_2nd_week,
        count_bookings_next_7_days,
        count_bookings_next_30_days
    from {{ ref('int_users_enriched') }}
    where date_first_ride is not null
),

last_ride as (
    select cast(max(date_last_ride) as date) as last_ride_date
    from {{ ref('int_users_enriched') }}
),

cohorts as (
    select
        month_first_ride,
        customer_type,
        count(*) as count_new_riders,
        count_if(count_bookings_2nd_week > 0) as count_active_next_week,
        count_if(count_bookings_next_7_days > 0) as count_active_next_7_days,
        count_if(count_bookings_next_30_days > 0) as count_active_next_30_days,
        count_if(count_bookings_next_7_days >= 5) as count_engaged_next_7_days,
        count_if(count_bookings_next_30_days >= 5) as count_engaged_next_30_days
    from new_riders
    {{ dbt_utils.group_by(2) }}
)

select
    cohorts.*,
    round(1.0 * cohorts.count_active_next_week / cohorts.count_new_riders, 4) as active_next_week_rate,
    round(1.0 * cohorts.count_active_next_7_days / cohorts.count_new_riders, 4) as active_next_7_days_rate,
    round(1.0 * cohorts.count_active_next_30_days / cohorts.count_new_riders, 4) as active_next_30_days_rate,
    round(1.0 * cohorts.count_engaged_next_7_days / cohorts.count_new_riders, 4) as engaged_next_7_days_rate,
    round(1.0 * cohorts.count_engaged_next_30_days / cohorts.count_new_riders, 4) as engaged_next_30_days_rate,
    -- false when the 30 day window of the cohort's last new rider is not over yet:
    -- the rates of that cohort will still go up
    cohorts.month_first_ride + interval 1 month + interval 29 day <= last_ride.last_ride_date as is_cohort_complete
from cohorts
cross join last_ride
