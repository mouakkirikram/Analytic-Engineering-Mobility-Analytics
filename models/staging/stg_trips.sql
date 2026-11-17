
with rename_columns as (
    select
        "Trip ID" as trip_id,
        "Busline ID" as busline_id,
        "Direction" as direction,
        "Scheduled Departure" as scheduled_departure,
        "Actual Departure" as actual_departure,
        "Actual Arrival" as actual_arrival,
        "Driver ID" as driver_id,
        "Vehicle ID" as vehicle_id,
        "Seats Capacity" as seats_capacity,
        "Seats Booked" as seats_booked

    from {{ source('raw', 'trips') }}

),

processed_data as (
    select
        trip_id,
        busline_id,
        trim(direction) as direction,
        try_strptime(scheduled_departure, '%Y-%m-%d %H:%M:%S') as scheduled_departure,
        try_strptime(actual_departure, '%Y-%m-%d %H:%M:%S') as actual_departure,
        try_strptime(actual_arrival, '%Y-%m-%d %H:%M:%S') as actual_arrival,
        driver_id,
        vehicle_id,
        try_cast(nullif(trim(seats_capacity), '') as integer) as seats_capacity,
        try_cast(nullif(trim(seats_booked), '') as integer)   as seats_booked,

    from rename_columns

)

select *
from processed_data
