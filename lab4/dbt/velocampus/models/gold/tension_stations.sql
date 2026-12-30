-- GOLD · tension_stations
-- Question : pour chaque station et chaque heure de la journée, quelle part du temps est-elle vide ou pleine ?
-- Sources  : silver.etats_stations et silver.stations (nom et zone)
{{ config(post_hook="COPY {{ this }} TO '{{ env_var('LAKE_ROOT', 's3://') }}gold/tension_stations/data.parquet' (FORMAT PARQUET)") }}

with etats as (
    select
        station_id::varchar            as station_id,
        horodatage::timestamp          as horodatage,
        velos_dispo::bigint            as velos_dispo,
        bornes_libres::bigint          as bornes_libres
    from {{ source('silver', 'etats_stations') }}
    where horodatage is not null
),

stations as (
    select
        station_id::varchar as station_id,
        nom::varchar        as nom,
        zone::varchar       as zone
    from {{ source('silver', 'stations') }}
)

select
    e.station_id,
    s.nom,
    s.zone,
    extract(hour from e.horodatage)::bigint as heure_du_jour,
    count(*)::bigint as nb_mesures,
    avg(case when e.velos_dispo = 0 then 1.0 else 0.0 end)::double as pct_vide,
    avg(case when e.bornes_libres = 0 then 1.0 else 0.0 end)::double as pct_pleine
from etats e
left join stations s
    on e.station_id = s.station_id
group by
    e.station_id,
    s.nom,
    s.zone,
    extract(hour from e.horodatage)