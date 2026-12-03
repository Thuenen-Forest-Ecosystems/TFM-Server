-- ============================================================================
-- MIGRATION: RPC-Funktion stat_list_invalid_foreststatus
-- ============================================================================
-- Angelegt am 2026-12-03 durch Thomas Riedel.
-- Prozedur liefert Plotliste mit nicht zulässigen Waldentscheiden
-- (wa = 1,2,6,7,73,74,75) 
-- Genutzt in TFM-Documentation:
--   components/statistics/PlotStatistics/
-- ============================================================================

SET search_path TO public, extensions;

--drop FUNCTION public.stat_list_invalid_foreststatus(text);

CREATE OR REPLACE FUNCTION public.stat_list_invalid_foreststatus(
    user_id text
)
RETURNS TABLE (
    landesinventurleitung text,
    cluster_name integer,
    plot_name smallint,
    troop_name text,
    kt boolean,
    abgabedatum_at timestamp with time zone,
    waldstatus2027 integer, 
    begehbarkeit2027 integer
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
--select * from public.stat_list_invalid_foreststatus('3889fc5b-503f-495b-8f06-60c3e06cd8ae'); = LIL ST
--select public.stat_list_invalid_foreststatus('460faca2-d7ae-499c-a972-09701d42de76'); = KT-Thünen Bayern
--select * from public.stat_list_invalid_foreststatus('d4f08574-24f4-4c29-801a-f1d9bf9d38e0'); = LIL NW
--select * from public.stat_list_invalid_foreststatus('460faca2-d7ae-499c-a972-09701d42de76'); = KT-Thünen Bayern
--select * from public.stat_list_invalid_foreststatus('b676a934-243d-4589-8cd1-be89a4fae758'); = Thünen Los 3 Bayern Nord
--select * from public.stat_list_invalid_foreststatus('80980439-31fe-47b2-bbf3-312c2c06b90c'); = Thünen

--

/*Spalten der Ergebnistabelle*/
--Landesinventurleitung (lil)
--Traktnummer (cluster_name)
--Eckennummer (plot_name)
--Trupp (troop_name)
--Kontrolltrupp? (kt)
--Abgabedatum (completed_at_troop)
--Waldentscheid2027 (wald2027)
--Begehbarkeit2027 (begehbar2027)

/*Angelegt am 2026-11-17 durch Thomas Riedel*/
/*Change-Log*/
-- 

/*Inhalt*/
--2. Plotstatistiken
--2.10 Plot-Liste zu unzulässigen Waldentscheiden
select lil, cluster_name, plot_name, troop_name, kt, completed_at_survey_troop as abgabedatum,
       waldstatus2027, begehbarkeit2027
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
           and (r.properties ->> 'forest_status')::integer not in (0,3,4,5,8,9)
             and (   r.responsible_administration::text = user_id 
                  or r.responsible_state::text = user_id 
                  or r.responsible_provider::text = user_id 
                  or r.last_survey_troop::text = user_id
                  or r.last_control_troop::text = user_id
                 )
      ) as a
 order by lil, cluster_name, plot_name;
$BODY$;

COMMENT ON FUNCTION public.stat_list_invalid_foreststatus(text) IS
    'Statistik zu nicht zulässigen Waldentscheiden (wa = 1,2,6,7,73,74,75) nach Plot (Thomas Riedel, 2026-12-03). TFM-Documentation: components/statistics/...';

GRANT EXECUTE ON FUNCTION public.stat_list_invalid_foreststatus(text) TO anon, authenticated, service_role;

NOTIFY pgrst, 'reload schema';

