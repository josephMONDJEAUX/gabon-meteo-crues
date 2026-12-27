-- météo journalière à Libreville, avec un repère "forte pluie" (50 mm ou plus dans la journée)

with donnees as (
    select * from {{ ref('stg_openmeteo__meteo_libreville') }}
),

meteo as (
    select
        date_jour,
        pluie_mm,
        heures_pluie,
        temp_max_c,
        temp_min_c,
        vent_max_kmh,
        pluie_mm >= 50 as est_forte_pluie
    from donnees
)

select * from meteo