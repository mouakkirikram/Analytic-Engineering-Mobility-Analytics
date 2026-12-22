{{ config(materialized='external', location='data/data_output/mart_revenue_busline_monthly.csv') }}

-- Revenue per busline and month, with unit economics (per booking, per trip, per km) and month-over-month growth
-- Built on mart_revenue_daily, so the revenue rule (paid or invoiced bookings only) is defined in a single place.

with revenue as (
    select
        busline_id,
        busline_name,
        cast(date_trunc('month', date_ride) as date) as month_ride,
        sum(count_billed_bookings) as count_billed_bookings,
        sum(count_billed_bookings) filter (where customer_type = 'B2B') as count_b2b_billed_bookings,
        round(sum(gross_amount), 2) as gross_amount,
        round(sum(discount_amount), 2) as discount_amount,
        round(sum(net_revenue), 2) as net_revenue,
        round(sum(net_revenue) filter (where customer_type = 'B2B'), 2) as b2b_net_revenue,
        round(sum(net_revenue) filter (where customer_type = 'B2C'), 2) as b2c_net_revenue,
        round(sum(vat_amount), 2) as vat_amount,
        round(sum(paid_amount), 2) as paid_amount,
        sum(refunded_amount) as refunded_amount
    from {{ ref('mart_revenue_daily') }}
    {{ dbt_utils.group_by(3) }}
),

trips as (
    select
        busline_id,
        cast(date_trunc('month', scheduled_departure) as date) as month_ride,
        count(distinct trip_id) as count_trips,
        sum(distance_km) as total_trip_km
    from {{ ref('int_trips_enriched') }}
    {{ dbt_utils.group_by(2) }}
),

combined as (
    select
        r.busline_id,
        r.busline_name,
        r.month_ride,
        r.count_billed_bookings,
        coalesce(t.count_trips, 0) as count_trips,
        r.gross_amount,
        r.discount_amount,
        r.net_revenue,
        coalesce(r.b2b_net_revenue, 0) as b2b_net_revenue,
        coalesce(r.b2c_net_revenue, 0) as b2c_net_revenue,
        r.vat_amount,
        r.paid_amount,
        r.refunded_amount,
        round(r.discount_amount / nullif(r.gross_amount, 0), 4) as discount_rate,
        round(r.net_revenue / nullif(r.count_billed_bookings, 0), 2) as net_revenue_per_booking,
        round(r.net_revenue / nullif(t.count_trips, 0), 2) as net_revenue_per_trip,
        round(r.net_revenue / nullif(t.total_trip_km, 0), 2) as net_revenue_per_km
    from revenue as r
    left join trips as t
        on
            r.busline_id = t.busline_id
            and r.month_ride = t.month_ride
)

select
    *,
    round(net_revenue / nullif(sum(net_revenue) over (partition by month_ride), 0), 4) as share_of_network_revenue,
    lag(net_revenue) over (partition by busline_id order by month_ride) as previous_month_net_revenue,
    round(
        net_revenue / nullif(lag(net_revenue) over (partition by busline_id order by month_ride), 0) - 1,
        4
    ) as net_revenue_growth_mom,
    rank() over (partition by month_ride order by net_revenue desc) as revenue_rank
from combined
