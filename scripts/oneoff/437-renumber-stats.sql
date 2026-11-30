-- ============================================================================
-- #437: Statistik und Kontrolle der Umnummerierung (437-renumber-trees.sql)
-- ============================================================================
-- Vergleicht die Sicherung backup_restore.records_437_renumber_20261109 (Stand
-- vor dem Skript) mit public.records (Stand jetzt), Baum für Baum über die
-- Position in properties->'tree'. Liest nur, schreibt nichts.
--
-- Erwartung nach dem Lauf vom 2026-11-27 (Prod):
--   Gesamt: 55 Bäume, 24 Ecken, 21 Trakte, 55 nur Nummer geändert
--   Integrität: 24 / 24 / 24, doppelte Nummern 0
-- Weniger als 55 Bäume heißt: ein Gerät hat einen alten Stand hochgeladen und
-- die neue Nummer überschrieben (oder der Trupp hat die Ecke umgebaut) —
-- "je Ecke" zeigt, welche Ecke fehlt.
--
-- Aufruf:
--   psql "$DB_URL" -X -v ON_ERROR_STOP=1 -f scripts/oneoff/437-renumber-stats.sql
-- Auf dem Prod-Host:
--   docker exec -i supabase-db psql -U postgres -d postgres -X -v ON_ERROR_STOP=1 -f - \
--     < scripts/oneoff/437-renumber-stats.sql
-- ============================================================================

\set ON_ERROR_STOP 1
\pset footer off

BEGIN;  -- nur temporäre Views, ROLLBACK am Ende (READ ONLY verbietet CREATE TEMP VIEW)

-- ein Eintrag je Baum, dessen tree_number sich gegenüber der Sicherung unterscheidet
CREATE TEMP VIEW t AS
SELECT b.id, b.cluster_name, b.plot_name, o.ord,
       (o.t->>'tree_number')::int  AS alt,
       (n.t->>'tree_number')::int  AS neu,
       (n.t->>'tree_status')::int  AS status,
       (o.t - 'tree_number') = (n.t - 'tree_number') AS rest_gleich
FROM backup_restore.records_437_renumber_20261109 b
JOIN public.records r ON r.id = b.id
CROSS JOIN LATERAL jsonb_array_elements(b.properties->'tree') WITH ORDINALITY o(t, ord)
JOIN LATERAL jsonb_array_elements(r.properties->'tree') WITH ORDINALITY n(t, ord2) ON n.ord2 = o.ord
WHERE (o.t->>'tree_number') IS DISTINCT FROM (n.t->>'tree_number');

CREATE TEMP VIEW stand AS
SELECT r.id,
       CASE WHEN r.completed_at_administration IS NOT NULL THEN '3 abgenommen (BIL)'
            WHEN r.completed_at_state          IS NOT NULL THEN '2 Land abgeschlossen'
            WHEN r.completed_at_troop          IS NOT NULL THEN '1 Trupp abgeschlossen'
            ELSE '0 in Bearbeitung' END AS stand,
       r.properties->>'federal_state' AS land
FROM public.records r
WHERE r.id IN (SELECT id FROM backup_restore.records_437_renumber_20261109);

\echo '== Gesamt'
SELECT count(*) AS baeume, count(DISTINCT id) AS ecken, count(DISTINCT cluster_name) AS trakte,
       count(*) FILTER (WHERE rest_gleich) AS nur_nummer_geaendert
FROM t;

\echo '== Integrität: Baumanzahl und übrige properties unverändert, updated_at gesetzt'
SELECT count(*) AS ecken,
       count(*) FILTER (WHERE jsonb_array_length(b.properties->'tree')
                            = jsonb_array_length(r.properties->'tree')) AS gleiche_baumzahl,
       count(*) FILTER (WHERE (b.properties - 'tree') = (r.properties - 'tree')) AS rest_properties_gleich,
       count(*) FILTER (WHERE r.updated_at > b.updated_at) AS updated_at_neuer
FROM backup_restore.records_437_renumber_20261109 b
JOIN public.records r USING (id);

\echo '== doppelte Baumnummern in den Ecken jetzt (soll 0)'
SELECT count(*) AS doppelte FROM (
  SELECT r.id, e->>'tree_number'
  FROM public.records r, jsonb_array_elements(r.properties->'tree') e
  WHERE r.id IN (SELECT id FROM backup_restore.records_437_renumber_20261109)
  GROUP BY 1, 2 HAVING count(*) > 1) x;

\echo '== nach Bundesland (federal_state)'
SELECT coalesce(s.land, '?') AS land, count(DISTINCT t.id) AS ecken, count(*) AS baeume
FROM t JOIN stand s USING (id) GROUP BY 1 ORDER BY 3 DESC, 1;

\echo '== nach Bearbeitungsstand'
SELECT s.stand, count(DISTINCT t.id) AS ecken, count(*) AS baeume
FROM t JOIN stand s USING (id) GROUP BY 1 ORDER BY 1;

\echo '== Bäume je Ecke (Verteilung)'
SELECT n AS baeume_je_ecke, count(*) AS ecken
FROM (SELECT id, count(*) AS n FROM t GROUP BY 1) x GROUP BY 1 ORDER BY 1;

\echo '== nach Baumstatus (tree_status)'
SELECT status, count(*) AS baeume FROM t GROUP BY 1 ORDER BY 2 DESC;

\echo '== Nummernsprung (neu - alt)'
SELECT min(neu - alt) AS min, round(avg(neu - alt), 1) AS mittel, max(neu - alt) AS max FROM t;

\echo '== je Ecke'
SELECT t.cluster_name || '/' || t.plot_name AS ecke, s.land, count(*) AS baeume,
       string_agg(alt || '→' || neu, ', ' ORDER BY ord) AS umnummerierung,
       substr(s.stand, 3) AS stand
FROM t JOIN stand s USING (id)
GROUP BY t.cluster_name, t.plot_name, s.land, s.stand
ORDER BY t.cluster_name, t.plot_name;

ROLLBACK;
