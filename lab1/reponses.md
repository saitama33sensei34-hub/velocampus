# Lab 1 — Réponses

## Comparaison CSV / Parquet (étape 5)

| | CSV | Parquet |
|---|---|---|
| Taille d'une journée de trajets | 184 Ko | 51 Ko |
| Taille des données × 50 | 96,8 Mo | 3,4 Mo |
| Temps de la requête (moyenne de 3 mesures) | … (1ʳᵉ mesure : 0,99 s) | … (1ʳᵉ mesure : 0,06 s) |

## Questions pour comprendre

1. **Pourquoi ne corrige-t-on pas directement les fichiers sources, mais seulement des copies ?**
   Les fichiers sources sont la référence : les modifier ferait perdre la trace de ce qui est vraiment arrivé et empêcherait de rejouer le nettoyage ou de corriger une erreur de traitement. Avec des copies, on peut tout refaire depuis le brut et auditer les changements.

2. **Quelle différence y a-t-il entre un dossier d'un disque classique et un préfixe dans un bucket ?**
   Sur un disque, un dossier est un vrai objet qui contient des fichiers. Dans un bucket, l'espace est plat : chaque objet a un nom complet (ex. `trajets/jour=2026-10-01/fichier.csv`). Le préfixe n'est que le début de ce nom, affiché comme un dossier par commodité.

3. **Pourquoi calculer une moyenne sur une colonne est-il plus rapide sur un fichier Parquet que sur un CSV ?**
   Parquet range les données colonne par colonne : pour une moyenne, on ne lit que cette colonne. Le CSV est stocké ligne par ligne, donc il faut lire et analyser toutes les colonnes. Parquet est aussi compressé et garde les types, alors que le CSV doit être converti à chaque lecture.

4. **Parmi les anomalies trouvées, laquelle vous semble la plus dangereuse pour l'analyse finale, et pourquoi ?**
   Les dates à format mixte (2 054 lignes en `jj/mm/aaaa`) : un parseur permissif peut lire `01/10/2026` comme le 10 janvier, sans erreur ni avertissement. Les résultats sont faux mais d'apparence normale, donc l'erreur passe inaperçue.

5. **(Étape 3) Pourquoi déposer deux fois les mêmes fichiers ne crée-t-il pas de doublon dans le bucket ?**
   Le nom de l'objet (son chemin complet) est la clé : redéposer le même fichier au même chemin remplace l'objet existant au lieu d'en créer un second. L'ingestion est donc idempotente.
