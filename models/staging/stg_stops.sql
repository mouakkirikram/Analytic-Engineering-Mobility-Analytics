with rename_columns as (
    select
        -- noqa: disable=RF06
        "Stop ID" as stop_id,
        "Stop Name" as stop_name,
        "Zone" as stop_zone,
        "Zone Type" as zone_type,
        "Latitude" as latitude,
        "Longitude" as longitude
    from {{ source('raw', 'stops') }}
),

processed_data as (
    select
        stop_id,
        trim(stop_name) as stop_name,
        trim(stop_zone) as stop_zone,
        lower(trim(zone_type)) as zone_type,
        cast(latitude as decimal(10, 6)) as latitude,
        cast(longitude as decimal(10, 6)) as longitude
    from rename_columns
)

select *
from processed_data
