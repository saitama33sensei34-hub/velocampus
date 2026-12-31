# Comprendre le pipeline VéloCampus

Le campus prête des vélos. Nous voulons savoir quand et où ils manquent. Les données brutes contiennent des erreurs : un **pipeline** les nettoie et les résume, étape par étape.

```mermaid
flowchart LR
  A[Fichiers et capteurs] --> B[bronze : copie brute]
  B --> C[silver : données propres]
  C --> D[gold : résumés]
  D --> E[Tableau de bord]
  C -.-> Q[quarantaine : lignes refusées]
```

1. **D'où viennent les données ?** Les trajets, les stations et la météo arrivent sous forme de fichiers. L'état des stations arrive en continu.
2. **Bronze** : on garde une copie des données telles qu'elles sont arrivées, pour pouvoir toujours recommencer.
3. **Silver** : Spark vérifie chaque trajet, comprend les deux formats de date et retire les doublons. Une ligne refusée va en quarantaine avec son motif.
4. **Gold** : dbt calcule trois tableaux de résumés et les teste.
5. **Tableau de bord** : Metabase les transforme en graphiques.

## Qui lance tout cela ?
Airflow, chaque jour à 2 h : il attend les fichiers, nettoie, calcule, vérifie la fraîcheur puis écrit un rapport.

## Et si quelque chose tombe en panne ?
La tâche est réessayée 3 fois, à 2 minutes d'intervalle. Si elle échoue encore, elle devient rouge et les suivantes ne s'exécutent pas. On lit son journal, on corrige, puis on clique sur **Clear**. On peut relancer sans créer de doublons, car les résultats sont remplacés et non ajoutés.

**Ce que nous avons appris** : notre premier nettoyage refusait environ 2 000 bons trajets, seulement parce que leur date était écrite au format JJ/MM/AAAA.
