with rename_columns as (
    select
        -- noqa: disable=RF06
        "Busline ID" as busline_id,
        "Busline Name" as busline_name,
        "Origin Zone" as origin_zone,
        "Destination Hub" as destination_hub,
        "Distance (km)" as distance_km,
        "Typical Duration (min)" as typical_duration_min,
        "Launch Date" as launch_date,
        "Launch Fare (VAT excl.)" as launch_fare_vat_excl,
        "Current Fare (VAT excl.)" as current_fare_vat_excl,
        "Fare Change Date" as fare_change_date,
        "Status" as status
    from {{ source('raw', 'buslines') }}
),

processed_data as (
    select
        cast(busline_id as varchar) as busline_id,
        trim(busline_name) as busline_name,
        trim(origin_zone) as origin_zone,
        trim(destination_hub) as destination_hub,
        cast(distance_km as decimal(10, 2)) as distance_km,
        cast(typical_duration_min as integer) as typical_duration_min,
        cast(launch_date as date) as launch_date,
        cast(launch_fare_vat_excl as decimal(10, 2)) as launch_fare_vat_excl,
        cast(current_fare_vat_excl as decimal(10, 2)) as current_fare_vat_excl,
        cast(fare_change_date as date) as fare_change_date,
        lower(trim(status)) as status
    from rename_columns
)

select *
from processed_data
