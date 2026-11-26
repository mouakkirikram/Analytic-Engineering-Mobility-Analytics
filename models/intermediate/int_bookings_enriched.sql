with bookings as (
    select * from {{ ref('stg_bookings') }}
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
    b.*,
    date_diff('minute', b.scheduled_pickup_at,b.actual_pickup_at) as pickup_delay_min,
    date_diff('minute', b.actual_pickup_at, b.actual_dropoff_at)    as ride_duration_min,
    date_trunc('week', bookings.actual_pickup_at) as week_ride, -- Monday's date of the week
    date_trunc('month', bookings.actual_pickup_at) as month_ride, -- 01 of the month
    -- User and customer information
    c.customer_id,
    c.customer_type,
    c.industry,
    -- trip info
    b.busline_id,
    bl.busline_name,
    b.ride_direction,
    b.trip_id
    -- Pickup information
    pickup.stop_name as pickup_stop_name,
    pickup.zone as pickup_zone,
    pickup.zone_type as pickup_zone_type,
    -- Dropoff information
    dropoff.stop_name as dropoff_stop_name,
    dropoff.zone as dropoff_zone,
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
        else cast(b.created_at as date) between p.valid_from and p.valid_to
            then true
        else false
    end as promo_valid_at_booking
from bookings b
left join customer c
    on b.user_id = c.user_id
left join buslines bl
    on b.busline_id = bl.busline_id
left join promo p
    on b.discount_code = p.discount_code
left join stops pickup
    on b.pickup_stop_id = pickup.stop_id
left join stops dropoff
    on b.dropoff_stop_id = dropoff.stop_id