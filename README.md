# Optimisation de bases de données MySQL

Ce dépôt rassemble les techniques d'optimisation que j'ai mises en pratique lors de mon stage de fin d'études BTS (Informatique – Développeur d'Applications) en Côte d'Ivoire, dans le cadre d'un projet d'optimisation des performances d'une base de données MySQL en production.

Pour des raisons de confidentialité, je ne donne pas les noms de l'entreprise, de l'application ni des tables internes. Les exemples SQL présentés ici sont des reformulations génériques que j'ai écrites pour illustrer chaque technique.

## Contexte du projet

Une application nationale (gestion de compteurs prépayé / post-payé) reposait sur une base de données MySQL volumineuse. Le moteur de stockage initial était MyISAM, et certaines requêtes critiques mettaient plusieurs secondes à s'exécuter, ce qui ralentissait l'application en production.

Mon travail a consisté à analyser les goulets d'étranglement, puis à appliquer 4 axes d'optimisation :

1. Migration du moteur de stockage vers InnoDB
2. Réglage des paramètres serveur dans le fichier `my.ini`
3. Création d'index stratégiques sur les colonnes de jointure et de filtre
4. Partitionnement des tables les plus volumineuses

**Résultat obtenu** : réduction d'environ 43% du temps de réponse moyen des requêtes SQL critiques.

## Structure du dépôt

```
optimisation-bdd-mysql/
├── exemples_sql/
│   ├── 01_migration_innodb.sql      # Conversion MyISAM -> InnoDB
│   ├── 02_indexation.sql            # Création d'index stratégiques
│   └── 03_partitionnement.sql       # Partitionnement par RANGE et HASH
├── config_mysql/
│   └── my.ini.example               # Paramètres serveur a ajuster
└── README.md
```

## Les 4 axes d'optimisation

### 1. Migration MyISAM vers InnoDB

MyISAM ne gère pas les transactions ni le verrouillage au niveau ligne, ce qui pose problème dès qu'il y a beaucoup d'écritures simultanées. InnoDB est aujourd'hui le moteur recommandé par défaut pour la plupart des applications, et il offre :

- Le support des transactions (ACID)
- Le verrouillage au niveau ligne (et non au niveau table)
- La gestion des clés étrangères
- Une meilleure résistance aux pannes (crash recovery)

Voir `exemples_sql/01_migration_innodb.sql` pour les commandes ALTER TABLE.

### 2. Configuration du serveur MySQL

Plusieurs paramètres dans le fichier `my.ini` (ou `my.cnf` sous Linux) ont un impact direct sur les performances. Le plus important pour InnoDB est le `innodb_buffer_pool_size`, qui détermine la quantité de mémoire RAM allouée au cache des données et index. La règle classique est de l'ajuster à environ 70-80% de la RAM disponible sur un serveur dédié à MySQL.

Voir `config_mysql/my.ini.example` pour les paramètres clés et leurs valeurs recommandées.

### 3. Création d'index stratégiques

Un index permet à MySQL de retrouver rapidement les lignes correspondant à une condition WHERE ou à une jointure, sans scanner toute la table. Mais attention : trop d'index ralentit les écritures (INSERT, UPDATE, DELETE) car il faut maintenir chaque index à jour.

L'idée est donc d'identifier les requêtes les plus fréquentes (avec `EXPLAIN`) et de créer des index seulement sur les colonnes vraiment sollicitées.

Voir `exemples_sql/02_indexation.sql` pour des exemples d'index simples, composites et sur clés étrangères.

### 4. Partitionnement des tables

Quand une table devient très volumineuse (plusieurs dizaines de millions de lignes), même avec des index, certaines requêtes restent lentes parce que MySQL doit parcourir un grand volume de données. Le partitionnement consiste à découper logiquement la table en plusieurs morceaux (partitions), tout en gardant une seule table aux yeux de l'application.

Deux types de partitionnement m'ont été utiles :

- **Partitionnement par RANGE** : utile pour les données temporelles (par année, par mois...). MySQL ne lit que la partition correspondant à la période demandée.
- **Partitionnement par HASH** : utile pour répartir uniformément les lignes selon une clé (par exemple un identifiant client).

Voir `exemples_sql/03_partitionnement.sql` pour les deux cas.

## Méthodologie suivie

L'optimisation d'une base de données ne se fait pas au hasard. La démarche que j'ai suivie est la suivante :

1. **Mesure avant optimisation** : utiliser `EXPLAIN` sur les requêtes lentes pour comprendre le plan d'exécution, et chronométrer leur durée
2. **Identification des goulets** : repérer les tables qui font des full scans, les jointures sans index, les requêtes qui lisent trop de lignes
3. **Application progressive des optimisations** : changer un paramètre à la fois pour pouvoir mesurer son effet
4. **Mesure après optimisation** : refaire les mêmes tests pour quantifier le gain

C'est cette approche méthodique qui m'a permis d'arriver à une réduction de 43% du temps de réponse moyen.

## Compétences mobilisées

- SQL avancé (DDL, requêtes complexes, EXPLAIN)
- Administration MySQL (configuration serveur, monitoring)
- Moteurs de stockage InnoDB / MyISAM
- Indexation et stratégies de partitionnement
- Démarche d'optimisation par mesure et itération

## Pour aller plus loin

- Documentation officielle MySQL sur InnoDB : https://dev.mysql.com/doc/refman/8.0/en/innodb-storage-engine.html
- Documentation sur le partitionnement : https://dev.mysql.com/doc/refman/8.0/en/partitioning.html

## Auteur

**Dagou Vavo Ange Mondésire** – angedagou08@gmail.com
Étudiant en Licence MIASHS à l'Université Toulouse 2 Jean Jaurès.
