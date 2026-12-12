with rename_columns as (
    select
        -- noqa: disable=RF06
        "Booking ID" as booking_id,
        "Booked From" as booked_from,
        "Created At" as booked_at,
        "Status" as booking_status,
        "Cancellation Time" as cancelled_at,
        "Cancellation Reason" as cancellation_reason,
        "User ID" as user_id,
        "First Name" as first_name,
        "Last Name" as last_name,
        "Email" as email,
        "Origin Address" as origin_address,
        "Destination Address" as destination_address,
        "Scheduled Pickup Time" as scheduled_pickup_at,
        "Actual Pickup Time" as actual_pickup_at,
        "Actual Dropoff Time" as actual_dropoff_at,
        "Busline id" as busline_id,
        "Busline name" as busline_name,
        "Trip ID" as trip_id,
        "Ride Direction" as ride_direction,
        "Driver ID" as driver_id,
        "Driver" as driver_name,
        "Driver Rating" as driver_rating,
        "Service Rating" as service_rating,
        "Initial Price" as initial_price,
        "Discount code" as discount_code,
        "Discount Amount" as discount_amount,
        "VAT (20%)" as vat_amount,
        "Price (VAT included)" as paid_amount,
        "Payment Mode" as payment_mode,
        "Payment Status" as payment_status,
        "Pickup" as pickup_address,
        "Pickup Stop ID" as pickup_stop_id,
        "Dropoff" as dropoff_address,
        "Dropoff Stop ID" as dropoff_stop_id,
        _source_file,
        _ingested_at
    from {{ source('raw', 'bookings') }}
),

ranked_bookings as (

    -- Rank bookings to identify duplicate Booking IDs
    select
        *,
        row_number() over (
            partition by booking_id
            order by _ingested_at desc
        ) as row_num

    from rename_columns

),

deduplicated as (

    -- Keep only one record per Booking ID.
    -- When duplicates exist, retain the most recently ingested record.

    select *
    from ranked_bookings
    where
        booking_id is null
        or row_num = 1
),

processed_data as (
    -- Cast columns to their appropriate data types
    select
        booking_id,
        trim(booked_from) as booked_from,
        try_strptime(booked_at, '%Y-%m-%d %H:%M:%S') as booked_at,
        trim(booking_status) as booking_status,
        try_strptime(cancelled_at, '%Y-%m-%d %H:%M:%S') as cancelled_at,
        trim(cancellation_reason) as cancellation_reason,
        user_id,
        trim(first_name) as first_name,
        trim(last_name) as last_name,
        lower(trim(email)) as email,
        trim(origin_address) as origin_address,
        trim(destination_address) as destination_address,
        try_strptime(scheduled_pickup_at, '%Y-%m-%d %H:%M:%S') as scheduled_pickup_at,
        try_strptime(actual_pickup_at, '%Y-%m-%d %H:%M:%S') as actual_pickup_at,
        try_strptime(actual_dropoff_at, '%Y-%m-%d %H:%M:%S') as actual_dropoff_at,
        busline_id,
        trim(busline_name) as busline_name,
        trip_id,
        trim(ride_direction) as ride_direction,
        driver_id,
        trim(driver_name) as driver_name,
        try_cast(nullif(trim(driver_rating), '') as decimal(3, 2)) as driver_rating,
        try_cast(nullif(trim(service_rating), '') as decimal(3, 2)) as service_rating,
        try_cast(nullif(trim(initial_price), '') as decimal(10, 2)) as initial_price,
        nullif(upper(trim(discount_code)), '') as discount_code,
        try_cast(nullif(trim(discount_amount), '') as decimal(10, 2)) as discount_amount,
        try_cast(nullif(trim(vat_amount), '') as decimal(10, 2)) as vat_amount,
        try_cast(nullif(trim(paid_amount), '') as decimal(10, 2)) as paid_amount,
        trim(payment_mode) as payment_mode,
        trim(payment_status) as payment_status,
        trim(pickup_address) as pickup_address,
        pickup_stop_id,
        trim(dropoff_address) as dropoff_address,
        dropoff_stop_id
    from deduplicated
)

select *
from processed_data
