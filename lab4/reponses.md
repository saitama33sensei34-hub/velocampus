# Lab 4 — VéloCampus : Mes réponses

## Partie C — Questions métier (DuckDB sur la couche gold)

### 1. Quelles sont les cinq stations les plus souvent vides entre 7 h et 9 h ?
En interrogeant la table `tension_stations` sur les heures `7` et `8` (480 mesures par station), j'obtiens le classement suivant :

| Rang | Station | Nom | Zone | Part du temps vide |
|---|---|---|---|---|
| 1 | S04 | Résidence Ouest | Résidences | 34,17 % (0,341667) |
| 2 | S06 | Foyer Étudiant | Résidences | 32,29 % (0,322917) |
| 3 | S01 | Résidence Nord | Résidences | 26,67 % (0,266667) |
| 4 | S02 | Résidence Sud | Résidences | 23,54 % (0,235417) |
| 5 | S05 | Cité Jardins | Résidences | 21,88 % (0,218750) |

Je remarque que les cinq stations les plus souvent vides le matin se trouvent toutes dans la zone **Résidences** : c'est logique, les étudiants partent en cours en même temps à cette heure-là.

### 2. La pluie fait-elle baisser le nombre de trajets par heure ?
D'après ma requête sur `usage_vs_meteo` :
* Par temps **sec** : **79,76** trajets par heure en moyenne.
* Par **forte pluie** : **44,16** trajets par heure en moyenne.
* Différence : **-35,60** trajets par heure, soit une baisse de **44,64 %**.

Oui, la pluie fait nettement chuter l'utilisation des vélos.

### 3. À quelle heure y a-t-il le plus de départs ? Est-ce que ça change le week-end ?
En regroupant `usage_vs_meteo` par `est_weekend` et `heure_du_jour`, je vois que :
* En **semaine**, le pic est à **8 h** (2 154 trajets au total).
* Le **week-end**, le volume est beaucoup plus faible, mais le pic reste aussi à **8 h** (402 trajets au total).

L'heure de pointe ne change donc pas entre la semaine et le week-end dans mes résultats.

### Comparaison entre DuckDB et Dremio
*(À compléter après la démonstration)*
Avec DuckDB, j'ai apprécié de pouvoir exécuter mes requêtes SQL directement dans Jupyter sur les fichiers Parquet de MinIO, sans rien déployer de plus et avec une exécution très rapide. Dremio, de son côté, apporte une vraie interface graphique web, plus pratique pour explorer les tables à plusieurs ou connecter des outils de BI.

---

## Questions pour comprendre

1. **Pourquoi met-on les lignes invalides en quarantaine au lieu de les supprimer ?**
   J'évite de les supprimer en silence pour garder une trace et pouvoir vérifier d'où viennent les erreurs (par exemple grâce à la colonne `motif`). Cela me permet aussi de comparer le nombre de lignes rejetées avec ma fiche de diagnostic du Lab 1, et de les retraiter plus tard si je découvre un bug dans mon code.

2. **La règle « une durée ne peut pas être négative » se trouve-t-elle mieux dans Spark (silver) ou dans un test dbt (gold) ?**
   Je la place en priorité dans **Spark (silver)** avec une mise en quarantaine. C'est un problème sur des lignes précises qui fausserait toutes les moyennes et les calculs en aval si je les laissais passer. Un test dbt en gold reste intéressant ensuite, mais plutôt comme filet de sécurité pour vérifier qu'aucune régression n'est passée.

3. **Que se passe-t-il si je relance deux fois le traitement d'une même journée ? Comment mon code l'empêche-t-il de créer des doublons ?**
   Dans Spark, l'option `partitionOverwriteMode = dynamic` remplace uniquement la partition `jour=...` concernée au lieu d'ajouter de nouvelles lignes. En combinant ça avec `dropDuplicates` sur les clés métier (`trip_id` pour les trajets, `(station_id, horodatage)` pour les états de stations), mon traitement devient rejouable : les nombres de lignes restent identiques si je le relance.

4. **Quel est l'intérêt d'un test dbt automatique par rapport à une vérification manuelle ?**
   Une vérification manuelle est longue et facile à oublier après une modification. Les tests dbt sont versionnés dans Git, tournent automatiquement à chaque `dbt build` (et plus tard dans Airflow), et m'indiquent tout de suite quelle table, quelle règle et combien de lignes posent problème.