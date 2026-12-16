-- ============================================================================
-- MIGRATION: RPC-Funktion stat_erfasste_traktecken_pro_monat_nach_gnss_datum
-- ============================================================================
-- Angelegt am 2026-12-04 durch Thomas Riedel.
-- Statistik liefert die Anzahl erfasster Traktecken pro Inventurtrupp und 
-- Monat anhand des GNSS-Datums. Falls kein GNSS-Datum vorhanden ist, wurde 
-- das Abgabedatum eingesetzt.
--
--Änderungsprotokoll:
--20261209: Abfrage durch KI (Gemini) optimieren lassen, dadurch hat sich die 
--          Laufzeit von 7,5 Sek auf 3,5 Sek reduziert
--
-- Genutzt in TFM-Documentation:
--   components/statistics/TroopStatistics/...vue
-- ============================================================================

SET search_path TO public, extensions;

--drop FUNCTION if exists public.stat_erfasste_traktecken_pro_monat_nach_gnss_datum(text);

CREATE OR REPLACE FUNCTION public.stat_erfasste_traktecken_pro_monat_nach_gnss_datum(
    user_id text
)
RETURNS TABLE (
    landesinventurleitung text,
    troop_name text,
    kontrolltrupp boolean,
    Monat text,
    Anzahl_erfasster_Ecken integer,
    davon_wald_ecken integer,
    davon_begehbare_wald_ecken integer,
    davon_holzboden_ecken integer,
    davon_begehbare_holzboden_ecken integer,
    Anzahl_Tage_mit_GNSS_Messung integer,
    Anzahl_erfasster_Waldecken_pro_Feld_Tag numeric
)
LANGUAGE sql
STABLE
SECURITY INVOKER
AS $BODY$
/*Änderungsprotokoll:*/
--20261209: Abfrage durch KI (Gemini) optimieren lassen, dadurch hat sich die 
--          Laufzeit von 7,5 Sek auf 3,5 Sek reduziert

/*Relevante Tabellen*/
--select * from public.organizations 
--select * from public.troop 

/*Inputparameter*/
--user_id wird der Funktion übergeben und gibt entweder den Trupp oder die Organisation an.
--Bezieht sich auf public.records / record_changes: responsible_administration, responsible_state, responsible_provider oder responsible_troop.

/*Beispiele*/
--select * from public.stat_erfasste_traktecken_pro_monat_nach_gnss_datum('3889fc5b-503f-495b-8f06-60c3e06cd8ae'); = LIL ST
--select public.stat_erfasste_traktecken_pro_monat_nach_gnss_datum('460faca2-d7ae-499c-a972-09701d42de76'); = KT-Thünen Bayern
--select * from public.stat_erfasste_traktecken_pro_monat_nach_gnss_datum('cee0b61d-4e42-4ef0-b910-bc2388632a49'); = Thünen Los 4 Bayern Ost
--select * from public.stat_erfasste_traktecken_pro_monat_nach_gnss_datum('80980439-31fe-47b2-bbf3-312c2c06b90c'); = Thünen

--

/*Spalten der Ergebnistabelle*/
--Landesinventurleitung (lil)
--Trupp (troop_name)
--Kontrolltrupp? (kt)
--Monat (monat)
--Anzahl_erfasster_Ecken (erfasste_ecken)
--davon_wald_ecken
--davon_begehbare_wald_ecken
--davon_holzboden_ecken
--davon_begehbare_holzboden_ecken
--Anzahl_Tage_mit_GNSS_Messung (feld_tage)
--Anzahl_erfasster_Waldecken_pro_Feld_Tag (waldecken_pro_feld_tag)

/*Angelegt am 2026-12-04 durch Thomas Riedel*/
/*Change-Log*/
--

/*Inhalt*/
--1. Truppstatistik
--1.1 Statistik abgegebener Trakte
--1.1.3 Statistik erfasster Traktecken im Feld pro Inventurtrupp und Monat nach GNSS-Datum (letztes Datum) 
WITH base_records AS (
    SELECT 
        r.responsible_state,
        r.last_survey_troop,
        -- Direktes Berechnen der Basis-Datumswerte als DATE (schneller als zweifaches to_char)
        COALESCE(r.gnss_measured_at, r.completed_at_survey_troop)::date AS work_date,
        (r.properties ->> 'forest_status')::integer AS foreststatus27,
        (r.properties ->> 'accessibility')::integer AS begehbar27
    FROM public.view_records_details AS r
    WHERE r.cluster_name < 1000000000 
      AND r.cluster_name NOT BETWEEN 9999900 AND 10000000
      AND r.last_survey_troop IS NOT NULL 
      AND r.completed_at_survey_troop IS NOT NULL
      AND user_id IN (
          r.responsible_administration::text,
          r.responsible_state::text,
          r.responsible_provider::text,
          r.last_survey_troop::text,
          r.last_control_troop::text
      )
),
monthly_workdays AS (
    SELECT 
        responsible_state,
        last_survey_troop,
        date_trunc('month', work_date) AS monat_date,
        COUNT(DISTINCT work_date) AS workdays
    FROM base_records
    GROUP BY responsible_state, last_survey_troop, date_trunc('month', work_date)
)
SELECT 
    o.name AS lil, 
    t.name AS troop_name, 
    t.is_control_troop AS kt, 
    to_char(mw.monat_date, 'YYYY-MM') AS monat,
    COUNT(*) AS erfasste_ecken,
    COUNT(*) FILTER (WHERE b.foreststatus27 IN (3,4,5)) AS davon_wald_ecken,
    COUNT(*) FILTER (WHERE b.foreststatus27 IN (3,4,5) AND b.begehbar27 = 1) AS davon_begehbare_wald_ecken,
    COUNT(*) FILTER (WHERE b.foreststatus27 IN (3,5)) AS davon_holzboden_ecken,
    COUNT(*) FILTER (WHERE b.foreststatus27 IN (3,5) AND b.begehbar27 = 1) AS davon_begehbare_holzboden_ecken,
    mw.workdays AS feld_tage,
    COUNT(*) FILTER (WHERE b.foreststatus27 IN (3,4,5))::numeric / NULLIF(mw.workdays, 0) AS waldecken_pro_feld_tag
FROM base_records AS b
JOIN monthly_workdays AS mw ON b.responsible_state = mw.responsible_state and b.last_survey_troop = mw.last_survey_troop and date_trunc('month', b.work_date) = mw.monat_date
JOIN public.troop AS t ON b.last_survey_troop = t.id
JOIN public.organizations AS o ON b.responsible_state = o.id
GROUP BY o.name, t.name, t.is_control_troop, mw.monat_date, mw.workdays
ORDER BY o.name, t.name, t.is_control_troop, mw.monat_date;
$BODY$;

COMMENT ON FUNCTION public.stat_erfasste_traktecken_pro_monat_nach_gnss_datum(text) IS
    'Statistik erfasster Traktecken pro Inventurtrupp und Monat nach GNSS-Datum (Thomas Riedel, 2026-12-03). TFM-Documentation: components/statistics/TroopStatistics/...vue';

GRANT EXECUTE ON FUNCTION public.stat_erfasste_traktecken_pro_monat_nach_gnss_datum(text) TO anon, authenticated, service_role;

NOTIFY pgrst, 'reload schema';

