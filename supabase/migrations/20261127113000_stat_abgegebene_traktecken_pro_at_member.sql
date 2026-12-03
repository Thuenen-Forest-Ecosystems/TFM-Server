-- ============================================================================
-- MIGRATION: RPC-Funktion stat_abgegebene_traktecken_pro_at_member
-- ============================================================================
-- Angelegt am 2026-10-15 durch Thomas Riedel.
-- Korrigiert am 2026-11-06: responsible_administration & responsible_provider
-- einbeziehen, damit die Abfrage auch fuer die Organisation Thuenen (BIL)
-- und Dienstleister Daten liefert.
--
-- Genutzt in TFM-Documentation:
--   components/statistics/TroopStatistics/PlotsDeliveredByTroopAndDate.vue
-- ============================================================================

SET search_path TO public, extensions;
--drop function public.stat_abgegebene_traktecken_pro_at_member(text);
CREATE OR REPLACE FUNCTION public.stat_abgegebene_traktecken_pro_at_member(
    user_id_uebergabe text
)
RETURNS TABLE (
    landesinventurleitung text,
    cluster_name integer,
    plot_name smallint,
    troop_name text,
    kontrolltrupp boolean,
    abgabedatum timestamp with time zone,
    user_name text,
    waldentscheid2027 integer,
    begehbarkeit2027 integer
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
--select * from public.stat_abgegebene_traktecken_pro_at_member('3889fc5b-503f-495b-8f06-60c3e06cd8ae'); = LIL ST
--select * from public.stat_abgegebene_traktecken_pro_at_member('460faca2-d7ae-499c-a972-09701d42de76'); = KT-Thünen Bayern
--select * from public.stat_abgegebene_traktecken_pro_at_member('cee0b61d-4e42-4ef0-b910-bc2388632a49'); = Thünen Los 4 Bayern Ost
--select * from public.stat_abgegebene_traktecken_pro_at_member('d4f08574-24f4-4c29-801a-f1d9bf9d38e0'); = LIL NW
--select * from public.stat_abgegebene_traktecken_pro_at_member('ee2ea837-8eaa-44cb-a1ba-95ef4c915355');
--ee2ea837-8eaa-44cb-a1ba-95ef4c915355

/*Spalten der Ergebnistabelle*/
--Landesinventurleitung (lil)
--Traktnummer (cluster_name)
--Eckennummer (plot_name)
--Trupp (troop_name)
--Kontrolltrupp? (kt)
--Abgabedatum (completed_at_troop)
--Truppmitglied,
--Waldentscheid2027 (wald2027)
--Begehbarkeit2027 (begehbar2027)

/*Angelegt am 2026-10-15 durch Thomas Riedel*/
/*Change-Log*/
-- 2026-11-06: Filter um responsible_administration und responsible_provider erweitert,
--             damit auch die Organisation Thuenen (BIL) und Dienstleister Daten erhalten.

/*Inhalt*/
--1. Truppstatistik
--1.1 Statistik abgegebener Trakte
--1.1.2 Statistik abgegebener Trakte pro Inventurtrupp und Truppmitarbeiter
select --responsible_state,               --uuid
       y.lil,                             --Landesinventurleitung text
       y.cluster_name,                    --Traktnummer integer
       y.plot_name,                       --Trakteckennummer smallint       
       y.troop_name,                      --Trupp text
       y.kt,                              --Kontrolltrupp? boolean
       coalesce(x.completed_at_troop,y.completed_at_survey_troop) as abgabedatum, --Abgabedatum 
       coalesce(x.user_name, y.user_name) as truppmitglied,    --Name Truppmitglied (welches geliefert hat)
       y.foreststatus27 as wald2027,      --Waldentscheid2027
       y.begehbar27 as begehbar2027      --Begehbarkeit2027
                   from ( select o.name as lil, r.cluster_name, r.plot_name, r.last_survey_troop, t.name as troop_name, t.is_control_troop as kt,
                                 r.completed_at_survey_troop,
                                 CAST(r.properties ->> 'forest_status' as integer) as foreststatus27, 
                                 CAST(r.properties ->> 'accessibility' as integer) as begehbar27,
                                 r.updated_by as last_updated_by, up.user_name
                            from public.view_records_details as r
                            left outer join public.troop_members tm 
                              on r.updated_by  = tm.user_id and r.last_survey_troop = tm.troop_id
                            left outer join public.users_profile up 
                              on tm.user_id = up.id 
                            join public.troop as t
                              on r.last_survey_troop = t.id 
                            join public.organizations as o
                              on r.responsible_state = o.id 
                            where r.cluster_name < 1000000000 and (r.cluster_name not between 9999900 and 10000000) 
                              and r.last_survey_troop is not null and r.completed_at_survey_troop is not null
                              and (   r.responsible_administration::text = user_id_uebergabe 
                                   or r.responsible_state::text = user_id_uebergabe 
                                   or r.responsible_provider::text = user_id_uebergabe 
                                   or r.last_survey_troop::text = user_id_uebergabe
                                   or r.last_control_troop::text = user_id_uebergabe
                                  )
                        ) as y
                   left outer join (select c.cluster_name, c.plot_name, c.responsible_troop, c.completed_at_troop, c.updated_at, c.updated_by, c.max_updated_at, c.row_updated_by, up.user_name
                                      from (select cluster_name, plot_name, responsible_administration, responsible_state, responsible_provider, responsible_troop, completed_at_troop, updated_at, updated_by,
                                                   max(updated_at) OVER(PARTITION BY cluster_name, plot_name, responsible_troop ORDER BY cluster_name, plot_name, responsible_troop) as max_updated_at
                                                   ,row_number() OVER(PARTITION BY cluster_name, plot_name, responsible_troop, completed_at_troop ORDER BY cluster_name, plot_name, responsible_troop, completed_at_troop) as row_updated_by
                                              from public.record_changes
                                              where cluster_name < 1000000000 and (cluster_name not between 9999900 and 10000000)
                                                and responsible_troop is not null and completed_at_troop is not null
                                                and updated_by is not null
                                                and (   responsible_administration::text = user_id_uebergabe 
                                                     or responsible_state::text = user_id_uebergabe 
                                                     or responsible_provider::text = user_id_uebergabe 
                                                     or responsible_troop::text = user_id_uebergabe
                                                    )
                                           ) as c
                                      join public.troop_members tm 
                                        on c.updated_by  = tm.user_id and c.responsible_troop = tm.troop_id
                                      join public.users_profile up 
                                        on tm.user_id = up.id 
                                      where c.updated_at = c.max_updated_at
                                      ) as x
                     on y.cluster_name = x.cluster_name and y.plot_name = x.plot_name 
                     and y.last_survey_troop = x.responsible_troop 
                     and y.completed_at_survey_troop = x.completed_at_troop   
  order by y.lil, y.troop_name, y.cluster_name, y.plot_name;
$BODY$;

COMMENT ON FUNCTION public.stat_abgegebene_traktecken_pro_at_member(text) IS
    'Statistik abgegebener Trakte pro Inventurtruppmitglied (Thomas Riedel, 2026-11-27). TFM-Documentation: components/statistics/TroopStatistics/PlotsDeliveredByTroopAndDate.vue';

GRANT EXECUTE ON FUNCTION public.stat_abgegebene_traktecken_pro_at_member(text) TO anon, authenticated, service_role;

NOTIFY pgrst, 'reload schema';



