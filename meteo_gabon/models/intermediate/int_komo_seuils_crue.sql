-- seuils de crue de la Komo, calculés sur toute la période disponible (depuis 1997)

with debit as (
    select * from {{ ref('stg_openmeteo__debit_komo') }}
),

seuils as (
    select
        round(avg(debit_m3s), 0)                  as debit_moyen_m3s,
        round(quantile_cont(debit_m3s, 0.90), 0)  as seuil_vigilance_m3s,
        round(quantile_cont(debit_m3s, 0.95), 0)  as seuil_alerte_m3s,
        round(max(debit_m3s), 0)                  as debit_max_m3s,
        count(*)                                  as nb_jours
    from debit
)

select * from seuils