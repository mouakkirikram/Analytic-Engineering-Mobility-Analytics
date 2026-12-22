{{ config(materialized='external', location='data/data_output/int_bookings_enriched.csv') }}

with bookings as (
    select * from {{ ref('stg_bookings') }}
),

users as (
    select * from {{ ref('stg_users') }}
),

customers as (
    select * from {{ ref('stg_customers') }}
),

buslines as (
    select * from {{ ref('stg_buslines') }}
),

promo as (
    select * from {{ ref('stg_promo_codes') }}
),

pickup_stop as (
    select * from {{ ref('stg_stops') }}
),

dropoff_stop as (
    select * from {{ ref('stg_stops') }}
)

select
    -- Bookings informations
    date_trunc('week', b.scheduled_pickup_at) as week_ride, -- Monday's date of the week
    date_trunc('month', b.scheduled_pickup_at) as month_ride, -- 01 of the month
    case when dayofweek(b.scheduled_pickup_at) in (0, 6) then 'weekend' else 'weekday' end as day_type, -- DuckDB: 0 = Sunday, 6 = Saturday
    b.booking_id,
    b.booked_from,
    b.booked_at,
    b.booking_status,
    b.cancelled_at,
    b.cancellation_reason,
    b.origin_address,
    b.destination_address,
    b.scheduled_pickup_at,
    b.actual_pickup_at,
    b.actual_dropoff_at,
    b.driver_id,
    b.driver_name,
    b.driver_rating,
    b.service_rating,
    b.initial_price,
    b.discount_code,
    b.discount_amount,
    b.vat_amount,
    b.paid_amount,
    b.payment_mode,
    b.payment_status,
    date_diff('minute', b.scheduled_pickup_at, b.actual_pickup_at) as pickup_delay_min,
    date_diff('minute', b.actual_pickup_at, b.actual_dropoff_at) as ride_duration_min,

    -- User and customer information
    b.user_id,
    b.first_name,
    b.last_name,
    b.email,
    c.customer_id,
    c.customer_type,
    c.industry,

    -- trip info
    b.busline_id,
    bl.busline_name,
    b.ride_direction,
    b.trip_id,

    -- Pickup information
    b.pickup_address,
    b.pickup_stop_id,
    pickup.stop_zone as pickup_zone,
    pickup.zone_type as pickup_zone_type,

    -- Dropoff information
    b.dropoff_address,
    b.dropoff_stop_id,
    dropoff.stop_zone as dropoff_zone,
    dropoff.zone_type as dropoff_zone_type,

    -- promo codes 
    p.discount_type,
    p.discount_value,
    p.campaign,
    p.target_audience,
    p.max_uses_per_user,
    b.discount_code is not null as has_promo,
    case
        when b.discount_code is null then null
        when cast(b.booked_at as date) between p.valid_from and p.valid_to then true
        else false
    end as promo_valid_at_booking
from bookings as b
left join users as u
    on b.user_id = u.user_id
left join customers as c
    on u.customer_id = c.customer_id
left join buslines as bl
    on b.busline_id = bl.busline_id
left join promo as p
    on b.discount_code = p.discount_code
left join pickup_stop as pickup
    on b.pickup_stop_id = pickup.stop_id
left join dropoff_stop as dropoff
    on b.dropoff_stop_id = dropoff.stop_id
