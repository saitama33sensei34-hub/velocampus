# Règles de qualité VéloCampus

| # | Dimension | Règle | Couche | Outil de contrôle | Seuil d'alerte |
|---|---|---|---|---|---|
| 1 | Unicité | Un `trip_id` n'apparaît qu'une fois | silver | Spark (`dropDuplicates`) | 0 doublon toléré |
| 2 | Complétude | `trip_id` est renseigné | silver | Spark (quarantaine) | au moins 1 rejet |
| 3 | Validité | `debut` et `fin` sont des dates lisibles (AAAA-MM-JJ ou JJ/MM/AAAA) | silver | Spark (quarantaine) | au moins 1 rejet |
| 4 | Cohérence | `fin` est postérieure à `debut` | silver | Spark (quarantaine) et test dbt | plus de 2 % des trajets |
| 5 | Cohérence | `station_depart` existe dans le référentiel des stations | silver | Spark (quarantaine) | plus de 2 % des trajets |
| 6 | Fraîcheur | Le dernier jour de gold n'est pas antérieur au jour traité | gold | Airflow (`verifier_fraicheur`) | bloquant |
