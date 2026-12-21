# Lab 2 : Ingestion batch avec Apache NiFi

## Ce que j'ai fait

J'ai construit trois flux NiFi qui prennent les fichiers du bucket `landing` (MinIO), les convertissent en Parquet et les rangent dans `bronze`. Les processeurs sont les mêmes pour les trois : ListS3, FetchS3Object, ConvertRecord, UpdateAttribute, PutS3Object. Pour la météo, j'ai ajouté ConvertExcelToCSVProcessor avant ConvertRecord.

- Flux A : `stations.csv` donne `bronze/stations/stations.parquet`.
- Flux B : les 14 fichiers de trajets donnent `bronze/trajets/jour=<date>/trajets.parquet`. L'attribut `jour` est extrait du nom du fichier.
- Flux C : `meteo.xlsx` donne un fichier Parquet par onglet dans `bronze/meteo/`.

Le CSVReader lit tout en texte (stratégie "Use String Fields From Header"), pour ne pas deviner les types en bronze.

## Ce que j'ai observé

**Problème d'installation.** L'image NiFi 2.4.0 du kit n'avait pas le module Parquet : le type `ParquetRecordSetWriter` n'apparaissait pas dans la liste. J'ai téléchargé `nifi-parquet-nar` et `nifi-hadoop-libraries-nar` (version 2.4.0) et je les ai copiés dans le dossier `lib` du conteneur. Il a fallu les recopier après la recréation du conteneur.

**Back-pressure.** J'ai mis le seuil à 2 objets sur la connexion avant PutS3Object. La file avant UpdateAttribute est montée à 12 objets pendant que celle d'après restait bloquée à 2, donc le flux était bien freiné en amont.

**Panne de MinIO.** Quand j'ai arrêté MinIO, PutS3Object a échoué avec `UnknownHostException: minio`. ListS3 a aussi échoué, parce que MinIO est à la fois la source et la destination. Les fichiers qui étaient en train d'être écrits ont été perdus, parce que ma relation `failure` était encore en "terminate". Je les ai retraités ensuite en faisant "Clear state" sur ListS3.

**Relation failure.** Pour la voir en action, j'ai remplacé le bucket de PutS3Object par un bucket qui n'existe pas. Les 15 FlowFiles sont partis dans la file `failure` (erreur `NoSuchBucket`, code 404), vers LogAttribute que j'avais arrêté. Rien n'a été perdu.

**Fichier invalide.** `trajets_corrompu.csv` n'est pas sorti par `failure` dans le flux normal. Il a été converti et écrit dans `bronze/trajets/jour=corrompu/trajets.parquet` (861 octets). Il a des colonnes en trop, une valeur `pas-une-date` et une ligne tronquée, mais comme le CSVReader lit tout en texte, ConvertRecord ne le rejette pas. C'est cohérent avec la règle de bronze : on ne valide rien, on corrigera en silver.

**Rejeu.** J'ai fait "Clear state" sur ListS3 et relancé. Il n'y a pas eu de doublons : `trajets.parquet` a juste été réécrit (l'heure de modification a changé). Sur une copie du flux avec `${now():format('HHmmss')}` dans la clé, j'ai obtenu un fichier supplémentaire à chaque exécution (par exemple `213157.parquet` à côté de `trajets.parquet` dans `jour=2026-10-01`).

**Provenance.** Dans "View data provenance" de PutS3Object, chaque fichier a trois événements : SEND, ATTRIBUTES_MODIFIED et DROP. Pour `trajets_2026-10-14.csv`, les attributs montrent `jour = 2026-10-14`, `date_ingestion = 2026-12-21`, `mime.type = application/parquet` et `record.count = 2292`.

**Météo.** [à compléter : ce que j'ai vu dans le notebook pour la virgule décimale, et le nombre d'onglets]

## Questions pour comprendre

**1. Pourquoi ne corrige-t-on rien dans la couche bronze ?**

Bronze doit garder les données comme elles sont arrivées. Si on corrige dès l'entrée, on perd l'original et on ne peut plus rien refaire si une correction est mauvaise. On ne verrait plus non plus les vrais défauts de la source. Je l'ai vu avec `trajets_corrompu.csv` : il est entré tel quel, avec ses défauts. Les corrections se feront en silver, au Lab 4.

**2. Quelle est la différence entre un attribut et le contenu d'un FlowFile ?**

Le contenu, c'est le fichier lui-même (les octets, ici le CSV puis le Parquet). Les attributs sont des informations sur ce fichier, sous forme clé/valeur : `filename`, `source`, `jour`, `date_ingestion`, `record.count`. On les modifie avec UpdateAttribute sans toucher au contenu. NiFi s'en sert pour router les fichiers ou construire la clé de sortie, comme `trajets/jour=${jour}/trajets.parquet`.

**3. Pourquoi une clé de sortie déterministe rend-elle le flux rejouable ?**

Parce qu'un même fichier d'entrée donne toujours la même clé de sortie. Si je rejoue le flux, PutS3Object écrit au même endroit et remplace l'objet existant, donc il n'y a pas de doublon. Avec l'heure dans la clé, chaque exécution crée un nouveau fichier, et j'ai bien eu des doublons dans mon test.

**4. À quoi sert la back-pressure ? Que se passerait-il sans elle quand MinIO est lent ?**

Elle sert à ralentir un processeur quand la file qui le suit est pleine, pour ne pas accumuler trop de données. Sans elle, avec un MinIO lent, la file ne serait jamais limitée : les processeurs d'avant continueraient à envoyer, et les FlowFiles s'empileraient sur le disque et en mémoire de NiFi jusqu'à le saturer et risquer de le faire planter.

