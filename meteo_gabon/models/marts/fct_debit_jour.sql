-- débit journalier de la Komo avec son statut de crue (normal / vigilance / alerte)

with debit as (
    select * from {{ ref('stg_openmeteo__debit_komo') }}
),

seuils as (
    select * from {{ ref('int_komo_seuils_crue') }}
),

avec_statut as (
    select
        debit.date_jour,
        debit.debit_m3s,
        case
            when debit.debit_m3s >= seuils.seuil_alerte_m3s then 'alerte'
            when debit.debit_m3s >= seuils.seuil_vigilance_m3s then 'vigilance'
            else 'normal'
        end as statut_crue
    from debit
    cross join seuils
)

select * from avec_statut