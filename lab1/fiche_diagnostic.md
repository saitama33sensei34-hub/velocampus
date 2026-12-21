# Fiche de diagnostic — données brutes VéloCampus

| Anomalie | Fichier concerné | Nombre de lignes touchées | Un exemple | Conséquence si on ne la corrige pas |
|---|---|---|---|---|
| Doublons de `trip_id` | trajets_*.csv | … (valeur de `lignes_en_trop`, à reporter) | `T20261001-00269` apparaît 2 fois | Les trajets sont comptés deux fois, les statistiques sont faussées |
| Deux formats de date dans `debut` (et `fin`) | trajets_*.csv | 2 054 au format B (jj/mm/aaaa), 24 101 au format A | `T20261001-01114` : `01/10/2026 13:22` | Conversion avec un seul format : erreur, `NULL`, ou jour/mois inversés sans alerte |
| Stations de départ absentes de `stations.csv` | trajets_*.csv / stations.csv | 129 (S31 : 51, S00 : 46, S99 : 32) | `S99` | Jointures qui perdent ces trajets, analyses par station incomplètes |
| Durées négatives (`fin` < `debut`) | trajets_*.csv | 101 | … (un `trip_id` de la requête `fin_ts < debut_ts`) | Durées moyennes fausses, trajets impossibles dans les calculs |
| Valeurs manquantes | trajets_*.csv | 133 sans `station_arrivee`, 273 sans `type_abonne` | `station_arrivee` vide | Trajet inutilisable pour les flux entre stations (arrivée) ou pour l'analyse par abonnement |
| Virgule décimale dans la météo | meteo.xlsx | 336 (168 par onglet) | `10,4` au lieu de `10.4` | Conversion en nombre impossible, ou textes dans les moyennes |

## Quelle anomalie vous semble la plus dangereuse pour l'analyse finale ?

Les dates à format mixte me semblent les plus dangereuses : avec un parseur permissif, `01/10/2026` peut être lu comme le 10 janvier, sans aucune erreur. Les résultats sont alors faux mais d'apparence normale, donc personne ne le détecte. Les doublons ou les durées négatives, eux, se repèrent par un simple comptage.
