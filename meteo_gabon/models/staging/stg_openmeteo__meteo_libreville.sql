with source as (
    select * from {{ source('openmeteo', 'meteo_libreville') }}
),

renomme as (
    select
        cast(date as date)  as date_jour,
        pluie_mm,
        heures_pluie,
        temp_max_c,
        temp_min_c,
        vent_max_kmh,
        charge_le
    from source
)

select * from renomme