-- ============================================================================
-- MIGRATION: RPC-Funktion stat_erfasste_traktecken_pro_monat_nach_gnss_datum
-- ============================================================================
-- Angelegt am 2026-12-04 durch Thomas Riedel.
-- Statistik liefert die Anzahl erfasster Traktecken pro Inventurtrupp und 
-- Monat anhand des GNSS-Datums. Falls kein GNSS-Datum vorhanden ist, wurde 
-- das Abgabedatum eingesetzt.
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
--select * from public.stat_erfasste_traktecken_pro_monat_nach_gnss_datum('ee2ea837-8eaa-44cb-a1ba-95ef4c915355');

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
SELECT t.lil, t.troop_name, t.kt, t.monat 
       ,count(*) as erfasste_ecken
       ,sum(case when foreststatus27 in (3,4,5) then 1 else 0 end) as davon_wald_ecken
       ,sum(case when foreststatus27 in (3,4,5) and begehbar27 = 1 then 1 else 0 end) as davon_begehbare_wald_ecken
       ,sum(case when foreststatus27 in (3,5) then 1 else 0 end) as davon_holzboden_ecken
       ,sum(case when foreststatus27 in (3,5) and begehbar27 = 1 then 1 else 0 end) as davon_begehbare_holzboden_ecken
       ,d.workdays as feld_tage
       ,sum(case when foreststatus27 in (3,4,5) then 1 else 0 end)::numeric / d.workdays::numeric as waldecken_pro_feld_tag
  from ( select  o.name as lil, r.cluster_name, r.plot_name, t.name as troop_name, t.is_control_troop as kt
                ,coalesce(to_char(gnss_measured_at, 'YYYY-MM'), to_char(completed_at_survey_troop, 'YYYY-MM')) as monat
                ,CAST(r.properties ->> 'forest_status' AS integer) as foreststatus27
                ,CAST(r.properties ->> 'accessibility' AS integer) as begehbar27
                ,to_char(r.gnss_measured_at, 'YYYY-MM-DD') as gnss_zp --Zeitpunkt
	       from public.view_records_details as r
           join public.troop as t
	         on r.last_survey_troop = t.id
           join public.organizations as o
             on r.responsible_state = o.id
	       where cluster_name < 1000000000 and (cluster_name not between 9999900 and 10000000) 
             and last_survey_troop is not null and completed_at_survey_troop is not null  
             and (   r.responsible_administration::text = user_id 
                  or r.responsible_state::text = user_id 
                  or r.responsible_provider::text = user_id 
                  or r.last_survey_troop::text = user_id
                  or r.last_control_troop::text = user_id
                 )
        ) as t
  join ( select monat, count(*) as workdays
           from (select distinct  coalesce(to_char(gnss_measured_at, 'YYYY-MM'), to_char(completed_at_survey_troop, 'YYYY-MM')) as monat
                                 ,coalesce(to_char(gnss_measured_at, 'YYYY-MM-DD'), to_char(completed_at_survey_troop, 'YYYY-MM-DD')) as gnss_zp --Zeitpunkt
	               from public.view_records_details as r
                   where cluster_name < 1000000000 and (cluster_name not between 9999900 and 10000000) 
                     and last_survey_troop is not null and completed_at_survey_troop is not null  
                     and (   r.responsible_administration::text = user_id 
                          or r.responsible_state::text = user_id 
                          or r.responsible_provider::text = user_id 
                          or r.last_survey_troop::text = user_id
                          or r.last_control_troop::text = user_id
                         )
                ) as a
           group by monat
       ) as d
    on t.monat = d.monat
  group by t.lil, t.troop_name, t.kt, t.monat, d.workdays
  order by t.lil, t.troop_name, t.kt, t.monat
$BODY$;

COMMENT ON FUNCTION public.stat_erfasste_traktecken_pro_monat_nach_gnss_datum(text) IS
    'Statistik erfasster Traktecken pro Inventurtrupp und Monat nach GNSS-Datum (Thomas Riedel, 2026-12-03). TFM-Documentation: components/statistics/TroopStatistics/...vue';

GRANT EXECUTE ON FUNCTION public.stat_erfasste_traktecken_pro_monat_nach_gnss_datum(text) TO anon, authenticated, service_role;

NOTIFY pgrst, 'reload schema';

