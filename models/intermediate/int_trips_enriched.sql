{{ config(materialized='external', location='data/data_output/int_trips_enriched.csv') }}

select
    t.trip_id,
    t.direction as trip_direction,
    t.scheduled_departure,
    case when dayofweek(t.scheduled_departure) in (0, 6) then 'weekend' else 'weekday' end as day_type,
    t.actual_departure,
    t.actual_arrival,
    t.seats_capacity,
    t.seats_booked,
    bl.busline_id,
    bl.busline_name,
    bl.origin_zone,
    bl.destination_hub,
    bl.distance_km,
    bl.typical_duration_min,
    bl.launch_date,
    bl.launch_fare_vat_excl,
    bl.current_fare_vat_excl,
    bl.fare_change_date,
    bl.status as busline_status,
    d.driver_id,
    d.first_name as driver_first_name,
    d.last_name as driver_last_name,
    d.phone_number as driver_phone_number,
    d.hire_date as driver_hire_date,
    d.termination_date as driver_termination_date,
    d.employment_type as driver_employment_type,
    d.home_busline_id as driver_home_busline_id,
    d.licence_category as driver_licence_category,
    d.years_of_experience as driver_years_of_experience,
    d.status as driver_status,
    v.vehicle_id,
    v.plate_number as vehicle_plate_number,
    v.make as vehicle_make,
    v.vehicle_model,
    v.seats as vehicle_seats,
    v.fuel_type as vehicle_fuel_type,
    v.model_year as vehicle_model_year,
    v.acquired_date as vehicle_acquired_date,
    date_diff('minute', t.scheduled_departure, t.actual_departure) as departure_delay_min, -- Minutes between scheduled and actual departure.
    date_diff('minute', t.actual_departure, t.actual_arrival) as trip_duration_min, -- Minutes between actual departure and actual arrival.
    t.seats_capacity - t.seats_booked as seats_available,
    t.seats_booked * 1.0 / nullif(t.seats_capacity, 0) as fill_rate

from {{ ref('stg_trips') }} as t
left join {{ ref('stg_buslines') }} as bl on t.busline_id = bl.busline_id
left join {{ ref('stg_drivers') }} as d on t.driver_id = d.driver_id
left join {{ ref('stg_vehicles') }} as v on t.vehicle_id = v.vehicle_id
