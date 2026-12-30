# Lab 3 : Réponses

## 1. Pourquoi l'identifiant de la station comme clé ?

Kafka utilise la clé pour choisir la partition. Avec `station_id` comme clé, tous les messages d'une même station vont dans la même partition. Comme l'ordre n'est garanti qu'à l'intérieur d'une partition, on garde les états de chaque station dans leur ordre d'envoi. Les différentes stations se répartissent quand même sur les 3 partitions, donc on peut les lire en parallèle.

## 2. Que se passe-t-il si Kafka s'arrête ? Et si c'est NiFi ?

**Si Kafka s'arrête**, le simulateur ne peut plus publier. Le producteur peut garder les messages en mémoire et réessayer pendant un certain temps, mais si la panne dure trop longtemps, si la mémoire est pleine ou si le simulateur est arrêté, ces messages sont perdus.

**Si NiFi s'arrête**, Kafka continue de recevoir et de conserver les messages (pendant la durée de rétention). Le retard (lag) du groupe `nifi_bronze` augmente, puis NiFi reprend à partir de son dernier offset. Pendant notre test, le retard total était de 309 messages avec ConsumeKafka arrêté, puis de 33 après le redémarrage.

## 3. Pourquoi ne pas passer les fichiers de trajets en streaming ?

Les trajets arrivent sous forme de fichiers, par lots, et l'analyse n'a pas besoin de les avoir à la seconde près. L'ingestion par lots du Lab 2 est plus simple à mettre en place et à relancer. Le streaming ajouterait de la complexité (topic, consommateurs, suivi du retard) sans réel bénéfice. Il est utile pour l'état des stations, qui change en continu.

## 4. À quoi sert de rejouer les messages ?

Cela permet de retraiter des données déjà lues, tant que Kafka les conserve, sans demander aux stations de les renvoyer. Par exemple, si une erreur dans le flux NiFi produit de mauvais fichiers Parquet pendant une matinée, on corrige le flux, on remet l'offset du groupe `nifi_bronze` en arrière et on reconstruit les données. Il faut alors gérer les doublons avec les anciens fichiers.

## Remarque sur la vérification

Nous avons obtenu 256 712 lignes pour 30 stations, dont 112 922 doublons sur le couple (station, horodatage). Nous les gardons en bronze, car le nettoyage est prévu au Lab 4.
