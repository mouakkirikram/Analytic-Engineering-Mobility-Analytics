with rename_columns as (
    select
        -- noqa: disable=RF06
        "Vehicle ID" as vehicle_id,
        "Plate Number" as plate_number,
        "Make" as make,
        "Model" as vehicle_model,
        "Seats" as seats,
        "Fuel Type" as fuel_type,
        "Model Year" as model_year,
        "Acquired Date" as acquired_date
    from {{ source('raw', 'vehicles') }}
),

processed_data as (
    select
        vehicle_id,
        upper(trim(plate_number)) as plate_number,
        trim(make) as make,
        trim(vehicle_model) as vehicle_model,
        cast(seats as integer) as seats,
        trim(fuel_type) as fuel_type,
        cast(model_year as integer) as model_year,
        cast(acquired_date as date) as acquired_date
    from rename_columns
)

select *
from processed_data
