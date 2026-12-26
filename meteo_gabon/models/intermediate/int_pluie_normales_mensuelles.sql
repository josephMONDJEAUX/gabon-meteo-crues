-- normale de pluie par mois, calculée sur la période de référence 1991-2020

with meteo as (
    select * from {{ ref('stg_openmeteo__meteo_libreville') }}
),

cumul_par_mois as (
    -- total de pluie pour chaque mois de chaque année (ex. mars 1995 = 312 mm)
    select
        year(date_jour)     as annee,
        month(date_jour)    as mois,
        sum(pluie_mm)       as pluie_mois_mm
    from meteo
    where year(date_jour) between 1991 and 2020
    group by 1, 2
),

normales as (
    -- moyenne de ces 30 totaux pour chaque mois
    select
        mois,
        round(avg(pluie_mois_mm), 1)    as pluie_normale_mm,
        count(*)                        as nb_annees
    from cumul_par_mois
    group by mois
)

select * from normales
order by mois