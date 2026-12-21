# Convention de chemins dans le lac


Où rangeriez-vous le fichier `trajets_2026-10-01.csv` une fois ingéré dans le bucket `bronze` ? Proposition de départ : `bronze/trajets/jour=2026-10-01/`.

1. **Votre chemin complet pour ce fichier :**
   `bronze/trajets/jour=2026-10-01/trajets_2026-10-01.csv`

2. **Pourquoi la date apparaît-elle dans le chemin ?**
   - On retrouve un jour précis sans ouvrir les fichiers.
   - On charge une période (semaine, mois) en filtrant sur le préfixe, sans parcourir toute la source.
   - DuckDB et Spark reconnaissent `jour=...` (partitionnement de type Hive) et ne lisent que les partitions utiles.
   - On peut rejouer ou corriger un seul jour sans toucher aux autres.

3. **Que se passe-t-il si on relance l'ingestion deux fois pour le même jour ? Quel nom de fichier évite les doublons ?**
   Avec un nom déterministe (le nom de la source, `trajets_2026-10-01.csv`), le même jour donne toujours la même clé : le second dépôt remplace l'objet au lieu d'en créer un autre. Un nom qui change à chaque exécution (horodatage d'ingestion, identifiant aléatoire) créerait un second fichier avec les mêmes données, donc des doublons.

4. **Et pour les autres sources :**

| Source | Chemin proposé |
|---|---|
| Stations | `bronze/stations/stations.csv` |
| Météo | `bronze/meteo/semaine=2026-10-01/meteo.xlsx` |
| États des stations | `bronze/etats_stations/jour=2026-10-01/etats_stations_2026-10-01.csv` |

Logique générale : `<couche>/<source>/<partition=valeur>/<nom_de_fichier_fixe>`
