-- =====================================================================
-- 02 - Indexation strategique
-- =====================================================================
-- Un index permet a MySQL de retrouver des lignes rapidement sans
-- scanner toute la table. Mais trop d'index ralentit les ecritures.
-- L'objectif est d'ajouter UNIQUEMENT les index reellement utiles.
-- =====================================================================


-- 1. Analyser une requete avec EXPLAIN pour identifier les manques
-- ---------------------------------------------------------------------
-- EXPLAIN affiche le plan d'execution d'une requete. Sans index,
-- on voit souvent "type: ALL" (full table scan).

EXPLAIN
SELECT * FROM clients
WHERE ville = 'Toulouse' AND date_inscription >= '2024-01-01';

-- Colonnes importantes dans la sortie EXPLAIN :
--   type    : ALL = full scan (mauvais), ref/range/eq_ref = index utilise
--   key     : nom de l'index utilise (NULL = aucun)
--   rows    : nombre de lignes examinees (a minimiser)


-- 2. Index simple sur une colonne souvent filtree
-- ---------------------------------------------------------------------
CREATE INDEX idx_clients_ville ON clients(ville);

-- Bon candidat pour un index :
--   - colonne utilisee dans WHERE, JOIN ou ORDER BY
--   - avec une bonne selectivite (beaucoup de valeurs distinctes)
--
-- Mauvais candidat :
--   - colonne booleenne (genre actif = 0/1)
--   - colonne souvent modifiee


-- 3. Index compose sur plusieurs colonnes
-- ---------------------------------------------------------------------
-- Quand une requete filtre toujours sur les memes colonnes ensemble,
-- un index compose est plus efficace que deux index separes.

CREATE INDEX idx_clients_ville_date
    ON clients(ville, date_inscription);

-- Important : l'ordre des colonnes compte !
-- Cet index sera utilise pour :
--   WHERE ville = ?                              (oui)
--   WHERE ville = ? AND date_inscription = ?     (oui)
--   WHERE date_inscription = ?                   (NON, ville en premier)


-- 4. Index sur cles etrangeres (jointures)
-- ---------------------------------------------------------------------
-- Si une table fait souvent des JOIN sur une colonne, il faut un index
-- sur cette colonne dans la table referencee ET dans la table reference.

CREATE INDEX idx_commandes_client ON commandes(client_id);

-- Sans cet index, la jointure
--   FROM commandes c JOIN clients cl ON c.client_id = cl.id
-- ferait un full scan de commandes pour chaque ligne de clients.


-- 5. Lister les index existants sur une table
-- ---------------------------------------------------------------------
SHOW INDEX FROM commandes;

-- Ou via information_schema pour avoir plus d'infos :
SELECT
    index_name,
    column_name,
    cardinality,
    non_unique
FROM information_schema.statistics
WHERE table_schema = 'nom_de_la_base'
  AND table_name = 'commandes'
ORDER BY index_name, seq_in_index;


-- 6. Identifier les index inutilises (a supprimer)
-- ---------------------------------------------------------------------
-- Un index qui n'est jamais utilise ralentit les ecritures pour rien.
-- MySQL 5.7+ permet de detecter les index non utilises :

SELECT
    object_schema,
    object_name,
    index_name
FROM performance_schema.table_io_waits_summary_by_index_usage
WHERE index_name IS NOT NULL
  AND count_star = 0
  AND object_schema = 'nom_de_la_base';


-- 7. Supprimer un index devenu inutile
-- ---------------------------------------------------------------------
DROP INDEX idx_clients_ville ON clients;


-- =====================================================================
-- Bonnes pratiques
-- =====================================================================
-- 1. Toujours indexer les colonnes utilisees dans les jointures (FK).
-- 2. Indexer les colonnes des clauses WHERE les plus frequentes.
-- 3. Pour les requetes ORDER BY, un index sur la colonne triee aide.
-- 4. Eviter d'indexer les tables tres petites (< 1000 lignes).
-- 5. Mesurer avant et apres avec EXPLAIN pour valider l'effet.
