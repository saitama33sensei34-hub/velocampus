-- GOLD · usage_station_jour
-- Question : combien de départs et quelle durée moyenne, par station et par jour ?
-- Source   : silver.trajets (colonnes : station_depart, jour, duree_min)
{{ config(post_hook="COPY {{ this }} TO '{{ env_var('LAKE_ROOT', 's3://') }}gold/usage_station_jour/data.parquet' (FORMAT PARQUET)") }}

with trajets as (
    select
        station_depart::varchar as station_id,
        jour::date              as jour,
        duree_min::double       as duree_min
    from {{ source('silver', 'trajets') }}
    where station_depart is not null
      and jour is not null
)

select
    station_id,
    jour,
    count(*)::bigint                           as nb_departs,
    round(avg(duree_min), 2)::double           as duree_moyenne_min,
    station_id || '_' || cast(jour as varchar) as cle_station_jour
from trajets
group by
    station_id,
    jour