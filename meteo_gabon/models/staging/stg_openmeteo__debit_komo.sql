with source as (
    select * from {{ source('openmeteo', 'debit_komo') }}
),

renomme as (
    select
        cast(date as date)  as date_jour,
        debit_m3s,
        charge_le
    from source
        -- l'API ne fournit pas de débit avant le 01/01/1997 pour ce point de la Komo
    where debit_m3s is not null
)

select * from renomme
