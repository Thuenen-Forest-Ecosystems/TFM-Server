-- ============================================================================
-- MIGRATION: RPC-Funktion stat_overview_foreststatus
-- ============================================================================
-- Angelegt am 2026-12-03 durch Thomas Riedel.
-- Prozedur liefert Statistik zu Waldentscheiden
--
--Änderungsprotokoll:
--20261209: Abfrage durch KI (Gemini) optimieren lassen, dadurch hat sich die 
--          Laufzeit von 7,5 Sek auf 2,5 Sek reduziert
--
-- Genutzt in TFM-Documentation:
--   components/statistics/PlotStatistics/
-- ============================================================================

SET search_path TO public, extensions;

--drop FUNCTION public.stat_overview_foreststatus(text);

CREATE OR REPLACE FUNCTION public.stat_overview_foreststatus(
    user_id text
)
RETURNS TABLE (
    landesinventurleitung text,
    troop_name text,
    kt boolean,
    wa0_begehbar integer,
    wa0_unbegehbar integer,
    wa1_begehbar integer,
    wa1_unbegehbar integer,
    wa2_begehbar integer,
    wa2_unbegehbar integer,
    wa3_begehbar integer,
    wa3_unbegehbar integer,
    wa4_begehbar integer,
    wa4_unbegehbar integer,
    wa5_begehbar integer,
    wa5_unbegehbar integer,
    wa6_begehbar integer,
    wa6_unbegehbar integer,
    wa7_begehbar integer,
    wa7_unbegehbar integer,
    wa73_begehbar integer,
    wa73_unbegehbar integer,
    wa74_begehbar integer,
    wa74_unbegehbar integer,
    wa75_begehbar integer,
    wa75_unbegehbar integer,
    wa8_begehbar integer,
    wa8_unbegehbar integer,
    wa9_begehbar integer,
    wa9_unbegehbar integer
)
LANGUAGE sql
STABLE
SECURITY INVOKER
AS $BODY$

/*Änderungsprotokoll:*/
--20261209: Abfrage durch KI (Gemini) optimieren lassen, dadurch hat sich die 
--          Laufzeit von 7,5 Sek auf 2,5 Sek reduziert

/*Relevante Tabellen*/
--select * from public.organizations 
--select * from public.troop 
--select * from public.view_records_details

/*Inputparameter*/
--user_id wird der Funktion übergeben und gibt entweder den Trupp oder die Organisation an.
--Bezieht sich auf public.view_records_details: responsible_administration, responsible_state, responsible_provider oder last_survey_troop und completed_at_survey_troop.

/*Beispiele*/
--select * from public.stat_overview_foreststatus('3889fc5b-503f-495b-8f06-60c3e06cd8ae'); = LIL ST
--select public.stat_overview_foreststatus('460faca2-d7ae-499c-a972-09701d42de76'); = KT-Thünen Bayern
--select * from public.stat_overview_foreststatus('d4f08574-24f4-4c29-801a-f1d9bf9d38e0'); = LIL NW
--select * from public.stat_overview_foreststatus('460faca2-d7ae-499c-a972-09701d42de76'); = KT-Thünen Bayern
--select * from public.stat_overview_foreststatus('b676a934-243d-4589-8cd1-be89a4fae758'); = Thünen Los 3 Bayern Nord
--select * from public.stat_overview_foreststatus('80980439-31fe-47b2-bbf3-312c2c06b90c'); = Thünen

--

/*Spalten der Ergebnistabelle*/
--Landesinventurleitung (lil)
--Trupp (troop_name)
--Kontrolltrupp? (kt)
--wa0_begehbar,
--wa0_unbegehbar,
--wa1_begehbar,
--wa1_unbegehbar,
--wa2_begehbar,
--wa2_unbegehbar,
--wa3_begehbar,
--wa3_unbegehbar,
--wa4_begehbar,
--wa4_unbegehbar,
--wa5_begehbar,
--wa5_unbegehbar,
--wa6_begehbar,
--wa6_unbegehbar,
--wa7_begehbar,
--wa7_unbegehbar,
--wa73_begehbar,
--wa73_unbegehbar,
--wa74_begehbar,
--wa74_unbegehbar,
--wa75_begehbar,
--wa75_unbegehbar,
--wa8_begehbar,
--wa8_unbegehbar,
--wa9_begehbar,
--wa9_unbegehbar,

