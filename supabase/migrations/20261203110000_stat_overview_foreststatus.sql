-- ============================================================================
-- MIGRATION: RPC-Funktion stat_overview_foreststatus
-- ============================================================================
-- Angelegt am 2026-12-03 durch Thomas Riedel.
-- Prozedur liefert Statistik zu Waldentscheiden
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
select lil, troop_name, kt, 
       sum(case when waldstatus2027 =  0 and begehbarkeit2027 =  1 then 1 else 0 end) as wa0_begehbar,
       sum(case when waldstatus2027 =  0 and begehbarkeit2027 <> 1 then 1 else 0 end) as wa0_unbegehbar,
       sum(case when waldstatus2027 =  1 and begehbarkeit2027 =  1 then 1 else 0 end) as wa1_begehbar,
       sum(case when waldstatus2027 =  1 and begehbarkeit2027 <> 1 then 1 else 0 end) as wa1_unbegehbar,
       sum(case when waldstatus2027 =  2 and begehbarkeit2027 =  1 then 1 else 0 end) as wa2_begehbar,
       sum(case when waldstatus2027 =  2 and begehbarkeit2027 <> 1 then 1 else 0 end) as wa2_unbegehbar,
       sum(case when waldstatus2027 =  3 and begehbarkeit2027 =  1 then 1 else 0 end) as wa3_begehbar,
       sum(case when waldstatus2027 =  3 and begehbarkeit2027 <> 1 then 1 else 0 end) as wa3_unbegehbar,
       sum(case when waldstatus2027 =  4 and begehbarkeit2027 =  1 then 1 else 0 end) as wa4_begehbar,
       sum(case when waldstatus2027 =  4 and begehbarkeit2027 <> 1 then 1 else 0 end) as wa4_unbegehbar,
       sum(case when waldstatus2027 =  5 and begehbarkeit2027 =  1 then 1 else 0 end) as wa5_begehbar,
       sum(case when waldstatus2027 =  5 and begehbarkeit2027 <> 1 then 1 else 0 end) as wa5_unbegehbar,
       sum(case when waldstatus2027 =  6 and begehbarkeit2027 =  1 then 1 else 0 end) as wa6_begehbar,
       sum(case when waldstatus2027 =  6 and begehbarkeit2027 <> 1 then 1 else 0 end) as wa6_unbegehbar,
       sum(case when waldstatus2027 =  7 and begehbarkeit2027 =  1 then 1 else 0 end) as wa7_begehbar,
       sum(case when waldstatus2027 =  7 and begehbarkeit2027 <> 1 then 1 else 0 end) as wa7_unbegehbar,
       sum(case when waldstatus2027 = 73 and begehbarkeit2027 =  1 then 1 else 0 end) as wa73_begehbar,
       sum(case when waldstatus2027 = 73 and begehbarkeit2027 <> 1 then 1 else 0 end) as wa73_unbegehbar,
       sum(case when waldstatus2027 = 74 and begehbarkeit2027 =  1 then 1 else 0 end) as wa74_begehbar,
       sum(case when waldstatus2027 = 74 and begehbarkeit2027 <> 1 then 1 else 0 end) as wa74_unbegehbar,
       sum(case when waldstatus2027 = 75 and begehbarkeit2027 =  1 then 1 else 0 end) as wa75_begehbar,
       sum(case when waldstatus2027 = 75 and begehbarkeit2027 <> 1 then 1 else 0 end) as wa75_unbegehbar,
       sum(case when waldstatus2027 =  8 and begehbarkeit2027 =  1 then 1 else 0 end) as wa8_begehbar,
       sum(case when waldstatus2027 =  8 and begehbarkeit2027 <> 1 then 1 else 0 end) as wa8_unbegehbar,
       sum(case when waldstatus2027 =  9 and begehbarkeit2027 =  1 then 1 else 0 end) as wa9_begehbar,
       sum(case when waldstatus2027 =  9 and begehbarkeit2027 <> 1 then 1 else 0 end) as wa9_unbegehbar
  from (select o.name::text as lil,
               r.cluster_name,
               r.plot_name,
               cast(t.name as text) as troop_name,
               t.is_control_troop as kt, 
               r.completed_at_survey_troop,
               (r.properties ->> 'forest_status')::integer as waldstatus2027,
               (r.properties ->> 'accessibility')::integer as begehbarkeit2027
          from public.view_records_details r
          join public.organizations o
            on r.responsible_state = o.id
          join public.troop t
            on r.last_survey_troop = t.id
         where r.cluster_name < 1000000000 and (r.cluster_name not between 9999900 and 10000000) 
           and r.last_survey_troop is not null and r.completed_at_survey_troop is not null
             and (   r.responsible_administration::text = user_id 
                  or r.responsible_state::text = user_id 
                  or r.responsible_provider::text = user_id 
                  or r.last_survey_troop::text = user_id
                  or r.last_control_troop::text = user_id
                 )
      ) as a
 group by lil, troop_name, kt
 order by lil, troop_name, kt;
$BODY$;

COMMENT ON FUNCTION public.stat_overview_foreststatus(text) IS
    'Statistik zu Waldentscheiden (Thomas Riedel, 2026-111-18). TFM-Documentation: components/statistics/...';

GRANT EXECUTE ON FUNCTION public.stat_overview_foreststatus(text) TO anon, authenticated, service_role;

NOTIFY pgrst, 'reload schema';

