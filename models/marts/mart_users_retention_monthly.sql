{{ config(materialized='external', location='data/data_output/mart_users_retention_monthly.csv') }}

-- Monthly retention by cohort: for riders whose first completed ride was in month M,
-- how many rode again in month M + 1, M + 2, ...
-- months_since_first_ride = 0 is the cohort month itself (retention_rate = 1).

with cohort_users as (
    select
        user_id,
        customer_type,
        cast(month_first_ride as date) as month_first_ride
    from {{ ref('int_users_enriched') }}
    where date_first_ride is not null
),

active_months as (
    select distinct
        user_id,
        cast(month_ride as date) as month_ride
    from {{ ref('int_bookings_enriched') }}
    where
        booking_status = 'completed'
        and actual_pickup_at is not null
),

cohort_sizes as (
    select
        month_first_ride,
        customer_type,
        count(*) as count_cohort_riders
    from cohort_users
    {{ dbt_utils.group_by(2) }}
),

retained as (
    select
        cohort_users.month_first_ride,
        cohort_users.customer_type,
        date_diff('month', cohort_users.month_first_ride, active_months.month_ride) as months_since_first_ride,
        count(distinct cohort_users.user_id) as count_retained_riders
    from cohort_users
    inner join active_months
        on cohort_users.user_id = active_months.user_id
    {{ dbt_utils.group_by(3) }}
)

select
    retained.month_first_ride,
    retained.customer_type,
    retained.months_since_first_ride,
    cohort_sizes.count_cohort_riders,
    retained.count_retained_riders,
    round(1.0 * retained.count_retained_riders / cohort_sizes.count_cohort_riders, 4) as retention_rate
from retained
inner join cohort_sizes
    on
        retained.month_first_ride = cohort_sizes.month_first_ride
        and retained.customer_type = cohort_sizes.customer_type
