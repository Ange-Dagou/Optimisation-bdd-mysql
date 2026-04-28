-- =====================================================================
-- 03 - Partitionnement de tables
-- =====================================================================
-- Quand une table devient enorme (dizaines de millions de lignes),
-- meme avec des index, certaines requetes restent lentes parce que
-- MySQL doit parcourir un gros volume de donnees.
--
-- Le partitionnement decoupe logiquement la table en plusieurs morceaux
-- (partitions), tout en gardant une seule table aux yeux de l'application.
-- MySQL peut alors lire seulement la ou les partitions concernees par
-- la requete : c'est ce qu'on appelle le "partition pruning".
-- =====================================================================


-- =====================================================================
-- CAS 1 : Partitionnement par RANGE (sur une date)
-- =====================================================================
-- Tres efficace quand les requetes filtrent souvent sur une periode.
-- Exemple typique : table de transactions avec beaucoup de requetes
-- du type WHERE date_transaction BETWEEN ... AND ...

CREATE TABLE transactions (
    id BIGINT NOT NULL AUTO_INCREMENT,
    client_id INT NOT NULL,
    montant DECIMAL(10, 2) NOT NULL,
    date_transaction DATE NOT NULL,
    PRIMARY KEY (id, date_transaction)  -- la cle de partition doit etre dans la PK
)
ENGINE = InnoDB
PARTITION BY RANGE (YEAR(date_transaction)) (
    PARTITION p_2021 VALUES LESS THAN (2022),
    PARTITION p_2022 VALUES LESS THAN (2023),
    PARTITION p_2023 VALUES LESS THAN (2024),
    PARTITION p_2024 VALUES LESS THAN (2025),
    PARTITION p_2025 VALUES LESS THAN (2026),
    PARTITION p_futur VALUES LESS THAN MAXVALUE
);

-- Maintenant, cette requete ne lira que la partition p_2024 :
EXPLAIN PARTITIONS
SELECT SUM(montant)
FROM transactions
WHERE date_transaction BETWEEN '2024-01-01' AND '2024-12-31';

-- Dans la sortie EXPLAIN, la colonne "partitions" doit afficher "p_2024".


-- Ajouter une nouvelle partition pour une nouvelle annee
-- ---------------------------------------------------------------------
ALTER TABLE transactions
    REORGANIZE PARTITION p_futur INTO (
        PARTITION p_2026 VALUES LESS THAN (2027),
        PARTITION p_futur VALUES LESS THAN MAXVALUE
    );


-- Supprimer une vieille partition (archivage)
-- ---------------------------------------------------------------------
-- Au lieu de faire un DELETE WHERE date < '2022-01-01' qui peut prendre
-- des heures, on supprime simplement la partition concernee : instantane.
ALTER TABLE transactions DROP PARTITION p_2021;


-- =====================================================================
-- CAS 2 : Partitionnement par HASH (sur un identifiant)
-- =====================================================================
-- Utile pour repartir uniformement les lignes selon une cle, quand il
-- n'y a pas de notion temporelle. Exemple : repartir les clients sur
-- 8 partitions selon leur ID.

CREATE TABLE clients (
    id INT NOT NULL AUTO_INCREMENT,
    nom VARCHAR(100) NOT NULL,
    email VARCHAR(150),
    PRIMARY KEY (id)
)
ENGINE = InnoDB
PARTITION BY HASH(id) PARTITIONS 8;

-- MySQL repartit automatiquement les lignes sur les 8 partitions.
-- Une requete WHERE id = 12345 lira directement la partition n°5
-- (12345 modulo 8) sans toucher aux 7 autres.


-- =====================================================================
-- Lister les partitions d'une table
-- =====================================================================
SELECT
    partition_name,
    partition_method,
    table_rows,
    ROUND(data_length / 1024 / 1024, 2) AS taille_mo
FROM information_schema.partitions
WHERE table_schema = 'nom_de_la_base'
  AND table_name = 'transactions'
  AND partition_name IS NOT NULL
ORDER BY partition_ordinal_position;


-- =====================================================================
-- Points d'attention
-- =====================================================================
-- 1. La colonne utilisee pour partitionner DOIT faire partie de toutes
--    les cles uniques (PK et UNIQUE) de la table.
--
-- 2. Le partitionnement n'est PAS toujours benefique. Il l'est quand :
--      - la table est tres volumineuse (> 10 millions de lignes)
--      - les requetes filtrent souvent sur la cle de partition
--    Sinon il peut meme degrader les performances.
--
-- 3. Le nombre de partitions par table est limite (1024 dans MySQL 5.7,
--    8192 dans 8.0). Eviter de creer des centaines de partitions inutiles.
--
-- 4. Toujours valider avec EXPLAIN PARTITIONS que MySQL fait bien le
--    partition pruning sur les requetes ciblees.
