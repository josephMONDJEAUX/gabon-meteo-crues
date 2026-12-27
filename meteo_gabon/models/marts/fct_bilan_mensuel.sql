-- bilan mensuel : pluie face à la normale, jours de forte pluie et jours d'alerte crue de la Komo

with meteo as (
    select * from {{ ref('fct_meteo_jour') }}
),

debit as (
    select * from {{ ref('fct_debit_jour') }}
),

normales as (
    select * from {{ ref('int_pluie_normales_mensuelles') }}
),

pluie_par_mois as (
    select
        cast(date_trunc('month', date_jour) as date)    as debut_mois,             
        sum(pluie_mm)                                   as pluie_mm,
        count(*) filter (where est_forte_pluie)         as jours_forte_pluie,
        count(*)                                        as nb_jours_mesures
    from meteo
    group by 1
),

crue_par_mois as (
    select
        cast(date_trunc('month', date_jour) as date)    as debut_mois,
        max(debit_m3s)                                  as debit_max_m3s,
        count(*) filter (where statut_crue = 'alerte')  as jours_alerte_crue
    from debit
    group by 1
),

bilan as (
    select
        p.debut_mois,
        year(p.debut_mois)                              as annee,
        month(p.debut_mois)                             as mois,
        round(p.pluie_mm, 1)                            as pluie_mm,
        n.pluie_normale_mm,
        round(100 * (p.pluie_mm - n.pluie_normale_mm) / n.pluie_normale_mm, 1)
                                                        as ecart_normale_pct,
        p.jours_forte_pluie,
        round(c.debit_max_m3s, 0)                       as debit_max_m3s,
        c.jours_alerte_crue,
        -- le mois en cours n'est pas terminé : son cumul ne se compare pas encore à la normale
        p.nb_jours_mesures = day(last_day(p.debut_mois)) as est_mois_complet
    from pluie_par_mois as p
    left join normales as n on month(p.debut_mois) = n.mois
    left join crue_par_mois as c on p.debut_mois = c.debut_mois
)

select * from bilan