/*Angelegt am 2026-11-17 durch Thomas Riedel*/
/*Change-Log*/
-- 

/*Inhalt*/
--2. Plotstatistiken
--2.9 Überblick zu Waldentscheiden pro Los/LIL/Thünen
--KI-optimiert von ursprünglich 7,5Sek auf 2,5Sek
WITH filtered_records AS (
    SELECT 
        r.responsible_state,
        r.last_survey_troop,
        (r.properties ->> 'forest_status')::integer AS waldstatus,
        (r.properties ->> 'accessibility')::integer = 1 AS ist_begehbar
    FROM public.view_records_details r
    WHERE r.cluster_name < 1000000000
      AND r.cluster_name NOT BETWEEN 9999900 AND 10000000
      AND r.last_survey_troop IS NOT NULL
      AND r.completed_at_survey_troop IS NOT NULL
      -- WICHTIG: Typumwandlung auf die Variable anwenden, nicht auf die Spalten!
      AND user_id::uuid IN (
          r.responsible_administration,
          r.responsible_state,
          r.responsible_provider,
          r.last_survey_troop,
          r.last_control_troop
      )
),
pre_aggregated AS (
    SELECT 
        responsible_state,
        last_survey_troop,
        waldstatus,
        ist_begehbar,
        COUNT(*) AS cnt
    FROM filtered_records
    GROUP BY responsible_state, last_survey_troop, waldstatus, ist_begehbar
)
SELECT 
    o.name::text AS lil,
    t.name::text AS troop_name,
    t.is_control_troop AS kt,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 0 AND p.ist_begehbar), 0) AS wa0_begehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 0 AND NOT p.ist_begehbar), 0) AS wa0_unbegehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 1 AND p.ist_begehbar), 0) AS wa1_begehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 1 AND NOT p.ist_begehbar), 0) AS wa1_unbegehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 2 AND p.ist_begehbar), 0) AS wa2_begehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 2 AND NOT p.ist_begehbar), 0) AS wa2_unbegehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 3 AND p.ist_begehbar), 0) AS wa3_begehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 3 AND NOT p.ist_begehbar), 0) AS wa3_unbegehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 4 AND p.ist_begehbar), 0) AS wa4_begehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 4 AND NOT p.ist_begehbar), 0) AS wa4_unbegehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 5 AND p.ist_begehbar), 0) AS wa5_begehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 5 AND NOT p.ist_begehbar), 0) AS wa5_unbegehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 6 AND p.ist_begehbar), 0) AS wa6_begehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 6 AND NOT p.ist_begehbar), 0) AS wa6_unbegehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 7 AND p.ist_begehbar), 0) AS wa7_begehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 7 AND NOT p.ist_begehbar), 0) AS wa7_unbegehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 73 AND p.ist_begehbar), 0) AS wa73_begehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 73 AND NOT p.ist_begehbar), 0) AS wa73_unbegehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 74 AND p.ist_begehbar), 0) AS wa74_begehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 74 AND NOT p.ist_begehbar), 0) AS wa74_unbegehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 75 AND p.ist_begehbar), 0) AS wa75_begehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 75 AND NOT p.ist_begehbar), 0) AS wa75_unbegehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 8 AND p.ist_begehbar), 0) AS wa8_begehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 8 AND NOT p.ist_begehbar), 0) AS wa8_unbegehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 9 AND p.ist_begehbar), 0) AS wa9_begehbar,
    COALESCE(SUM(p.cnt) FILTER (WHERE p.waldstatus = 9 AND NOT p.ist_begehbar), 0) AS wa9_unbegehbar
FROM pre_aggregated p
JOIN public.organizations o ON p.responsible_state = o.id
JOIN public.troop t ON p.last_survey_troop = t.id
GROUP BY o.name, t.name, t.is_control_troop
ORDER BY lil, troop_name, kt;
$BODY$;

COMMENT ON FUNCTION public.stat_overview_foreststatus(text) IS
    'Statistik zu Waldentscheiden (Thomas Riedel, 2026-111-18). TFM-Documentation: components/statistics/...';

GRANT EXECUTE ON FUNCTION public.stat_overview_foreststatus(text) TO anon, authenticated, service_role;

NOTIFY pgrst, 'reload schema';

