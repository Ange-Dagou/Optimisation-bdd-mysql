-- =====================================================================
-- 01 - Migration MyISAM vers InnoDB
-- =====================================================================
-- Le moteur MyISAM ne supporte pas les transactions ni le verrouillage
-- au niveau ligne. Pour une application avec beaucoup d'ecritures
-- concurrentes, InnoDB est presque toujours preferable.
-- =====================================================================


-- 1. Verifier le moteur de stockage actuel d'une table
-- ---------------------------------------------------------------------
SHOW TABLE STATUS WHERE Name = 'ma_table';
-- La colonne "Engine" indique le moteur (MyISAM, InnoDB, etc.)


-- 2. Lister toutes les tables d'une base avec leur moteur
-- ---------------------------------------------------------------------
SELECT
    table_name,
    engine,
    table_rows,
    ROUND(data_length / 1024 / 1024, 2) AS data_mo,
    ROUND(index_length / 1024 / 1024, 2) AS index_mo
FROM information_schema.tables
WHERE table_schema = 'nom_de_la_base'
ORDER BY data_length DESC;


-- 3. Convertir une table de MyISAM vers InnoDB
-- ---------------------------------------------------------------------
ALTER TABLE ma_table ENGINE = InnoDB;

-- Pour les grosses tables, l'operation peut etre longue (verrouillage
-- pendant la conversion). Il vaut mieux la faire pendant une periode
-- de faible charge.


-- 4. Convertir toutes les tables MyISAM d'une base en une seule fois
-- ---------------------------------------------------------------------
-- Cette requete genere automatiquement les ALTER TABLE pour chaque
-- table MyISAM. On peut copier le resultat et l'executer.
SELECT CONCAT('ALTER TABLE ', table_name, ' ENGINE=InnoDB;') AS commande
FROM information_schema.tables
WHERE table_schema = 'nom_de_la_base'
  AND engine = 'MyISAM';


-- 5. Verifier le moteur de stockage par defaut du serveur
-- ---------------------------------------------------------------------
SHOW VARIABLES LIKE 'default_storage_engine';

-- Pour le definir comme InnoDB de maniere permanente, il faut l'ajouter
-- dans le fichier my.ini :
--   [mysqld]
--   default-storage-engine = InnoDB


-- =====================================================================
-- Points d'attention
-- =====================================================================
-- 1. InnoDB consomme plus de memoire que MyISAM.
--    Il faut adapter innodb_buffer_pool_size en consequence.
--
-- 2. Les FULLTEXT INDEX existaient seulement sur MyISAM jusqu'en MySQL 5.6.
--    A partir de 5.6, ils sont aussi disponibles sur InnoDB.
--
-- 3. Apres conversion, faire un OPTIMIZE TABLE sur les grosses tables
--    pour reduire la fragmentation :
--      OPTIMIZE TABLE ma_table;
