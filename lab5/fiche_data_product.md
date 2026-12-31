# Fiche de data product — VéloCampus

*Auteur : Naji Abdellah (travail individuel) · Version : 1.0 · Date : 31/12/2026*

## 1. Objectif
Décrire l'usage des vélos du campus : quelles stations sont souvent vides ou pleines, quel est l'effet de la pluie et quel est le rythme de la semaine. Destiné aux gestionnaires du service.

## 2. Sources
| Source | Format | Fréquence d'arrivée | Couche d'arrivée |
|---|---|---|---|
| stations | CSV | ponctuelle | bronze |
| trajets | CSV | quotidienne | bronze |
| météo | Excel | hebdomadaire | bronze |
| états des stations | flux Kafka | continu | bronze |

## 3. Parcours de la donnée
```mermaid
flowchart LR
  F[Fichiers CSV et Excel] --> L[landing] -->|NiFi| B[bronze]
  K[Kafka : états des stations] -->|NiFi| B
  B -->|Spark| S[silver]
  S -->|dbt| G[gold]
  G --> M[Metabase]
  A[Airflow, chaque jour à 2 h] -.-> S
  A -.-> G
```

## 4. Description des couches
| Couche | Contenu | Outil qui la produit |
|---|---|---|
| bronze | Données brutes converties en Parquet, rangées par jour | NiFi |
| silver | Données typées et nettoyées, rejets en quarantaine | Spark |
| gold | usage_station_jour, usage_vs_meteo, tension_stations | dbt |

## 5. Dictionnaire de données
| Table | Colonne | Type | Définition | Exemple |
|---|---|---|---|---|
| silver.trajets | trip_id | texte | Identifiant unique du trajet | T20261001-00001 |
| silver.trajets | velo_id | texte | Identifiant du vélo | V088 |
| silver.trajets | station_depart | texte | Station de départ | S15 |
| silver.trajets | debut | texte (date-heure) | Début du trajet | 2026-10-01 00:36:11 |
| silver.trajets | duree_min | décimal | Durée en minutes | 8.02 |
| silver.trajets | type_abonne | texte | etudiant, personnel ou visiteur | etudiant |
| silver.trajets | jour_traitement | texte | Jour passé au traitement (et non jour du trajet) | 2026-10-14 |
| gold.usage_station_jour | nb_departs | entier | Départs d'une station sur un jour | 131 |
| gold.usage_station_jour | duree_moyenne_min | décimal | Durée moyenne de ces trajets | 12.66 |
| gold.usage_vs_meteo | nb_trajets | entier | Trajets commencés pendant l'heure | 149 |
| gold.usage_vs_meteo | categorie_pluie | texte | sec (0 mm), faible (moins de 2 mm), forte (2 mm ou plus) | sec |
| gold.tension_stations | pct_vide | décimal (0 à 1) | Part des mesures sans aucun vélo | 0.0 |
| gold.tension_stations | pct_pleine | décimal (0 à 1) | Part des mesures sans borne libre | 0.5833333333333334 |

## 6. Règles de qualité
Voir `regles_qualite.md` (six règles). Deux sont mises en œuvre et ont été testées en échec : la règle 4 (test dbt `assert_fin_apres_debut`) et la règle 6 (tâche Airflow `verifier_fraicheur`).

## 7. Fraîcheur attendue
Le DAG est planifié chaque jour à 2 h ; les tables gold sont disponibles à la fin de l'exécution. Le dernier jour disponible est le 2026-10-14.

## 8. Limites connues
- Deux semaines de données seulement (1 au 14 octobre 2026), avec peu d'heures de pluie : 294 heures sèches, 17 de pluie faible, 25 de pluie forte.
- 25 674 trajets propres. Rejets : 258 lignes pour station inconnue (129 trajets distincts) et 202 pour durée nulle ou négative (101 trajets distincts).
- La station d'arrivée n'est pas contrôlée.
- Le paramètre `jour` du DAG vaut 2026-10-14 par défaut : il ne suit pas la date d'exécution.
- La tension mesure à la fois les stations vides et pleines, sans les distinguer dans le graphique.

## 9. Comparaison avec un catalogue (OpenMetadata)
Cette fiche est rédigée à la main et doit être mise à jour à chaque changement. Un catalogue peut relever automatiquement les schémas et le lignage, mais les définitions et les limites restent à expliquer par une personne.
