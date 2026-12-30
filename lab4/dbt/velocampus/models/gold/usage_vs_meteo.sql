-- GOLD · usage_vs_meteo
-- Question : combien de trajets par heure, selon la température et la pluie ?
-- Sources  : silver.meteo (une ligne par heure) et silver.trajets
{{ config(post_hook="COPY {{ this }} TO '{{ env_var('LAKE_ROOT', 's3://') }}gold/usage_vs_meteo/data.parquet' (FORMAT PARQUET)") }}

with trajets_parsed as (
    select
        coalesce(
            try_strptime(debut::varchar, '%Y-%m-%d %H:%M:%S'),
            try_strptime(debut::varchar, '%d/%m/%Y %H:%M')
        ) as debut_ts
    from {{ source('silver', 'trajets') }}
    where debut is not null
),

trajets_par_heure as (
    select
        date_trunc('hour', debut_ts) as heure,
        count(*)::bigint             as nb_trajets
    from trajets_parsed
    where debut_ts is not null
    group by 1
),

meteo_clean as (
    select
        date_trunc('hour', heure::timestamp) as heure,
        temperature::double                  as temperature,
        pluie_mm::double                     as pluie_mm
    from {{ source('silver', 'meteo') }}
    where heure is not null
)

select
    m.heure,
    coalesce(t.nb_trajets, 0)::bigint as nb_trajets,
    m.temperature,
    m.pluie_mm,
    case
        when coalesce(m.pluie_mm, 0) = 0 then 'sec'
        when m.pluie_mm < 2 then 'faible'
        else 'forte'
    end::varchar as categorie_pluie,
    extract(isodow from m.heure)::bigint as jour_semaine,
    (extract(isodow from m.heure) in (6, 7))::boolean as est_weekend,
    extract(hour from m.heure)::bigint as heure_du_jour
from meteo_clean m
left join trajets_par_heure t
    on m.heure = t.heure