-- PostgreSQL view definitions exported from Supabase (2026-12-31).
-- Reference snapshot, not a standalone migration: create tables and dependencies first.
-- Definitions are alphabetically ordered; view dependencies may require reordering.

CREATE OR REPLACE VIEW epl.v_avg AS
WITH seas AS (
         SELECT max(matches.season) AS s
           FROM epl.matches
        ), eligibleplayers AS (
         SELECT ps.player_id,
            p.player_name,
            p.player_dob,
            count(*) AS matches,
            sum(ps.minutes_played) AS minutes,
            avg(ps.rating) AS final_avg_rating,
            sum(ps.goals) AS goals,
            sum(ps.assists) AS assists,
            ((avg(ps.shots_on_target) + avg(ps.shots_off_target)) + avg(ps.shots_blocked)) AS shots,
            avg(ps.shots_on_target) AS on_target,
            avg(ps.dribble_succ) AS dribbles,
            ((((sum(ps.dribble_succ))::numeric * 1.0) / (NULLIF(sum(ps.dribble_att), 0))::numeric) * (100)::numeric) AS pr_drib,
            avg(ps.passes_accurate) AS passes_acc,
            ((((sum(ps.passes_accurate))::numeric * 1.0) / (NULLIF(sum(ps.passes_total), 0))::numeric) * (100)::numeric) AS pr_passes,
            avg(ps.crosses_accurate) AS crosses_acc,
            avg(ps.key_passes) AS key_passes,
            avg(ps.clearances) AS clearances,
            avg(ps.total_tackles) AS tackles,
            avg(ps.interceptions) AS interceptions,
            avg(ps.ground_duels_won) AS ground,
            ((((sum(ps.ground_duels_won))::numeric * 1.0) / (NULLIF(sum(ps.ground_duels), 0))::numeric) * (100)::numeric) AS pr_ground,
            avg(ps.aerial_duels_won) AS aerial,
            ((((sum(ps.aerial_duels_won))::numeric * 1.0) / (NULLIF(sum(ps.aerial_duels), 0))::numeric) * (100)::numeric) AS pr_aerial,
            count(*) OVER () AS cnt
           FROM (((epl.playerstats ps
             JOIN epl.players p ON ((ps.player_id = p.player_id)))
             JOIN epl.teams t ON ((ps.team_id = t.team_id)))
             JOIN epl.matches m ON ((ps.match_id = m.match_id)))
          WHERE (m.season = ( SELECT seas.s
                   FROM seas))
          GROUP BY ps.player_id, p.player_name, p.player_dob
         HAVING (sum(ps.minutes_played) > ( SELECT (max(matches.match_round) * 35)
                   FROM (epl.playerstats
                     JOIN epl.matches USING (match_id))
                  WHERE (matches.season = ( SELECT seas.s
                           FROM seas))))
        ), positionstats AS (
         SELECT ps.player_id,
            ps.position_on_field,
            count(*) AS games_on_position
           FROM (epl.playerstats ps
             JOIN epl.matches m ON ((ps.match_id = m.match_id)))
          WHERE (m.season = ( SELECT seas.s
                   FROM seas))
          GROUP BY ps.player_id, ps.position_on_field
        )
 SELECT rank() OVER (ORDER BY final_avg_rating DESC NULLS LAST) AS "#",
    player_name,
    player_dob,
    ( SELECT string_agg(position_rows.position_data, ', '::text) AS string_agg
           FROM ( SELECT (((ps_inner.position_on_field || ' ('::text) || ps_inner.games_on_position) || ')'::text) AS position_data
                   FROM positionstats ps_inner
                  WHERE ((ps_inner.player_id = ep.player_id) AND (ps_inner.games_on_position > ( SELECT (max(matches.match_round) / 7)
                           FROM (epl.playerstats
                             JOIN epl.matches USING (match_id))
                          WHERE (matches.season = ( SELECT seas.s
                                   FROM seas)))))
                  ORDER BY ps_inner.games_on_position DESC NULLS LAST) position_rows) AS popular_positions,
    matches,
    minutes,
    goals,
    assists,
    (goals + assists) AS "g+a",
    round((final_avg_rating)::numeric, 2) AS avg_rating,
    (round(shots, 1) ||
        CASE
            WHEN ((((rank() OVER (ORDER BY ep.shots DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) < (5)::numeric) THEN '(S)'::text
            WHEN (((((rank() OVER (ORDER BY ep.shots DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (5)::numeric) AND ((((rank() OVER (ORDER BY ep.shots DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (10)::numeric)) THEN '(A)'::text
            WHEN (((((rank() OVER (ORDER BY ep.shots DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (10)::numeric) AND ((((rank() OVER (ORDER BY ep.shots DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (35)::numeric)) THEN '(B)'::text
            WHEN (((((rank() OVER (ORDER BY ep.shots DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (35)::numeric) AND ((((rank() OVER (ORDER BY ep.shots DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (66)::numeric)) THEN '(C)'::text
            ELSE '(D)'::text
        END) AS shots,
    (round(on_target, 1) ||
        CASE
            WHEN ((((rank() OVER (ORDER BY ep.on_target DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) < (5)::numeric) THEN '(S)'::text
            WHEN (((((rank() OVER (ORDER BY ep.on_target DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (5)::numeric) AND ((((rank() OVER (ORDER BY ep.on_target DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (10)::numeric)) THEN '(A)'::text
            WHEN (((((rank() OVER (ORDER BY ep.on_target DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (10)::numeric) AND ((((rank() OVER (ORDER BY ep.on_target DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (35)::numeric)) THEN '(B)'::text
            WHEN (((((rank() OVER (ORDER BY ep.on_target DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (35)::numeric) AND ((((rank() OVER (ORDER BY ep.on_target DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (66)::numeric)) THEN '(C)'::text
            ELSE '(D)'::text
        END) AS on_target,
    (round(key_passes, 1) ||
        CASE
            WHEN ((((rank() OVER (ORDER BY ep.key_passes DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) < (5)::numeric) THEN '(S)'::text
            WHEN (((((rank() OVER (ORDER BY ep.key_passes DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (5)::numeric) AND ((((rank() OVER (ORDER BY ep.key_passes DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (10)::numeric)) THEN '(A)'::text
            WHEN (((((rank() OVER (ORDER BY ep.key_passes DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (10)::numeric) AND ((((rank() OVER (ORDER BY ep.key_passes DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (35)::numeric)) THEN '(B)'::text
            WHEN (((((rank() OVER (ORDER BY ep.key_passes DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (35)::numeric) AND ((((rank() OVER (ORDER BY ep.key_passes DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (66)::numeric)) THEN '(C)'::text
            ELSE '(D)'::text
        END) AS key_passes,
    (round(passes_acc, 1) ||
        CASE
            WHEN ((((rank() OVER (ORDER BY ep.passes_acc DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) < (5)::numeric) THEN '(S)'::text
            WHEN (((((rank() OVER (ORDER BY ep.passes_acc DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (5)::numeric) AND ((((rank() OVER (ORDER BY ep.passes_acc DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (10)::numeric)) THEN '(A)'::text
            WHEN (((((rank() OVER (ORDER BY ep.passes_acc DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (10)::numeric) AND ((((rank() OVER (ORDER BY ep.passes_acc DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (35)::numeric)) THEN '(B)'::text
            WHEN (((((rank() OVER (ORDER BY ep.passes_acc DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (35)::numeric) AND ((((rank() OVER (ORDER BY ep.passes_acc DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (66)::numeric)) THEN '(C)'::text
            ELSE '(D)'::text
        END) AS passes_acc,
    (round(pr_passes, 1) ||
        CASE
            WHEN ((((rank() OVER (ORDER BY ep.pr_passes DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) < (5)::numeric) THEN '(S)'::text
            WHEN (((((rank() OVER (ORDER BY ep.pr_passes DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (5)::numeric) AND ((((rank() OVER (ORDER BY ep.pr_passes DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (10)::numeric)) THEN '(A)'::text
            WHEN (((((rank() OVER (ORDER BY ep.pr_passes DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (10)::numeric) AND ((((rank() OVER (ORDER BY ep.pr_passes DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (35)::numeric)) THEN '(B)'::text
            WHEN (((((rank() OVER (ORDER BY ep.pr_passes DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (35)::numeric) AND ((((rank() OVER (ORDER BY ep.pr_passes DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (66)::numeric)) THEN '(C)'::text
            ELSE '(D)'::text
        END) AS pr_passes,
    (round(crosses_acc, 1) ||
        CASE
            WHEN ((((rank() OVER (ORDER BY ep.crosses_acc DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) < (5)::numeric) THEN '(S)'::text
            WHEN (((((rank() OVER (ORDER BY ep.crosses_acc DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (5)::numeric) AND ((((rank() OVER (ORDER BY ep.crosses_acc DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (10)::numeric)) THEN '(A)'::text
            WHEN (((((rank() OVER (ORDER BY ep.crosses_acc DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (10)::numeric) AND ((((rank() OVER (ORDER BY ep.crosses_acc DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (35)::numeric)) THEN '(B)'::text
            WHEN (((((rank() OVER (ORDER BY ep.crosses_acc DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (35)::numeric) AND ((((rank() OVER (ORDER BY ep.crosses_acc DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (66)::numeric)) THEN '(C)'::text
            ELSE '(D)'::text
        END) AS crosses_acc,
    (round(dribbles, 1) ||
        CASE
            WHEN ((((rank() OVER (ORDER BY ep.dribbles DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) < (5)::numeric) THEN '(S)'::text
            WHEN (((((rank() OVER (ORDER BY ep.dribbles DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (5)::numeric) AND ((((rank() OVER (ORDER BY ep.dribbles DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (10)::numeric)) THEN '(A)'::text
            WHEN (((((rank() OVER (ORDER BY ep.dribbles DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (10)::numeric) AND ((((rank() OVER (ORDER BY ep.dribbles DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (35)::numeric)) THEN '(B)'::text
            WHEN (((((rank() OVER (ORDER BY ep.dribbles DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (35)::numeric) AND ((((rank() OVER (ORDER BY ep.dribbles DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (66)::numeric)) THEN '(C)'::text
            ELSE '(D)'::text
        END) AS dribbles,
    (round(pr_drib, 1) ||
        CASE
            WHEN ((((rank() OVER (ORDER BY ep.pr_drib DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) < (5)::numeric) THEN '(S)'::text
            WHEN (((((rank() OVER (ORDER BY ep.pr_drib DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (5)::numeric) AND ((((rank() OVER (ORDER BY ep.pr_drib DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (10)::numeric)) THEN '(A)'::text
            WHEN (((((rank() OVER (ORDER BY ep.pr_drib DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (10)::numeric) AND ((((rank() OVER (ORDER BY ep.pr_drib DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (35)::numeric)) THEN '(B)'::text
            WHEN (((((rank() OVER (ORDER BY ep.pr_drib DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (35)::numeric) AND ((((rank() OVER (ORDER BY ep.pr_drib DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (66)::numeric)) THEN '(C)'::text
            ELSE '(D)'::text
        END) AS pr_drib,
    (round(ground, 1) ||
        CASE
            WHEN ((((rank() OVER (ORDER BY ep.ground DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) < (5)::numeric) THEN '(S)'::text
            WHEN (((((rank() OVER (ORDER BY ep.ground DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (5)::numeric) AND ((((rank() OVER (ORDER BY ep.ground DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (10)::numeric)) THEN '(A)'::text
            WHEN (((((rank() OVER (ORDER BY ep.ground DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (10)::numeric) AND ((((rank() OVER (ORDER BY ep.ground DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (35)::numeric)) THEN '(B)'::text
            WHEN (((((rank() OVER (ORDER BY ep.ground DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (35)::numeric) AND ((((rank() OVER (ORDER BY ep.ground DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (66)::numeric)) THEN '(C)'::text
            ELSE '(D)'::text
        END) AS ground,
    (round(pr_ground, 1) ||
        CASE
            WHEN ((((rank() OVER (ORDER BY ep.pr_ground DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) < (5)::numeric) THEN '(S)'::text
            WHEN (((((rank() OVER (ORDER BY ep.pr_ground DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (5)::numeric) AND ((((rank() OVER (ORDER BY ep.pr_ground DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (10)::numeric)) THEN '(A)'::text
            WHEN (((((rank() OVER (ORDER BY ep.pr_ground DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (10)::numeric) AND ((((rank() OVER (ORDER BY ep.pr_ground DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (35)::numeric)) THEN '(B)'::text
            WHEN (((((rank() OVER (ORDER BY ep.pr_ground DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (35)::numeric) AND ((((rank() OVER (ORDER BY ep.pr_ground DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (66)::numeric)) THEN '(C)'::text
            ELSE '(D)'::text
        END) AS pr_ground,
    (round(aerial, 1) ||
        CASE
            WHEN ((((rank() OVER (ORDER BY ep.aerial DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) < (5)::numeric) THEN '(S)'::text
            WHEN (((((rank() OVER (ORDER BY ep.aerial DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (5)::numeric) AND ((((rank() OVER (ORDER BY ep.aerial DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (10)::numeric)) THEN '(A)'::text
            WHEN (((((rank() OVER (ORDER BY ep.aerial DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (10)::numeric) AND ((((rank() OVER (ORDER BY ep.aerial DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (35)::numeric)) THEN '(B)'::text
            WHEN (((((rank() OVER (ORDER BY ep.aerial DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (35)::numeric) AND ((((rank() OVER (ORDER BY ep.aerial DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (66)::numeric)) THEN '(C)'::text
            ELSE '(D)'::text
        END) AS aerial,
    (round(pr_aerial, 1) ||
        CASE
            WHEN ((((rank() OVER (ORDER BY ep.pr_aerial DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) < (5)::numeric) THEN '(S)'::text
            WHEN (((((rank() OVER (ORDER BY ep.pr_aerial DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (5)::numeric) AND ((((rank() OVER (ORDER BY ep.pr_aerial DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (10)::numeric)) THEN '(A)'::text
            WHEN (((((rank() OVER (ORDER BY ep.pr_aerial DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (10)::numeric) AND ((((rank() OVER (ORDER BY ep.pr_aerial DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (35)::numeric)) THEN '(B)'::text
            WHEN (((((rank() OVER (ORDER BY ep.pr_aerial DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (35)::numeric) AND ((((rank() OVER (ORDER BY ep.pr_aerial DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (66)::numeric)) THEN '(C)'::text
            ELSE '(D)'::text
        END) AS pr_aerial,
    (round(tackles, 1) ||
        CASE
            WHEN ((((rank() OVER (ORDER BY ep.tackles DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) < (5)::numeric) THEN '(S)'::text
            WHEN (((((rank() OVER (ORDER BY ep.tackles DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (5)::numeric) AND ((((rank() OVER (ORDER BY ep.tackles DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (10)::numeric)) THEN '(A)'::text
            WHEN (((((rank() OVER (ORDER BY ep.tackles DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (10)::numeric) AND ((((rank() OVER (ORDER BY ep.tackles DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (35)::numeric)) THEN '(B)'::text
            WHEN (((((rank() OVER (ORDER BY ep.tackles DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (35)::numeric) AND ((((rank() OVER (ORDER BY ep.tackles DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (66)::numeric)) THEN '(C)'::text
            ELSE '(D)'::text
        END) AS tackles,
    (round(interceptions, 1) ||
        CASE
            WHEN ((((rank() OVER (ORDER BY ep.interceptions DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) < (5)::numeric) THEN '(S)'::text
            WHEN (((((rank() OVER (ORDER BY ep.interceptions DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (5)::numeric) AND ((((rank() OVER (ORDER BY ep.interceptions DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (10)::numeric)) THEN '(A)'::text
            WHEN (((((rank() OVER (ORDER BY ep.interceptions DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (10)::numeric) AND ((((rank() OVER (ORDER BY ep.interceptions DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (35)::numeric)) THEN '(B)'::text
            WHEN (((((rank() OVER (ORDER BY ep.interceptions DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (35)::numeric) AND ((((rank() OVER (ORDER BY ep.interceptions DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (66)::numeric)) THEN '(C)'::text
            ELSE '(D)'::text
        END) AS interceptions,
    (round(clearances, 1) ||
        CASE
            WHEN ((((rank() OVER (ORDER BY ep.clearances DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) < (5)::numeric) THEN '(S)'::text
            WHEN (((((rank() OVER (ORDER BY ep.clearances DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (5)::numeric) AND ((((rank() OVER (ORDER BY ep.clearances DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (10)::numeric)) THEN '(A)'::text
            WHEN (((((rank() OVER (ORDER BY ep.clearances DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (10)::numeric) AND ((((rank() OVER (ORDER BY ep.clearances DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (35)::numeric)) THEN '(B)'::text
            WHEN (((((rank() OVER (ORDER BY ep.clearances DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) >= (35)::numeric) AND ((((rank() OVER (ORDER BY ep.clearances DESC NULLS LAST))::numeric * 100.0) / (cnt)::numeric) <= (66)::numeric)) THEN '(C)'::text
            ELSE '(D)'::text
        END) AS clearances
   FROM eligibleplayers ep
  WHERE (EXISTS ( SELECT 1
           FROM positionstats ps
          WHERE ((ps.player_id = ep.player_id) AND (ps.games_on_position > ( SELECT (max(matches.match_round) / 7)
                   FROM (epl.playerstats
                     JOIN epl.matches USING (match_id))
                  WHERE (matches.season = ( SELECT seas.s
                           FROM seas)))))))
  ORDER BY (round((final_avg_rating)::numeric, 2)) DESC NULLS LAST;

CREATE OR REPLACE VIEW epl.v_coachstats AS
WITH teamstats AS (
         SELECT t.team_id,
            count(*) AS matches,
            sum(
                CASE
                    WHEN (ms1.goals > ms2.goals) THEN 1
                    ELSE 0
                END) AS wins,
            sum(
                CASE
                    WHEN (ms1.goals = ms2.goals) THEN 1
                    ELSE 0
                END) AS draws,
            sum(
                CASE
                    WHEN (ms1.goals < ms2.goals) THEN 1
                    ELSE 0
                END) AS losses,
            sum(ms1.goals) AS goals_for,
            sum(ms2.goals) AS goals_against,
            sum(
                CASE
                    WHEN (ms1.goals > ms2.goals) THEN 3
                    WHEN (ms1.goals = ms2.goals) THEN 1
                    ELSE 0
                END) AS points
           FROM (((epl.teams t
             JOIN epl.matchstats ms1 ON ((t.team_id = ms1.team_id)))
             JOIN epl.matchstats ms2 ON (((ms1.match_id = ms2.match_id) AND (ms1.team_id <> ms2.team_id))))
             JOIN epl.matches m ON ((ms1.match_id = m.match_id)))
          GROUP BY t.team_id
        ), activeassignments AS (
         SELECT ct.coach_id,
            c.coach_name,
            ct.team_id,
            m.match_id,
                CASE
                    WHEN ((ct.contract_end IS NULL) AND (m.match_date >= ct.contract_start)) THEN 1
                    WHEN ((ct.contract_end IS NOT NULL) AND ((m.match_date >= ct.contract_start) AND (m.match_date <= ct.contract_end))) THEN 1
                    ELSE 0
                END AS is_active_during_match
           FROM ((epl.coachteams ct
             JOIN epl.coaches c ON ((ct.coach_id = c.coach_id)))
             JOIN epl.matches m ON (((m.team1_id = ct.team_id) OR (m.team2_id = ct.team_id))))
        ), coachseasonstats AS (
         SELECT aa.coach_id,
            aa.coach_name,
            ms1.team_id,
            count(DISTINCT aa.match_id) AS matches,
            sum(
                CASE
                    WHEN (ms1.goals > ms2.goals) THEN 1
                    ELSE 0
                END) AS wins,
            sum(
                CASE
                    WHEN (ms1.goals = ms2.goals) THEN 1
                    ELSE 0
                END) AS draws,
            sum(
                CASE
                    WHEN (ms1.goals < ms2.goals) THEN 1
                    ELSE 0
                END) AS losses,
            sum(ms1.goals) AS goals_for,
            sum(ms2.goals) AS goals_against,
            sum(
                CASE
                    WHEN (ms1.goals > ms2.goals) THEN 3
                    WHEN (ms1.goals = ms2.goals) THEN 1
                    ELSE 0
                END) AS points
           FROM ((activeassignments aa
             JOIN epl.matchstats ms1 ON (((aa.match_id = ms1.match_id) AND (aa.team_id = ms1.team_id))))
             JOIN epl.matchstats ms2 ON (((ms1.match_id = ms2.match_id) AND (ms1.team_id <> ms2.team_id))))
          WHERE (aa.is_active_during_match = 1)
          GROUP BY aa.coach_id, aa.coach_name, ms1.team_id
        )
 SELECT css.coach_name,
    teams.team_name,
    css.matches,
    css.wins,
    css.draws,
    css.losses,
    ((css.goals_for || ':'::text) || css.goals_against) AS goals,
    css.points,
    round((((css.points)::numeric * 1.0) / (css.matches)::numeric), 2) AS point_per_mathes
   FROM (coachseasonstats css
     JOIN epl.teams USING (team_id))
  ORDER BY (round((((css.points)::numeric * 1.0) / (css.matches)::numeric), 2)) DESC NULLS LAST, css.points DESC NULLS LAST, css.wins DESC NULLS LAST, (css.goals_for - css.goals_against) DESC NULLS LAST, css.goals_for DESC NULLS LAST;

CREATE OR REPLACE VIEW epl.v_domestictransfers AS
SELECT row_number() OVER (ORDER BY p1.fee_in DESC NULLS LAST) AS "№",
    players.player_name AS "Игрок",
    t2.team_name AS "Из",
    t1.team_name AS "В",
    (p1.fee_in || ' млн €'::text) AS "Цена",
    p1.contract_start AS "Дата",
        CASE
            WHEN ((p1.contract_start >= '2024-05-30'::date) AND (p1.contract_start <= '2024-09-30'::date)) THEN 'Лето 2024'::text
            WHEN ((p1.contract_start >= '2024-10-30'::date) AND (p1.contract_start <= '2025-02-28'::date)) THEN 'Зима 2025'::text
            WHEN ((p1.contract_start >= '2025-05-30'::date) AND (p1.contract_start <= '2025-09-30'::date)) THEN 'Лето 2025'::text
            WHEN ((p1.contract_start >= '2025-10-30'::date) AND (p1.contract_start <= '2026-02-28'::date)) THEN 'Зима 2026'::text
            WHEN ((p1.contract_start >= '2026-05-30'::date) AND (p1.contract_start <= '2026-09-30'::date)) THEN 'Лето 2026'::text
            ELSE NULL::text
        END AS "Окно"
   FROM ((((epl.playerteams p1
     JOIN epl.players USING (player_id))
     JOIN epl.playerteams p2 ON (((p1.player_id = p2.player_id) AND (p1.contract_start = p2.contract_end) AND (p1.team_id <> p2.team_id))))
     JOIN epl.teams t1 ON ((t1.team_id = p1.team_id)))
     JOIN epl.teams t2 ON ((t2.team_id = p2.team_id)))
  WHERE (p1.transfer_type_in = 'transfer'::text)
  ORDER BY p1.fee_in DESC NULLS LAST;

CREATE OR REPLACE VIEW epl.v_goalkeepers AS
WITH playermatches AS (
         SELECT ps.player_id,
            p.player_name,
            ps.match_id,
            ps.team_id
           FROM ((epl.playerstats ps
             JOIN epl.players p ON ((ps.player_id = p.player_id)))
             JOIN epl.matches m ON ((ps.match_id = m.match_id)))
          WHERE ((ps.position_on_field = 'GK'::text) AND (m.season = ( SELECT max(matches.season) AS max
                   FROM epl.matches)))
        ), matchoutcomes AS (
         SELECT pm.player_id,
            pm.player_name,
            pm.match_id,
            ms2.goals AS goals_conceded,
            ps.rating
           FROM (((playermatches pm
             JOIN epl.matchstats ms1 ON (((pm.match_id = ms1.match_id) AND (pm.team_id = ms1.team_id))))
             JOIN epl.matchstats ms2 ON (((pm.match_id = ms2.match_id) AND (pm.team_id <> ms2.team_id))))
             JOIN epl.playerstats ps ON (((ps.match_id = pm.match_id) AND (ps.player_id = pm.player_id))))
        )
 SELECT player_name,
    count(*) AS matches_played,
    sum(goals_conceded) AS goals_conceded,
    sum(
        CASE
            WHEN (goals_conceded = 0) THEN 1
            ELSE 0
        END) AS clean_sheets,
    round(((100.0 * (sum(
        CASE
            WHEN (goals_conceded = 0) THEN 1
            ELSE 0
        END))::numeric) / (NULLIF(count(*), 0))::numeric), 2) AS clean_sheet_percentage,
    round((avg(rating))::numeric, 2) AS rating
   FROM matchoutcomes
  GROUP BY player_id, player_name
  ORDER BY (sum(
        CASE
            WHEN (goals_conceded = 0) THEN 1
            ELSE 0
        END)) DESC NULLS LAST;

CREATE OR REPLACE VIEW epl.v_goalstats AS
WITH seas AS (
         SELECT max(matches.season) AS s
           FROM epl.matches
        ), goals_cte AS (
         SELECT playeractions.player_id,
            count(*) AS goals
           FROM (epl.playeractions
             JOIN epl.matches USING (match_id))
          WHERE ((playeractions.action_type = 'Goal'::text) AND (matches.season = ( SELECT seas.s
                   FROM seas)) AND (playeractions.action_details !~~ 'Own%'::text))
          GROUP BY playeractions.player_id
        ), assists_cte AS (
         SELECT playeractions.assist_by AS player_id,
            count(*) AS assist
           FROM (epl.playeractions
             JOIN epl.matches USING (match_id))
          WHERE ((playeractions.action_type = 'Goal'::text) AND (matches.season = ( SELECT seas.s
                   FROM seas)) AND (playeractions.assist_by IS NOT NULL))
          GROUP BY playeractions.assist_by
        ), preassists_cte AS (
         SELECT playeractions.pre_assist_by AS player_id,
            count(*) AS preassist
           FROM (epl.playeractions
             JOIN epl.matches USING (match_id))
          WHERE ((playeractions.action_type = 'Goal'::text) AND (matches.season = ( SELECT seas.s
                   FROM seas)) AND (playeractions.pre_assist_by IS NOT NULL))
          GROUP BY playeractions.pre_assist_by
        ), player_current_team AS (
         SELECT ranked_teams.player_id,
            ranked_teams.team_name
           FROM ( SELECT pt.player_id,
                    t.team_name,
                    row_number() OVER (PARTITION BY pt.player_id ORDER BY COALESCE(pt.contract_end, '9999-12-31'::date) DESC NULLS LAST) AS rn
                   FROM (epl.playerteams pt
                     JOIN epl.teams t ON ((pt.team_id = t.team_id)))) ranked_teams
          WHERE (ranked_teams.rn = 1)
        )
 SELECT p.player_name,
    pct.team_name,
    COALESCE(g.goals, (0)::bigint) AS goals,
    COALESCE(a.assist, (0)::bigint) AS assist,
    COALESCE(pa.preassist, (0)::bigint) AS preassist
   FROM ((((epl.players p
     LEFT JOIN player_current_team pct ON ((p.player_id = pct.player_id)))
     LEFT JOIN goals_cte g ON ((p.player_id = g.player_id)))
     LEFT JOIN assists_cte a ON ((p.player_id = a.player_id)))
     LEFT JOIN preassists_cte pa ON ((p.player_id = pa.player_id)))
  WHERE ((COALESCE(g.goals, (0)::bigint) > 0) OR (COALESCE(a.assist, (0)::bigint) > 0) OR (COALESCE(pa.preassist, (0)::bigint) > 0))
  ORDER BY COALESCE(g.goals, (0)::bigint) DESC NULLS LAST, COALESCE(a.assist, (0)::bigint) DESC NULLS LAST, COALESCE(pa.preassist, (0)::bigint) DESC NULLS LAST;

CREATE OR REPLACE VIEW epl.v_ratingepv AS
SELECT p.player_name,
    p.player_position,
    COALESCE(current_team.team_name, last_team.team_name) AS team_name,
    sum(ps.minutes_played) AS total_minutes,
    round((((sum((((((((((((((((COALESCE(x.epv_carry_n, (0)::double precision) + COALESCE(x.epv_carry_p, (0)::double precision)) + COALESCE(x.epv_open_play_acc_n, (0)::double precision)) + COALESCE(x.epv_open_play_acc_p, (0)::double precision)) + COALESCE(x.epv_open_play_inacc_intercept, (0)::double precision)) + COALESCE(x.epv_open_play_inacc_offside, (0)::double precision)) + COALESCE(x.epv_open_play_inacc_out, (0)::double precision)) + COALESCE(x.epv_set_piece_corner_acc_n, (0)::double precision)) + COALESCE(x.epv_set_piece_corner_acc_p, (0)::double precision)) + COALESCE(x.epv_set_piece_corner_inacc, (0)::double precision)) + COALESCE(x.epv_set_piece_freekick_acc_n, (0)::double precision)) + COALESCE(x.epv_set_piece_freekick_acc_p, (0)::double precision)) + COALESCE(x.epv_set_piece_freekick_inacc, (0)::double precision)) + COALESCE(x.epv_set_piece_throw_inacc, (0)::double precision)) + COALESCE(x.epv_set_piece_throw_acc_n, (0)::double precision)) + COALESCE(x.epv_set_piece_throw_acc_p, (0)::double precision))) / (NULLIF(sum(ps.minutes_played), 0))::double precision) * (90)::double precision))::numeric, 3) AS total_90,
    round((((sum((COALESCE(x.epv_carry_n, (0)::double precision) + COALESCE(x.epv_carry_p, (0)::double precision))) / (NULLIF(sum(ps.minutes_played), 0))::double precision) * (90)::double precision))::numeric, 3) AS carry_90,
    round((((sum(((((COALESCE(x.epv_open_play_acc_n, (0)::double precision) + COALESCE(x.epv_open_play_acc_p, (0)::double precision)) + COALESCE(x.epv_open_play_inacc_intercept, (0)::double precision)) + COALESCE(x.epv_open_play_inacc_offside, (0)::double precision)) + COALESCE(x.epv_open_play_inacc_out, (0)::double precision))) / (NULLIF(sum(ps.minutes_played), 0))::double precision) * (90)::double precision))::numeric, 3) AS open_play_90,
    round((((sum(((((((((COALESCE(x.epv_set_piece_corner_acc_n, (0)::double precision) + COALESCE(x.epv_set_piece_corner_acc_p, (0)::double precision)) + COALESCE(x.epv_set_piece_corner_inacc, (0)::double precision)) + COALESCE(x.epv_set_piece_freekick_acc_n, (0)::double precision)) + COALESCE(x.epv_set_piece_freekick_acc_p, (0)::double precision)) + COALESCE(x.epv_set_piece_freekick_inacc, (0)::double precision)) + COALESCE(x.epv_set_piece_throw_inacc, (0)::double precision)) + COALESCE(x.epv_set_piece_throw_acc_n, (0)::double precision)) + COALESCE(x.epv_set_piece_throw_acc_p, (0)::double precision))) / (NULLIF(sum(ps.minutes_played), 0))::double precision) * (90)::double precision))::numeric, 3) AS set_piece_90
   FROM (((((epl.players p
     JOIN epl.playerstats ps ON ((p.player_id = ps.player_id)))
     JOIN epl.xglab x ON ((ps.player_stat_id = x.player_stat_id)))
     JOIN epl.matches m ON ((ps.match_id = m.match_id)))
     LEFT JOIN ( SELECT pt.player_id,
            t.team_name
           FROM (epl.playerteams pt
             JOIN epl.teams t ON ((pt.team_id = t.team_id)))
          WHERE (pt.contract_end IS NULL)) current_team ON ((p.player_id = current_team.player_id)))
     LEFT JOIN ( SELECT pt.player_id,
            t.team_name
           FROM (epl.playerteams pt
             JOIN epl.teams t ON ((pt.team_id = t.team_id)))
          WHERE (pt.contract_end IS NOT NULL)
          ORDER BY pt.contract_end DESC NULLS LAST) last_team ON ((p.player_id = last_team.player_id)))
  WHERE (m.season = ( SELECT max(matches.season) AS max
           FROM epl.matches))
  GROUP BY p.player_name, p.player_position, COALESCE(current_team.team_name, last_team.team_name)
 HAVING (sum(ps.minutes_played) > 500)
  ORDER BY (round((((sum((((((((((((((((COALESCE(x.epv_carry_n, (0)::double precision) + COALESCE(x.epv_carry_p, (0)::double precision)) + COALESCE(x.epv_open_play_acc_n, (0)::double precision)) + COALESCE(x.epv_open_play_acc_p, (0)::double precision)) + COALESCE(x.epv_open_play_inacc_intercept, (0)::double precision)) + COALESCE(x.epv_open_play_inacc_offside, (0)::double precision)) + COALESCE(x.epv_open_play_inacc_out, (0)::double precision)) + COALESCE(x.epv_set_piece_corner_acc_n, (0)::double precision)) + COALESCE(x.epv_set_piece_corner_acc_p, (0)::double precision)) + COALESCE(x.epv_set_piece_corner_inacc, (0)::double precision)) + COALESCE(x.epv_set_piece_freekick_acc_n, (0)::double precision)) + COALESCE(x.epv_set_piece_freekick_acc_p, (0)::double precision)) + COALESCE(x.epv_set_piece_freekick_inacc, (0)::double precision)) + COALESCE(x.epv_set_piece_throw_inacc, (0)::double precision)) + COALESCE(x.epv_set_piece_throw_acc_n, (0)::double precision)) + COALESCE(x.epv_set_piece_throw_acc_p, (0)::double precision))) / (NULLIF(sum(ps.minutes_played), 0))::double precision) * (90)::double precision))::numeric, 3)) DESC NULLS LAST;

CREATE OR REPLACE VIEW epl.v_table AS
WITH ss AS (
         SELECT max(matches.season) AS s
           FROM epl.matches
        ), teamstats AS (
         SELECT t.team_id,
            t.team_name,
            count(*) AS matches,
            sum(
                CASE
                    WHEN (ms1.goals > ms2.goals) THEN 1
                    ELSE 0
                END) AS wins,
            sum(
                CASE
                    WHEN (ms1.goals = ms2.goals) THEN 1
                    ELSE 0
                END) AS draws,
            sum(
                CASE
                    WHEN (ms1.goals < ms2.goals) THEN 1
                    ELSE 0
                END) AS losses,
            sum(ms1.goals) AS goals_for,
            sum(ms2.goals) AS goals_against,
            sum(
                CASE
                    WHEN (ms1.goals > ms2.goals) THEN 3
                    WHEN (ms1.goals = ms2.goals) THEN 1
                    ELSE 0
                END) AS points
           FROM (((epl.teams t
             JOIN epl.matchstats ms1 ON ((t.team_id = ms1.team_id)))
             JOIN epl.matchstats ms2 ON (((ms1.match_id = ms2.match_id) AND (ms1.team_id <> ms2.team_id))))
             JOIN epl.matches m ON ((ms1.match_id = m.match_id)))
          WHERE (m.season = ( SELECT ss.s
                   FROM ss))
          GROUP BY t.team_id, t.team_name
        ), headtoheadgoals AS (
         SELECT ms1.team_id,
            sum(ms1.goals) AS h2h_goals
           FROM ((((epl.matchstats ms1
             JOIN epl.matchstats ms2 ON (((ms1.match_id = ms2.match_id) AND (ms1.team_id <> ms2.team_id))))
             JOIN epl.matches m ON ((ms1.match_id = m.match_id)))
             JOIN teamstats ts1 ON ((ms1.team_id = ts1.team_id)))
             JOIN teamstats ts2 ON ((ms2.team_id = ts2.team_id)))
          WHERE ((m.season = ( SELECT ss.s
                   FROM ss)) AND (ts1.points = ts2.points))
          GROUP BY ms1.team_id
        ), orderedmatches AS (
         SELECT t.team_name,
            m.match_date,
            m.match_time,
            m.match_round,
            m.match_id,
                CASE
                    WHEN (ms1.goals > ms2.goals) THEN '🟢'::text
                    WHEN (ms1.goals = ms2.goals) THEN '🟡'::text
                    ELSE '🔴'::text
                END AS result_icon
           FROM (((epl.matchstats ms1
             JOIN epl.matchstats ms2 ON (((ms1.match_id = ms2.match_id) AND (ms1.team_id <> ms2.team_id))))
             JOIN epl.matches m ON ((ms1.match_id = m.match_id)))
             JOIN epl.teams t ON ((ms1.team_id = t.team_id)))
          WHERE (m.season = ( SELECT ss.s
                   FROM ss))
          ORDER BY m.match_date NULLS FIRST, m.match_time NULLS FIRST, m.match_round NULLS FIRST, m.match_id NULLS FIRST
        ), teamform AS (
         SELECT orderedmatches.team_name,
            string_agg(orderedmatches.result_icon, ''::text ORDER BY orderedmatches.match_date, orderedmatches.match_time, orderedmatches.match_round, orderedmatches.match_id) AS form
           FROM orderedmatches
          GROUP BY orderedmatches.team_name
        )
 SELECT ts.team_name,
    ts.matches,
    ts.wins,
    ts.draws,
    ts.losses,
    ((ts.goals_for || ':'::text) || ts.goals_against) AS goals,
    ts.points,
    COALESCE(tf.form, ''::text) AS "Форма"
   FROM ((teamstats ts
     LEFT JOIN headtoheadgoals h2h ON ((ts.team_id = h2h.team_id)))
     LEFT JOIN teamform tf ON ((ts.team_name = tf.team_name)))
  ORDER BY ts.points DESC NULLS LAST, COALESCE(h2h.h2h_goals, (0)::bigint) DESC NULLS LAST, ts.wins DESC NULLS LAST, (ts.goals_for - ts.goals_against) DESC NULLS LAST, ts.goals_for DESC NULLS LAST;

CREATE OR REPLACE VIEW epl.v_tm_countries AS
SELECT players.player_national AS country,
    count(DISTINCT playerstats.player_id) AS player,
    count(*) AS matches,
    sum(playerstats.goals) AS goals
   FROM ((epl.playerstats
     JOIN epl.players USING (player_id))
     JOIN epl.matches USING (match_id))
  WHERE (matches.season = ( SELECT max(matches_1.season) AS max
           FROM epl.matches matches_1))
  GROUP BY players.player_national
  ORDER BY (sum(playerstats.goals)) DESC NULLS LAST;

CREATE OR REPLACE VIEW epl.v_tm_fairplay AS
SELECT teams.team_name AS club,
    count(*) FILTER (WHERE playerstats.yellow_card) AS yc,
    count(*) FILTER (WHERE playerstats.second_yellow_card) AS "2YC",
    count(*) FILTER (WHERE playerstats.red_card) AS rc,
    ((count(*) FILTER (WHERE playerstats.yellow_card) + (count(*) FILTER (WHERE playerstats.second_yellow_card) * 3)) + (count(*) FILTER (WHERE playerstats.red_card) * 5)) AS points
   FROM ((epl.playerstats
     JOIN epl.teams USING (team_id))
     JOIN epl.matches USING (match_id))
  WHERE (matches.season = ( SELECT max(matches_1.season) AS max
           FROM epl.matches matches_1))
  GROUP BY teams.team_name
  ORDER BY ((count(*) FILTER (WHERE playerstats.yellow_card) + (count(*) FILTER (WHERE playerstats.second_yellow_card) * 3)) + (count(*) FILTER (WHERE playerstats.red_card) * 5)) NULLS FIRST;

CREATE OR REPLACE VIEW epl.v_tm_goaldistributionpositions AS
WITH currentseason AS (
         SELECT max(season_year.season) AS max
           FROM epl.matches season_year
        ), teamplayergoalsinseason AS (
         SELECT ps.team_id,
            sum(
                CASE
                    WHEN (ps.position_on_field ~~ '%B'::text) THEN ps.goals
                    ELSE 0
                END) AS total_goals_defenders,
            sum(
                CASE
                    WHEN (ps.position_on_field ~~ '%M'::text) THEN ps.goals
                    ELSE 0
                END) AS total_goals_midfielders,
            sum(
                CASE
                    WHEN ((ps.position_on_field ~~ '%W'::text) OR (ps.position_on_field ~~ '%T'::text) OR (ps.position_on_field ~~ '%F'::text)) THEN ps.goals
                    ELSE 0
                END) AS total_goals_forwards
           FROM (epl.playerstats ps
             JOIN epl.matches m ON ((ps.match_id = m.match_id)))
          WHERE (m.season = ( SELECT max(matches.season) AS max
                   FROM epl.matches))
          GROUP BY ps.team_id
        ), teamoverallgoalsinseason AS (
         SELECT ms.team_id,
            sum(ms.goals) AS total_overall_goals
           FROM (epl.matchstats ms
             JOIN epl.matches m ON ((ms.match_id = m.match_id)))
          WHERE (m.season = ( SELECT max(matches.season) AS max
                   FROM epl.matches))
          GROUP BY ms.team_id
        )
 SELECT t.team_name AS "Club",
    COALESCE(tpg.total_goals_defenders, (0)::bigint) AS "Defender",
    COALESCE(tpg.total_goals_midfielders, (0)::bigint) AS "Midfielder",
    COALESCE(tpg.total_goals_forwards, (0)::bigint) AS "Forward",
    COALESCE(tog.total_overall_goals, (0)::bigint) AS "Total"
   FROM ((epl.teams t
     LEFT JOIN teamplayergoalsinseason tpg ON ((t.team_id = tpg.team_id)))
     LEFT JOIN teamoverallgoalsinseason tog ON ((t.team_id = tog.team_id)))
  WHERE (COALESCE(tog.total_overall_goals, (0)::bigint) > 0)
  ORDER BY COALESCE(tog.total_overall_goals, (0)::bigint) DESC NULLS LAST;

CREATE OR REPLACE VIEW epl.v_tm_goaldistributiontype AS
WITH currentseason AS (
         SELECT max(season_year.season) AS max
           FROM epl.matches season_year
        ), teamgoalsbytype AS (
         SELECT pa.team_id,
            sum(
                CASE
                    WHEN (pa.action_details ~~ 'Right%'::text) THEN 1
                    ELSE 0
                END) AS goals_right_footed,
            sum(
                CASE
                    WHEN (pa.action_details ~~ 'Left%'::text) THEN 1
                    ELSE 0
                END) AS goals_left_footed,
            sum(
                CASE
                    WHEN (pa.action_details = 'Head'::text) THEN 1
                    ELSE 0
                END) AS goals_header,
            sum(
                CASE
                    WHEN (pa.action_details ~~ 'Pen%'::text) THEN 1
                    ELSE 0
                END) AS goals_penalty,
            sum(
                CASE
                    WHEN (pa.action_details ~~ 'Free%'::text) THEN 1
                    ELSE 0
                END) AS goals_freekick,
            sum(
                CASE
                    WHEN (pa.action_details ~~ 'Own%'::text) THEN 1
                    ELSE 0
                END) AS goals_own,
            count(pa.action_id) AS total_goals_count
           FROM (epl.playeractions pa
             JOIN epl.matches m ON ((pa.match_id = m.match_id)))
          WHERE ((pa.action_type = 'Goal'::text) AND (m.season = ( SELECT max(matches.season) AS max
                   FROM epl.matches)))
          GROUP BY pa.team_id
        )
 SELECT t.team_name AS "Club",
    COALESCE(tgt.goals_right_footed, (0)::bigint) AS "Right-footed",
    COALESCE(tgt.goals_left_footed, (0)::bigint) AS "Left-footed",
    COALESCE(tgt.goals_header, (0)::bigint) AS "Header",
    COALESCE(tgt.goals_penalty, (0)::bigint) AS "Penalty",
    COALESCE(tgt.goals_freekick, (0)::bigint) AS "Freekick",
    COALESCE(tgt.goals_own, (0)::bigint) AS "Own goals",
    COALESCE(tgt.total_goals_count, (0)::bigint) AS "Total"
   FROM (epl.teams t
     LEFT JOIN teamgoalsbytype tgt ON ((t.team_id = tgt.team_id)))
  WHERE (COALESCE(tgt.total_goals_count, (0)::bigint) > 0)
  ORDER BY COALESCE(tgt.total_goals_count, (0)::bigint) DESC NULLS LAST;

CREATE OR REPLACE VIEW epl.v_tm_goalproportion AS
WITH currentseason AS (
         SELECT max(season_year.season) AS max
           FROM epl.matches season_year
        ), teamtotalgoals AS (
         SELECT ms.team_id,
            sum(ms.goals) AS total_team_goals
           FROM (epl.matchstats ms
             JOIN epl.matches m ON ((ms.match_id = m.match_id)))
          WHERE (m.season = ( SELECT max(matches.season) AS max
                   FROM epl.matches))
          GROUP BY ms.team_id
        ), playerstatsaggregated AS (
         SELECT ps.player_id,
            ps.team_id,
            sum(ps.goals) AS player_goals
           FROM (epl.playerstats ps
             JOIN epl.matches m ON ((ps.match_id = m.match_id)))
          WHERE (m.season = ( SELECT max(matches.season) AS max
                   FROM epl.matches))
          GROUP BY ps.player_id, ps.team_id
        )
 SELECT p.player_name AS player,
    t.team_name AS club,
    ttg.total_team_goals AS teamgoals,
    psa.player_goals AS playergoals,
        CASE
            WHEN (ttg.total_team_goals = 0) THEN (0)::numeric
            ELSE round(((((psa.player_goals)::double precision / (ttg.total_team_goals)::double precision) * (100)::double precision))::numeric, 1)
        END AS percent
   FROM (((playerstatsaggregated psa
     JOIN teamtotalgoals ttg ON ((psa.team_id = ttg.team_id)))
     JOIN epl.players p ON ((psa.player_id = p.player_id)))
     JOIN epl.teams t ON ((psa.team_id = t.team_id)))
  ORDER BY
        CASE
            WHEN (ttg.total_team_goals = 0) THEN (0)::numeric
            ELSE round(((((psa.player_goals)::double precision / (ttg.total_team_goals)::double precision) * (100)::double precision))::numeric, 1)
        END DESC NULLS LAST, psa.player_goals DESC NULLS LAST;

CREATE OR REPLACE VIEW epl.v_tm_poinafterfallingbehind AS
WITH goalevents AS (
         SELECT pa.match_id,
            pa.team_id AS scoring_team_id,
            pa.action_minute,
            pa.action_id,
            ms1.team_id AS team_a,
            ms2.team_id AS team_b
           FROM (((epl.playeractions pa
             JOIN epl.matches m ON ((m.match_id = pa.match_id)))
             JOIN epl.matchstats ms1 ON ((pa.match_id = ms1.match_id)))
             JOIN epl.matchstats ms2 ON (((pa.match_id = ms2.match_id) AND (ms1.team_id < ms2.team_id))))
          WHERE ((pa.action_type = 'Goal'::text) AND (m.season = ( SELECT max(matches.season) AS max
                   FROM epl.matches)))
        ), scoreflow AS (
         SELECT goalevents.match_id,
            goalevents.team_a,
            goalevents.team_b,
            sum(
                CASE
                    WHEN (goalevents.scoring_team_id = goalevents.team_a) THEN 1
                    ELSE 0
                END) OVER (PARTITION BY goalevents.match_id ORDER BY goalevents.action_minute, goalevents.action_id) AS score_a,
            sum(
                CASE
                    WHEN (goalevents.scoring_team_id = goalevents.team_b) THEN 1
                    ELSE 0
                END) OVER (PARTITION BY goalevents.match_id ORDER BY goalevents.action_minute, goalevents.action_id) AS score_b
           FROM goalevents
        ), teamsthattrailed AS (
         SELECT DISTINCT trailed_teams.match_id,
            trailed_teams.team_id
           FROM ( SELECT scoreflow.match_id,
                    scoreflow.team_a AS team_id
                   FROM scoreflow
                  WHERE (scoreflow.score_a < scoreflow.score_b)
                UNION
                 SELECT scoreflow.match_id,
                    scoreflow.team_b AS team_id
                   FROM scoreflow
                  WHERE (scoreflow.score_b < scoreflow.score_a)) trailed_teams
        ), finalstats AS (
         SELECT tt.team_id,
            t.team_name,
                CASE
                    WHEN (ms_own.goals > ms_opp.goals) THEN 3
                    WHEN (ms_own.goals = ms_opp.goals) THEN 1
                    ELSE 0
                END AS match_points,
                CASE
                    WHEN (ms_own.goals > ms_opp.goals) THEN 1
                    ELSE 0
                END AS is_win,
                CASE
                    WHEN (ms_own.goals = ms_opp.goals) THEN 1
                    ELSE 0
                END AS is_draw,
                CASE
                    WHEN (ms_own.goals < ms_opp.goals) THEN 1
                    ELSE 0
                END AS is_loss
           FROM (((teamsthattrailed tt
             JOIN epl.teams t ON ((tt.team_id = t.team_id)))
             JOIN epl.matchstats ms_own ON (((tt.match_id = ms_own.match_id) AND (tt.team_id = ms_own.team_id))))
             JOIN epl.matchstats ms_opp ON (((tt.match_id = ms_opp.match_id) AND (tt.team_id <> ms_opp.team_id))))
        )
 SELECT team_name AS club,
    count(*) AS deficits,
    sum(is_win) AS wins,
    sum(is_draw) AS draws,
    sum(is_loss) AS losses,
    sum(match_points) AS points
   FROM finalstats
  GROUP BY team_id, team_name
  ORDER BY (sum(match_points)) DESC NULLS LAST, (sum(is_win)) DESC NULLS LAST;

CREATE OR REPLACE VIEW epl.v_tm_poinaftertakinklead AS
WITH goalevents AS (
         SELECT pa.match_id,
            pa.team_id AS scoring_team_id,
            pa.action_minute,
            pa.action_id,
            ms1.team_id AS team_a,
            ms2.team_id AS team_b
           FROM (((epl.playeractions pa
             JOIN epl.matches m ON ((pa.match_id = m.match_id)))
             JOIN epl.matchstats ms1 ON ((pa.match_id = ms1.match_id)))
             JOIN epl.matchstats ms2 ON (((pa.match_id = ms2.match_id) AND (ms1.team_id < ms2.team_id))))
          WHERE ((pa.action_type = 'Goal'::text) AND (m.season = ( SELECT max(matches.season) AS max
                   FROM epl.matches)))
        ), scoreflow AS (
         SELECT goalevents.match_id,
            goalevents.team_a,
            goalevents.team_b,
            sum(
                CASE
                    WHEN (goalevents.scoring_team_id = goalevents.team_a) THEN 1
                    ELSE 0
                END) OVER (PARTITION BY goalevents.match_id ORDER BY goalevents.action_minute, goalevents.action_id) AS score_a,
            sum(
                CASE
                    WHEN (goalevents.scoring_team_id = goalevents.team_b) THEN 1
                    ELSE 0
                END) OVER (PARTITION BY goalevents.match_id ORDER BY goalevents.action_minute, goalevents.action_id) AS score_b
           FROM goalevents
        ), teamsthatled AS (
         SELECT DISTINCT leading_teams.match_id,
            leading_teams.team_id
           FROM ( SELECT scoreflow.match_id,
                    scoreflow.team_a AS team_id
                   FROM scoreflow
                  WHERE (scoreflow.score_a > scoreflow.score_b)
                UNION
                 SELECT scoreflow.match_id,
                    scoreflow.team_b AS team_id
                   FROM scoreflow
                  WHERE (scoreflow.score_b > scoreflow.score_a)) leading_teams
        ), finalstats AS (
         SELECT tl.team_id,
            t.team_name,
                CASE
                    WHEN (ms_own.goals > ms_opp.goals) THEN 3
                    WHEN (ms_own.goals = ms_opp.goals) THEN 1
                    ELSE 0
                END AS match_points,
                CASE
                    WHEN (ms_own.goals > ms_opp.goals) THEN 1
                    ELSE 0
                END AS is_win,
                CASE
                    WHEN (ms_own.goals = ms_opp.goals) THEN 1
                    ELSE 0
                END AS is_draw,
                CASE
                    WHEN (ms_own.goals < ms_opp.goals) THEN 1
                    ELSE 0
                END AS is_loss
           FROM (((teamsthatled tl
             JOIN epl.teams t ON ((tl.team_id = t.team_id)))
             JOIN epl.matchstats ms_own ON (((tl.match_id = ms_own.match_id) AND (tl.team_id = ms_own.team_id))))
             JOIN epl.matchstats ms_opp ON (((tl.match_id = ms_opp.match_id) AND (tl.team_id <> ms_opp.team_id))))
        )
 SELECT team_name AS club,
    count(*) AS "Times leading",
    sum(is_win) AS wins,
    sum(is_draw) AS draws,
    sum(is_loss) AS losses,
    sum(match_points) AS points
   FROM finalstats
  GROUP BY team_id, team_name
  ORDER BY (sum(match_points)) DESC NULLS LAST, (sum(is_win)) DESC NULLS LAST;

CREATE OR REPLACE VIEW epl.v_tm_scorerduos AS
SELECT row_number() OVER (ORDER BY (count(*)) DESC NULLS LAST) AS n,
    t.team_name AS club,
    p.player_name AS scorer,
    p2.player_name AS provider,
    count(*) AS goals
   FROM ((((epl.playeractions a
     JOIN epl.players p ON ((a.player_id = p.player_id)))
     LEFT JOIN epl.players p2 ON ((a.assist_by = p2.player_id)))
     JOIN epl.teams t ON ((t.team_id = a.team_id)))
     JOIN epl.matches m ON ((m.match_id = a.match_id)))
  WHERE ((a.assist_by IS NOT NULL) AND (m.season = ( SELECT max(matches.season) AS max
           FROM epl.matches)))
  GROUP BY p.player_name, p2.player_name, a.team_id, t.team_name
  ORDER BY (count(*)) DESC NULLS LAST;

CREATE OR REPLACE VIEW epl.v_tm_series AS
WITH teammatchresults AS (
         SELECT t.team_name,
            ms1.team_id,
            m.match_date,
            m.match_id,
                CASE
                    WHEN (ms1.goals > ms2.goals) THEN 1
                    ELSE 0
                END AS is_win,
                CASE
                    WHEN (ms1.goals >= ms2.goals) THEN 1
                    ELSE 0
                END AS is_unbeaten,
                CASE
                    WHEN (ms1.goals <= ms2.goals) THEN 1
                    ELSE 0
                END AS is_winless,
                CASE
                    WHEN (ms1.goals < ms2.goals) THEN 1
                    ELSE 0
                END AS is_loss,
                CASE
                    WHEN (ms2.goals = 0) THEN 1
                    ELSE 0
                END AS is_clean_sheet,
            row_number() OVER (PARTITION BY ms1.team_id ORDER BY m.match_date DESC NULLS LAST, m.match_id DESC NULLS LAST) AS rn
           FROM (((epl.matchstats ms1
             JOIN epl.matchstats ms2 ON (((ms1.match_id = ms2.match_id) AND (ms1.team_id <> ms2.team_id))))
             JOIN epl.matches m ON ((ms1.match_id = m.match_id)))
             JOIN epl.teams t ON ((ms1.team_id = t.team_id)))
          WHERE (m.season = ( SELECT max(matches.season) AS max
                   FROM epl.matches))
        ), seriesbreakers AS (
         SELECT teammatchresults.team_id,
            teammatchresults.team_name,
            min(
                CASE
                    WHEN (teammatchresults.is_win = 0) THEN teammatchresults.rn
                    ELSE NULL::bigint
                END) AS first_non_win,
            min(
                CASE
                    WHEN (teammatchresults.is_unbeaten = 0) THEN teammatchresults.rn
                    ELSE NULL::bigint
                END) AS first_defeat,
            min(
                CASE
                    WHEN (teammatchresults.is_winless = 0) THEN teammatchresults.rn
                    ELSE NULL::bigint
                END) AS first_win,
            min(
                CASE
                    WHEN (teammatchresults.is_loss = 0) THEN teammatchresults.rn
                    ELSE NULL::bigint
                END) AS first_non_loss,
            min(
                CASE
                    WHEN (teammatchresults.is_clean_sheet = 0) THEN teammatchresults.rn
                    ELSE NULL::bigint
                END) AS first_conceded,
            max(teammatchresults.rn) AS total_matches
           FROM teammatchresults
          GROUP BY teammatchresults.team_id, teammatchresults.team_name
        )
 SELECT team_name AS club,
    COALESCE((first_non_win - 1), total_matches) AS wins,
    COALESCE((first_defeat - 1), total_matches) AS undefeated,
    COALESCE((first_win - 1), total_matches) AS victoryless,
    COALESCE((first_non_loss - 1), total_matches) AS losses,
    COALESCE((first_conceded - 1), total_matches) AS shutouts
   FROM seriesbreakers
  ORDER BY COALESCE((first_non_win - 1), total_matches) DESC NULLS LAST, COALESCE((first_defeat - 1), total_matches) DESC NULLS LAST;

CREATE OR REPLACE VIEW epl.v_tm_specialtalent AS
WITH currentseason AS (
         SELECT 2026 AS season_year
        ), teamstatspermatch AS (
         SELECT ps.team_id,
            ps.match_id,
            ct.coach_id,
            sum(ps.goals) AS goals_in_match,
            sum(ps.assists) AS assists_in_match,
            sum(
                CASE
                    WHEN (ps.position_on_field = 'Sub'::text) THEN ps.goals
                    ELSE 0
                END) AS sub_goals_in_match,
            sum(
                CASE
                    WHEN (ps.position_on_field = 'Sub'::text) THEN ps.assists
                    ELSE 0
                END) AS sub_assists_in_match,
            count(
                CASE
                    WHEN (ps.position_on_field = 'Sub'::text) THEN 1
                    ELSE NULL::integer
                END) AS sub_appearances_in_match
           FROM ((epl.playerstats ps
             JOIN epl.matches m ON ((ps.match_id = m.match_id)))
             JOIN epl.coachteams ct ON (((ps.team_id = ct.team_id) AND (m.match_date >= ct.contract_start) AND ((m.match_date <= ct.contract_end) OR (ct.contract_end IS NULL)))))
          WHERE (m.season = ( SELECT max(matches.season) AS max
                   FROM epl.matches))
          GROUP BY ps.team_id, ps.match_id, ct.coach_id
        ), teamseasonaggregated AS (
         SELECT teamstatspermatch.coach_id,
            teamstatspermatch.team_id,
            count(teamstatspermatch.match_id) AS m,
            sum(teamstatspermatch.goals_in_match) AS gl,
            sum(teamstatspermatch.assists_in_match) AS ga,
            sum(teamstatspermatch.sub_goals_in_match) AS g,
            sum(teamstatspermatch.sub_assists_in_match) AS a,
            sum(teamstatspermatch.sub_appearances_in_match) AS s
           FROM teamstatspermatch
          GROUP BY teamstatspermatch.coach_id, teamstatspermatch.team_id
        )
 SELECT c.coach_name AS coach,
    t.team_name AS team,
    ts.m,
    ts.s,
    ts.g,
    (ts.g + ts.a) AS "Involved in goals"
   FROM ((teamseasonaggregated ts
     JOIN epl.teams t ON ((ts.team_id = t.team_id)))
     JOIN epl.coaches c ON ((ts.coach_id = c.coach_id)))
  ORDER BY ts.g DESC NULLS LAST, ts.s NULLS FIRST;

CREATE OR REPLACE VIEW epl.v_tm_supersubs AS
SELECT players.player_name AS player,
    teams.team_name AS club,
    count(*) AS m,
    sum(playerstats.minutes_played) AS mn,
    sum(playerstats.goals) AS g,
    sum(playerstats.assists) AS a
   FROM (((epl.playerstats
     JOIN epl.players ON ((players.player_id = playerstats.player_id)))
     JOIN epl.teams ON ((teams.team_id = playerstats.team_id)))
     JOIN epl.matches ON ((matches.match_id = playerstats.match_id)))
  WHERE ((playerstats.position_on_field = 'Sub'::text) AND (matches.season = ( SELECT max(matches_1.season) AS max
           FROM epl.matches matches_1)))
  GROUP BY players.player_name, teams.team_name
  ORDER BY (sum(playerstats.goals)) DESC NULLS LAST, (sum(playerstats.assists)) DESC NULLS LAST, (count(*)) NULLS FIRST;

CREATE OR REPLACE VIEW epl.v_tm_tablewithforeignergoals AS
WITH allmatches AS (
         SELECT m.match_id,
            ms.team_id
           FROM (epl.matches m
             JOIN epl.matchstats ms ON ((m.match_id = ms.match_id)))
          WHERE (m.season = ( SELECT max(matches.season) AS max
                   FROM epl.matches))
        ), nationalgoals AS (
         SELECT am.match_id,
            am.team_id,
            COALESCE(sum(
                CASE
                    WHEN ((p.player_national IS NOT NULL) AND (p.player_national <> ALL (ARRAY['England'::text, 'Wales'::text, 'Scotland'::text, 'North Ireland'::text]))) THEN ps.goals
                    ELSE 0
                END), (0)::bigint) AS english_goals
           FROM ((allmatches am
             LEFT JOIN epl.playerstats ps ON (((am.match_id = ps.match_id) AND (am.team_id = ps.team_id))))
             LEFT JOIN epl.players p ON ((ps.player_id = p.player_id)))
          GROUP BY am.match_id, am.team_id
        ), teamstats AS (
         SELECT t.team_id,
            t.team_name,
            count(ng1.match_id) AS matches,
            sum(
                CASE
                    WHEN (ng1.english_goals > ng2.english_goals) THEN 1
                    ELSE 0
                END) AS wins,
            sum(
                CASE
                    WHEN (ng1.english_goals = ng2.english_goals) THEN 1
                    ELSE 0
                END) AS draws,
            sum(
                CASE
                    WHEN (ng1.english_goals < ng2.english_goals) THEN 1
                    ELSE 0
                END) AS losses,
            sum(ng1.english_goals) AS goals_for,
            sum(ng2.english_goals) AS goals_against,
            sum(
                CASE
                    WHEN (ng1.english_goals > ng2.english_goals) THEN 3
                    WHEN (ng1.english_goals = ng2.english_goals) THEN 1
                    ELSE 0
                END) AS points
           FROM ((epl.teams t
             LEFT JOIN nationalgoals ng1 ON ((t.team_id = ng1.team_id)))
             LEFT JOIN nationalgoals ng2 ON (((ng1.match_id = ng2.match_id) AND (ng1.team_id <> ng2.team_id))))
          GROUP BY t.team_id, t.team_name
        ), headtoheadnationalgoals AS (
         SELECT ng1.team_id,
            sum(ng1.english_goals) AS h2h_national_goals
           FROM (((nationalgoals ng1
             JOIN nationalgoals ng2 ON (((ng1.match_id = ng2.match_id) AND (ng1.team_id <> ng2.team_id))))
             JOIN teamstats ts1 ON ((ng1.team_id = ts1.team_id)))
             JOIN teamstats ts2 ON ((ng2.team_id = ts2.team_id)))
          WHERE (ts1.points = ts2.points)
          GROUP BY ng1.team_id
        )
 SELECT ts.team_name,
    ts.matches,
    ts.wins,
    ts.draws,
    ts.losses,
    ((ts.goals_for || ':'::text) || ts.goals_against) AS goals,
    ts.points
   FROM (teamstats ts
     LEFT JOIN headtoheadnationalgoals h2h ON ((ts.team_id = h2h.team_id)))
  WHERE ((ts.goals_for IS NOT NULL) AND (ts.goals_against IS NOT NULL))
  ORDER BY ts.points DESC NULLS LAST, COALESCE(h2h.h2h_national_goals, (0)::numeric) DESC NULLS LAST, ts.wins DESC NULLS LAST, (ts.goals_for - ts.goals_against) DESC NULLS LAST, ts.goals_for DESC NULLS LAST;

CREATE OR REPLACE VIEW epl.v_tm_tablewithnationalgoals AS
WITH allmatches AS (
         SELECT m.match_id,
            ms.team_id
           FROM (epl.matches m
             JOIN epl.matchstats ms ON ((m.match_id = ms.match_id)))
          WHERE (m.season = ( SELECT max(matches.season) AS max
                   FROM epl.matches))
        ), nationalgoals AS (
         SELECT am.match_id,
            am.team_id,
            COALESCE(sum(
                CASE
                    WHEN ((p.player_national = ANY (ARRAY['England'::text, 'Wales'::text, 'Scotland'::text, 'North Ireland'::text])) OR (p.player_national IS NULL)) THEN ps.goals
                    ELSE 0
                END), (0)::bigint) AS english_goals
           FROM ((allmatches am
             LEFT JOIN epl.playerstats ps ON (((am.match_id = ps.match_id) AND (am.team_id = ps.team_id))))
             LEFT JOIN epl.players p ON ((ps.player_id = p.player_id)))
          GROUP BY am.match_id, am.team_id
        ), teamstats AS (
         SELECT t.team_id,
            t.team_name,
            count(ng1.match_id) AS matches,
            sum(
                CASE
                    WHEN (ng1.english_goals > ng2.english_goals) THEN 1
                    ELSE 0
                END) AS wins,
            sum(
                CASE
                    WHEN (ng1.english_goals = ng2.english_goals) THEN 1
                    ELSE 0
                END) AS draws,
            sum(
                CASE
                    WHEN (ng1.english_goals < ng2.english_goals) THEN 1
                    ELSE 0
                END) AS losses,
            sum(ng1.english_goals) AS goals_for,
            sum(ng2.english_goals) AS goals_against,
            sum(
                CASE
                    WHEN (ng1.english_goals > ng2.english_goals) THEN 3
                    WHEN (ng1.english_goals = ng2.english_goals) THEN 1
                    ELSE 0
                END) AS points
           FROM ((epl.teams t
             LEFT JOIN nationalgoals ng1 ON ((t.team_id = ng1.team_id)))
             LEFT JOIN nationalgoals ng2 ON (((ng1.match_id = ng2.match_id) AND (ng1.team_id <> ng2.team_id))))
          GROUP BY t.team_id, t.team_name
        ), headtoheadnationalgoals AS (
         SELECT ng1.team_id,
            sum(ng1.english_goals) AS h2h_national_goals
           FROM (((nationalgoals ng1
             JOIN nationalgoals ng2 ON (((ng1.match_id = ng2.match_id) AND (ng1.team_id <> ng2.team_id))))
             JOIN teamstats ts1 ON ((ng1.team_id = ts1.team_id)))
             JOIN teamstats ts2 ON ((ng2.team_id = ts2.team_id)))
          WHERE (ts1.points = ts2.points)
          GROUP BY ng1.team_id
        )
 SELECT ts.team_name,
    ts.matches,
    ts.wins,
    ts.draws,
    ts.losses,
    ((ts.goals_for || ':'::text) || ts.goals_against) AS goals,
    ts.points
   FROM (teamstats ts
     LEFT JOIN headtoheadnationalgoals h2h ON ((ts.team_id = h2h.team_id)))
  WHERE ((ts.goals_for IS NOT NULL) AND (ts.goals_against IS NOT NULL))
  ORDER BY ts.points DESC NULLS LAST, COALESCE(h2h.h2h_national_goals, (0)::numeric) DESC NULLS LAST, ts.wins DESC NULLS LAST, (ts.goals_for - ts.goals_against) DESC NULLS LAST, ts.goals_for DESC NULLS LAST;

CREATE OR REPLACE VIEW epl.v_tm_toptrios AS
WITH playergoalsbyteam AS (
         SELECT ps.team_id,
            ps.player_id,
            p.player_name,
            sum(ps.goals) AS total_goals_for_team
           FROM ((epl.playerstats ps
             JOIN epl.matches USING (match_id))
             JOIN epl.players p ON ((ps.player_id = p.player_id)))
          WHERE ((ps.goals > 0) AND (matches.season = ( SELECT max(matches_1.season) AS max
                   FROM epl.matches matches_1)))
          GROUP BY ps.team_id, ps.player_id, p.player_name
        ), rankedplayers AS (
         SELECT pgbt.team_id,
            pgbt.player_id,
            pgbt.player_name,
            pgbt.total_goals_for_team,
            row_number() OVER (PARTITION BY pgbt.team_id ORDER BY pgbt.total_goals_for_team DESC NULLS LAST) AS rn
           FROM playergoalsbyteam pgbt
        ), toptwoscorers AS (
         SELECT rankedplayers.team_id,
            rankedplayers.player_id,
            rankedplayers.player_name,
            rankedplayers.total_goals_for_team
           FROM rankedplayers
          WHERE (rankedplayers.rn <= 3)
        )
 SELECT t.team_name AS "Club",
    string_agg((((tts.player_name || ' ('::text) || tts.total_goals_for_team) || ' голов)'::text), ', '::text) AS "Trio / Goals",
    sum(tts.total_goals_for_team) AS "Trio goals"
   FROM (toptwoscorers tts
     JOIN epl.teams t ON ((tts.team_id = t.team_id)))
  GROUP BY t.team_name
  ORDER BY (sum(tts.total_goals_for_team)) DESC NULLS LAST;

CREATE OR REPLACE VIEW epl.v_tm_winninggoals AS
WITH finalscores AS (
         SELECT ms1.match_id,
            ms1.team_id AS winning_team,
            ms1.goals AS winning_score,
            ms2.team_id AS losing_team,
            ms2.goals AS losing_score
           FROM (epl.matchstats ms1
             JOIN epl.matchstats ms2 ON (((ms1.match_id = ms2.match_id) AND (ms1.team_id <> ms2.team_id))))
          WHERE (ms1.goals > ms2.goals)
        ), goalswithsequence AS (
         SELECT pa.match_id,
            pa.player_id,
            pa.team_id,
            pa.action_details,
            row_number() OVER (PARTITION BY pa.match_id, pa.team_id ORDER BY pa.action_minute, pa.action_id) AS goal_sequence_in_match
           FROM (epl.playeractions pa
             JOIN epl.matches m ON ((pa.match_id = m.match_id)))
          WHERE ((pa.action_type = 'Goal'::text) AND (m.season = ( SELECT max(matches.season) AS max
                   FROM epl.matches)))
        ), winninggoalsmarked AS (
         SELECT gws.match_id,
            gws.player_id,
            gws.team_id,
                CASE
                    WHEN ((fs.winning_team = gws.team_id) AND (gws.goal_sequence_in_match = (fs.losing_score + 1)) AND ((gws.action_details !~~ 'Own%'::text) OR (gws.action_details IS NULL))) THEN 1
                    ELSE 0
                END AS is_winning_goal
           FROM (goalswithsequence gws
             JOIN finalscores fs ON ((gws.match_id = fs.match_id)))
        ), playertotalgoals AS (
         SELECT ps.player_id,
            ps.team_id,
            sum(ps.goals) AS total_goals_sum
           FROM (epl.playerstats ps
             JOIN epl.matches m ON ((ps.match_id = m.match_id)))
          WHERE (m.season = ( SELECT max(matches.season) AS max
                   FROM epl.matches))
          GROUP BY ps.player_id, ps.team_id
        )
 SELECT p.player_name AS player,
    t.team_name AS club,
    COALESCE(ptg.total_goals_sum, (0)::bigint) AS "Goals",
    sum(COALESCE(wgm.is_winning_goal, 0)) AS "Winning goals"
   FROM (((epl.players p
     JOIN playertotalgoals ptg ON ((p.player_id = ptg.player_id)))
     JOIN epl.teams t ON ((ptg.team_id = t.team_id)))
     LEFT JOIN winninggoalsmarked wgm ON (((ptg.player_id = wgm.player_id) AND (ptg.team_id = wgm.team_id))))
  GROUP BY p.player_id, p.player_name, t.team_id, t.team_name, ptg.total_goals_sum
 HAVING (sum(wgm.is_winning_goal) > 0)
  ORDER BY (sum(COALESCE(wgm.is_winning_goal, 0))) DESC NULLS LAST, COALESCE(ptg.total_goals_sum, (0)::bigint) DESC NULLS LAST;

