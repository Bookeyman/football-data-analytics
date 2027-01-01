-- FDAP Data Quality Audit
-- Read-only diagnostic query for Supabase/PostgreSQL.
-- One output row = one finding. No data or schema changes are made.

WITH
findings AS (
  -- Impossible player passing values
  SELECT 'EPL'::text league,'accurate_passes_gt_total'::text check_name,'ERROR'::text severity,
         ps.player_stat_id::text issue_id,
         jsonb_build_object('player_stat_id',ps.player_stat_id,'match_id',m.match_id,'match_name',m.match_name,
           'match_date',m.match_date,'player_name',p.player_name,'passes_accurate',ps.passes_accurate,
           'passes_total',ps.passes_total) detail
  FROM epl.playerstats ps JOIN epl.matches m USING(match_id) JOIN epl.players p USING(player_id)
  WHERE ps.passes_accurate>ps.passes_total
  UNION ALL
  SELECT 'RPL','accurate_passes_gt_total','ERROR',ps.player_stat_id::text,
         jsonb_build_object('player_stat_id',ps.player_stat_id,'match_id',m.match_id,'match_name',m.match_name,
           'match_date',m.match_date,'player_name',p.player_name,'passes_accurate',ps.passes_accurate,
           'passes_total',ps.passes_total)
  FROM rpl.playerstats ps JOIN rpl.matches m USING(match_id) JOIN rpl.players p USING(player_id)
  WHERE ps.passes_accurate>ps.passes_total

  UNION ALL
  SELECT 'EPL','opp_accurate_passes_gt_total','ERROR',ps.player_stat_id::text,
         jsonb_build_object('player_stat_id',ps.player_stat_id,'match_id',m.match_id,'match_name',m.match_name,
           'match_date',m.match_date,'player_name',p.player_name,'accurate',ps.passes_in_opp_accurate,
           'total',ps.passes_in_opp_total)
  FROM epl.playerstats ps JOIN epl.matches m USING(match_id) JOIN epl.players p USING(player_id)
  WHERE ps.passes_in_opp_accurate>ps.passes_in_opp_total
  UNION ALL
  SELECT 'RPL','opp_accurate_passes_gt_total','ERROR',ps.player_stat_id::text,
         jsonb_build_object('player_stat_id',ps.player_stat_id,'match_id',m.match_id,'match_name',m.match_name,
           'match_date',m.match_date,'player_name',p.player_name,'accurate',ps.passes_in_opp_accurate,
           'total',ps.passes_in_opp_total)
  FROM rpl.playerstats ps JOIN rpl.matches m USING(match_id) JOIN rpl.players p USING(player_id)
  WHERE ps.passes_in_opp_accurate>ps.passes_in_opp_total

  UNION ALL
  SELECT 'EPL','own_accurate_passes_gt_total','ERROR',ps.player_stat_id::text,
         jsonb_build_object('player_stat_id',ps.player_stat_id,'match_id',m.match_id,'match_name',m.match_name,
           'match_date',m.match_date,'player_name',p.player_name,'accurate',ps.passes_in_own_accurate,
           'total',ps.passes_in_own_total)
  FROM epl.playerstats ps JOIN epl.matches m USING(match_id) JOIN epl.players p USING(player_id)
  WHERE ps.passes_in_own_accurate>ps.passes_in_own_total
  UNION ALL
  SELECT 'RPL','own_accurate_passes_gt_total','ERROR',ps.player_stat_id::text,
         jsonb_build_object('player_stat_id',ps.player_stat_id,'match_id',m.match_id,'match_name',m.match_name,
           'match_date',m.match_date,'player_name',p.player_name,'accurate',ps.passes_in_own_accurate,
           'total',ps.passes_in_own_total)
  FROM rpl.playerstats ps JOIN rpl.matches m USING(match_id) JOIN rpl.players p USING(player_id)
  WHERE ps.passes_in_own_accurate>ps.passes_in_own_total

  UNION ALL
  SELECT 'EPL','successful_dribbles_gt_attempts','ERROR',ps.player_stat_id::text,
         jsonb_build_object('player_stat_id',ps.player_stat_id,'match_id',m.match_id,'match_name',m.match_name,
           'match_date',m.match_date,'player_name',p.player_name,'successful',ps.dribble_succ,'attempts',ps.dribble_att)
  FROM epl.playerstats ps JOIN epl.matches m USING(match_id) JOIN epl.players p USING(player_id)
  WHERE ps.dribble_succ>ps.dribble_att
  UNION ALL
  SELECT 'RPL','successful_dribbles_gt_attempts','ERROR',ps.player_stat_id::text,
         jsonb_build_object('player_stat_id',ps.player_stat_id,'match_id',m.match_id,'match_name',m.match_name,
           'match_date',m.match_date,'player_name',p.player_name,'successful',ps.dribble_succ,'attempts',ps.dribble_att)
  FROM rpl.playerstats ps JOIN rpl.matches m USING(match_id) JOIN rpl.players p USING(player_id)
  WHERE ps.dribble_succ>ps.dribble_att

  UNION ALL
  SELECT 'EPL','invalid_rating_or_negative_core_stats','ERROR',ps.player_stat_id::text,
         jsonb_build_object('player_stat_id',ps.player_stat_id,'match_name',m.match_name,'match_date',m.match_date,
           'player_name',p.player_name,'rating',ps.rating,'minutes_played',ps.minutes_played,
           'goals',ps.goals,'assists',ps.assists)
  FROM epl.playerstats ps JOIN epl.matches m USING(match_id) JOIN epl.players p USING(player_id)
  WHERE ps.rating<0 OR ps.rating>10 OR ps.minutes_played<0 OR ps.goals<0 OR ps.assists<0
  UNION ALL
  SELECT 'RPL','invalid_rating_or_negative_core_stats','ERROR',ps.player_stat_id::text,
         jsonb_build_object('player_stat_id',ps.player_stat_id,'match_name',m.match_name,'match_date',m.match_date,
           'player_name',p.player_name,'rating',ps.rating,'minutes_played',ps.minutes_played,
           'goals',ps.goals,'assists',ps.assists)
  FROM rpl.playerstats ps JOIN rpl.matches m USING(match_id) JOIN rpl.players p USING(player_id)
  WHERE ps.rating<0 OR ps.rating>10 OR ps.minutes_played<0 OR ps.goals<0 OR ps.assists<0

  -- Impossible team-level match statistics
  UNION ALL
  SELECT 'EPL','matchstats_accurate_passes_gt_total','ERROR',ms.match_stats_id::text,
         jsonb_build_object('match_stats_id',ms.match_stats_id,'match_id',m.match_id,'match_name',m.match_name,
           'match_date',m.match_date,'team_name',t.team_name,'accurate_passes',ms.accurate_passes,'passes',ms.passes)
  FROM epl.matchstats ms JOIN epl.matches m USING(match_id) JOIN epl.teams t USING(team_id)
  WHERE ms.accurate_passes>ms.passes
  UNION ALL
  SELECT 'RPL','matchstats_accurate_passes_gt_total','ERROR',ms.match_stats_id::text,
         jsonb_build_object('match_stats_id',ms.match_stats_id,'match_id',m.match_id,'match_name',m.match_name,
           'match_date',m.match_date,'team_name',t.team_name,'accurate_passes',ms.accurate_passes,'passes',ms.passes)
  FROM rpl.matchstats ms JOIN rpl.matches m USING(match_id) JOIN rpl.teams t USING(team_id)
  WHERE ms.accurate_passes>ms.passes

  UNION ALL
  SELECT 'EPL','matchstats_shots_on_target_gt_shots','ERROR',ms.match_stats_id::text,
         jsonb_build_object('match_stats_id',ms.match_stats_id,'match_id',m.match_id,'match_name',m.match_name,
           'match_date',m.match_date,'team_name',t.team_name,'shots_on_target',ms.shots_on_target,'shots',ms.shots)
  FROM epl.matchstats ms JOIN epl.matches m USING(match_id) JOIN epl.teams t USING(team_id)
  WHERE ms.shots_on_target>ms.shots
  UNION ALL
  SELECT 'RPL','matchstats_shots_on_target_gt_shots','ERROR',ms.match_stats_id::text,
         jsonb_build_object('match_stats_id',ms.match_stats_id,'match_id',m.match_id,'match_name',m.match_name,
           'match_date',m.match_date,'team_name',t.team_name,'shots_on_target',ms.shots_on_target,'shots',ms.shots)
  FROM rpl.matchstats ms JOIN rpl.matches m USING(match_id) JOIN rpl.teams t USING(team_id)
  WHERE ms.shots_on_target>ms.shots

  UNION ALL
  SELECT 'EPL','match_possession_sum_outside_tolerance','WARNING',m.match_id::text,
         jsonb_build_object('match_id',m.match_id,'match_name',m.match_name,'match_date',m.match_date,
           'teams',string_agg(t.team_name,' / ' ORDER BY t.team_name),'possession_sum',sum(ms.possession))
  FROM epl.matchstats ms JOIN epl.matches m USING(match_id) JOIN epl.teams t USING(team_id)
  GROUP BY m.match_id,m.match_name,m.match_date
  HAVING count(*)=2 AND (sum(ms.possession)<98 OR sum(ms.possession)>102)
  UNION ALL
  SELECT 'RPL','match_possession_sum_outside_tolerance','WARNING',m.match_id::text,
         jsonb_build_object('match_id',m.match_id,'match_name',m.match_name,'match_date',m.match_date,
           'teams',string_agg(t.team_name,' / ' ORDER BY t.team_name),'possession_sum',sum(ms.possession))
  FROM rpl.matchstats ms JOIN rpl.matches m USING(match_id) JOIN rpl.teams t USING(team_id)
  GROUP BY m.match_id,m.match_name,m.match_date
  HAVING count(*)=2 AND (sum(ms.possession)<98 OR sum(ms.possession)>102)

  -- Duplicates
  UNION ALL
  SELECT 'EPL','duplicate_playerstats_match_player','ERROR',d.match_id::text||':'||d.player_id::text,
         jsonb_build_object('match_id',d.match_id,'match_name',m.match_name,'match_date',m.match_date,
           'player_id',d.player_id,'player_name',p.player_name,'player_stat_ids',d.ids,'row_count',d.n)
  FROM (SELECT match_id,player_id,array_agg(player_stat_id ORDER BY player_stat_id) ids,count(*) n
        FROM epl.playerstats GROUP BY match_id,player_id HAVING count(*)>1) d
  JOIN epl.matches m USING(match_id) JOIN epl.players p USING(player_id)
  UNION ALL
  SELECT 'RPL','duplicate_playerstats_match_player','ERROR',d.match_id::text||':'||d.player_id::text,
         jsonb_build_object('match_id',d.match_id,'match_name',m.match_name,'match_date',m.match_date,
           'player_id',d.player_id,'player_name',p.player_name,'player_stat_ids',d.ids,'row_count',d.n)
  FROM (SELECT match_id,player_id,array_agg(player_stat_id ORDER BY player_stat_id) ids,count(*) n
        FROM rpl.playerstats GROUP BY match_id,player_id HAVING count(*)>1) d
  JOIN rpl.matches m USING(match_id) JOIN rpl.players p USING(player_id)

  UNION ALL
  SELECT 'EPL','duplicate_xglab_player_stat_id','ERROR',d.player_stat_id::text,
         jsonb_build_object('player_stat_id',d.player_stat_id,'xglab_ids',d.ids,'row_count',d.n,
           'player_name',p.player_name,'match_name',m.match_name,'match_date',m.match_date)
  FROM (SELECT player_stat_id,array_agg(xglab_id ORDER BY xglab_id) ids,count(*) n
        FROM epl.xglab WHERE player_stat_id IS NOT NULL GROUP BY player_stat_id HAVING count(*)>1) d
  LEFT JOIN epl.playerstats ps USING(player_stat_id) LEFT JOIN epl.players p USING(player_id)
  LEFT JOIN epl.matches m USING(match_id)
  UNION ALL
  SELECT 'RPL','duplicate_xglab_player_stat_id','ERROR',d.player_stat_id::text,
         jsonb_build_object('player_stat_id',d.player_stat_id,'xglab_ids',d.ids,'row_count',d.n,
           'player_name',p.player_name,'match_name',m.match_name,'match_date',m.match_date)
  FROM (SELECT player_stat_id,array_agg(xglab_id ORDER BY xglab_id) ids,count(*) n
        FROM rpl.xglab WHERE player_stat_id IS NOT NULL GROUP BY player_stat_id HAVING count(*)>1) d
  LEFT JOIN rpl.playerstats ps USING(player_stat_id) LEFT JOIN rpl.players p USING(player_id)
  LEFT JOIN rpl.matches m USING(match_id)

  -- Current player/team contract consistency
  UNION ALL
  SELECT 'EPL','playerstats_without_active_contract','WARNING',ps.player_stat_id::text,
         jsonb_build_object('player_stat_id',ps.player_stat_id,'match_id',m.match_id,'match_name',m.match_name,
           'match_date',m.match_date,'player_name',p.player_name,'team_name',t.team_name)
  FROM epl.playerstats ps JOIN epl.matches m USING(match_id) JOIN epl.players p USING(player_id)
  JOIN epl.teams t ON t.team_id=ps.team_id
  WHERE NOT EXISTS (SELECT 1 FROM epl.playerteams pt WHERE pt.player_id=ps.player_id AND pt.team_id=ps.team_id
    AND pt.contract_start<=m.match_date AND (pt.contract_end IS NULL OR pt.contract_end>=m.match_date))
  UNION ALL
  SELECT 'RPL','playerstats_without_active_contract','WARNING',ps.player_stat_id::text,
         jsonb_build_object('player_stat_id',ps.player_stat_id,'match_id',m.match_id,'match_name',m.match_name,
           'match_date',m.match_date,'player_name',p.player_name,'team_name',t.team_name)
  FROM rpl.playerstats ps JOIN rpl.matches m USING(match_id) JOIN rpl.players p USING(player_id)
  JOIN rpl.teams t ON t.team_id=ps.team_id
  WHERE NOT EXISTS (SELECT 1 FROM rpl.playerteams pt WHERE pt.player_id=ps.player_id AND pt.team_id=ps.team_id
    AND pt.contract_start<=m.match_date AND (pt.contract_end IS NULL OR pt.contract_end>=m.match_date))

  -- Informational: xGLab coverage is not treated as an error (especially for RPL while IDs are being filled).
  UNION ALL
  SELECT 'EPL','playerstats_without_xglab','INFO',m.season::text,
         jsonb_build_object('season',m.season,'playerstats_rows',count(*),
           'rows_without_xglab',count(*) FILTER (WHERE x.player_stat_id IS NULL))
  FROM epl.playerstats ps JOIN epl.matches m USING(match_id)
  LEFT JOIN (SELECT DISTINCT player_stat_id FROM epl.xglab) x USING(player_stat_id)
  GROUP BY m.season HAVING count(*) FILTER (WHERE x.player_stat_id IS NULL)>0
  UNION ALL
  SELECT 'RPL','playerstats_without_xglab','INFO',m.season::text,
         jsonb_build_object('season',m.season,'playerstats_rows',count(*),
           'rows_without_xglab',count(*) FILTER (WHERE x.player_stat_id IS NULL))
  FROM rpl.playerstats ps JOIN rpl.matches m USING(match_id)
  LEFT JOIN (SELECT DISTINCT player_stat_id FROM rpl.xglab) x USING(player_stat_id)
  GROUP BY m.season HAVING count(*) FILTER (WHERE x.player_stat_id IS NULL)>0
  UNION ALL
  SELECT 'RPL','teams_without_xglab_team_id','INFO',t.team_id::text,
         jsonb_build_object('team_id',t.team_id,'team_name',t.team_name,'sofascore_team_id',t.sofascore_team_id)
  FROM rpl.teams t WHERE t.xglab_team_id IS NULL
  UNION ALL
  SELECT 'EPL','playerstats_null_ratings','INFO','all',
         jsonb_build_object('rows_with_null_rating',count(*))
  FROM epl.playerstats WHERE rating IS NULL HAVING count(*)>0
  UNION ALL
  SELECT 'RPL','playerstats_null_ratings','INFO','all',
         jsonb_build_object('rows_with_null_rating',count(*))
  FROM rpl.playerstats WHERE rating IS NULL HAVING count(*)>0
),
warning_rows AS (
  SELECT 'EPL'::text league,w.warning_id,w.row_id,w.message,w.created_at,
         COALESCE(ps.player_id,(regexp_match(w.message,'player ([0-9]+) team ([0-9]+)'))[1]::bigint) player_id,
         COALESCE(ps.team_id,(regexp_match(w.message,'player ([0-9]+) team ([0-9]+)'))[2]::bigint) team_id,
         COALESCE(m.match_date,am.match_date) match_date
  FROM epl.data_warnings w
  LEFT JOIN epl.playerstats ps ON ps.player_stat_id=w.row_id AND w.row_id>0
  LEFT JOIN epl.matches m ON m.match_id=ps.match_id
  LEFT JOIN LATERAL (
    SELECT m2.match_date FROM epl.audit_log a
    JOIN epl.matches m2 ON m2.match_id=(a.new_values->>'match_id')::bigint
    WHERE w.row_id=-1 AND a.table_name='PlayerStats' AND a.operation='INSERT'
      AND (a.new_values->>'player_id')::bigint=(regexp_match(w.message,'player ([0-9]+) team ([0-9]+)'))[1]::bigint
      AND (a.new_values->>'team_id')::bigint=(regexp_match(w.message,'player ([0-9]+) team ([0-9]+)'))[2]::bigint
      AND abs(extract(epoch FROM (a.changed_at-w.created_at)))<1
    ORDER BY abs(extract(epoch FROM (a.changed_at-w.created_at))) LIMIT 1
  ) am ON true
  UNION ALL
  SELECT 'RPL',w.warning_id,w.row_id,w.message,w.created_at,
         COALESCE(ps.player_id,(regexp_match(w.message,'player ([0-9]+) team ([0-9]+)'))[1]::bigint),
         COALESCE(ps.team_id,(regexp_match(w.message,'player ([0-9]+) team ([0-9]+)'))[2]::bigint),
         COALESCE(m.match_date,am.match_date)
  FROM rpl.data_warnings w
  LEFT JOIN rpl.playerstats ps ON ps.player_stat_id=w.row_id AND w.row_id>0
  LEFT JOIN rpl.matches m ON m.match_id=ps.match_id
  LEFT JOIN LATERAL (
    SELECT m2.match_date FROM rpl.audit_log a
    JOIN rpl.matches m2 ON m2.match_id=(a.new_values->>'match_id')::bigint
    WHERE w.row_id=-1 AND a.table_name='PlayerStats' AND a.operation='INSERT'
      AND (a.new_values->>'player_id')::bigint=(regexp_match(w.message,'player ([0-9]+) team ([0-9]+)'))[1]::bigint
      AND (a.new_values->>'team_id')::bigint=(regexp_match(w.message,'player ([0-9]+) team ([0-9]+)'))[2]::bigint
      AND abs(extract(epoch FROM (a.changed_at-w.created_at)))<1
    ORDER BY abs(extract(epoch FROM (a.changed_at-w.created_at))) LIMIT 1
  ) am ON true
),
warning_status AS (
  SELECT wr.league,
    CASE
      WHEN wr.player_id IS NULL OR wr.team_id IS NULL OR wr.match_date IS NULL THEN 'data_warning_status_unknown'
      WHEN (wr.league='EPL' AND EXISTS (SELECT 1 FROM epl.playerteams pt WHERE pt.player_id=wr.player_id
        AND pt.team_id=wr.team_id AND pt.contract_start<=wr.match_date
        AND (pt.contract_end IS NULL OR pt.contract_end>=wr.match_date)))
        OR (wr.league='RPL' AND EXISTS (SELECT 1 FROM rpl.playerteams pt WHERE pt.player_id=wr.player_id
        AND pt.team_id=wr.team_id AND pt.contract_start<=wr.match_date
        AND (pt.contract_end IS NULL OR pt.contract_end>=wr.match_date)))
      THEN 'data_warning_resolved' ELSE 'data_warning_active' END check_name,
    CASE
      WHEN wr.player_id IS NULL OR wr.team_id IS NULL OR wr.match_date IS NULL THEN 'INFO'
      WHEN (wr.league='EPL' AND EXISTS (SELECT 1 FROM epl.playerteams pt WHERE pt.player_id=wr.player_id
        AND pt.team_id=wr.team_id AND pt.contract_start<=wr.match_date
        AND (pt.contract_end IS NULL OR pt.contract_end>=wr.match_date)))
        OR (wr.league='RPL' AND EXISTS (SELECT 1 FROM rpl.playerteams pt WHERE pt.player_id=wr.player_id
        AND pt.team_id=wr.team_id AND pt.contract_start<=wr.match_date
        AND (pt.contract_end IS NULL OR pt.contract_end>=wr.match_date)))
      THEN 'INFO' ELSE 'WARNING' END severity,
    wr.warning_id::text issue_id,
    jsonb_build_object('warning_id',wr.warning_id,'row_id',wr.row_id,'message',wr.message,
      'created_at',wr.created_at,'player_id',wr.player_id,'team_id',wr.team_id,'match_date',wr.match_date,
      'current_status',CASE
        WHEN wr.player_id IS NULL OR wr.team_id IS NULL OR wr.match_date IS NULL THEN 'UNKNOWN'
        WHEN (wr.league='EPL' AND EXISTS (SELECT 1 FROM epl.playerteams pt WHERE pt.player_id=wr.player_id
          AND pt.team_id=wr.team_id AND pt.contract_start<=wr.match_date
          AND (pt.contract_end IS NULL OR pt.contract_end>=wr.match_date)))
          OR (wr.league='RPL' AND EXISTS (SELECT 1 FROM rpl.playerteams pt WHERE pt.player_id=wr.player_id
          AND pt.team_id=wr.team_id AND pt.contract_start<=wr.match_date
          AND (pt.contract_end IS NULL OR pt.contract_end>=wr.match_date)))
        THEN 'RESOLVED' ELSE 'ACTIVE' END) detail
  FROM warning_rows wr
)

,current_findings AS (
  SELECT league, check_name, severity, issue_id, detail FROM findings
  UNION ALL SELECT league, check_name, severity, issue_id, detail FROM warning_status
),
legacy_epl AS (
  UPDATE epl.data_warnings w
  SET check_name='playerstats_without_active_contract',severity='WARNING',
      status=ws.detail->>'current_status',details=ws.detail,
      resolved_at=CASE WHEN ws.detail->>'current_status'='RESOLVED' THEN now() ELSE NULL END,last_seen_at=now()
  FROM warning_status ws
  WHERE ws.league='EPL' AND ws.check_name IN ('data_warning_resolved','data_warning_active','data_warning_status_unknown')
    AND w.warning_id=(ws.detail->>'warning_id')::bigint AND w.source='TRIGGER'
  RETURNING w.warning_id
),
legacy_rpl AS (
  UPDATE rpl.data_warnings w
  SET check_name='playerstats_without_active_contract',severity='WARNING',
      status=ws.detail->>'current_status',details=ws.detail,
      resolved_at=CASE WHEN ws.detail->>'current_status'='RESOLVED' THEN now() ELSE NULL END,last_seen_at=now()
  FROM warning_status ws
  WHERE ws.league='RPL' AND ws.check_name IN ('data_warning_resolved','data_warning_active','data_warning_status_unknown')
    AND w.warning_id=(ws.detail->>'warning_id')::bigint AND w.source='TRIGGER'
  RETURNING w.warning_id
),
upsert_epl AS (
  INSERT INTO epl.data_warnings
    (table_name,row_id,message,source,check_name,severity,status,fingerprint,details,last_seen_at,resolved_at)
  SELECT
    CASE
      WHEN check_name IN ('accurate_passes_gt_total','opp_accurate_passes_gt_total','own_accurate_passes_gt_total',
        'successful_dribbles_gt_attempts','invalid_rating_or_negative_core_stats',
        'duplicate_playerstats_match_player','playerstats_without_active_contract') THEN 'PlayerStats'
      WHEN check_name IN ('matchstats_accurate_passes_gt_total','matchstats_shots_on_target_gt_shots') THEN 'MatchStats'
      WHEN check_name='duplicate_xglab_player_stat_id' THEN 'xGLab'
      WHEN check_name='match_possession_sum_outside_tolerance' THEN 'Matches' ELSE 'Data' END,
    COALESCE(NULLIF(detail->>'player_stat_id','')::bigint,NULLIF(detail->>'match_stats_id','')::bigint,
      CASE WHEN check_name='match_possession_sum_outside_tolerance' THEN NULLIF(detail->>'match_id','')::bigint END,
      CASE WHEN check_name='playerstats_without_active_contract' THEN NULLIF(detail->>'row_id','')::bigint END),
    left(check_name || ': ' || detail::text,4000),
    'DATA_QUALITY_AUDIT',check_name,severity,'ACTIVE',check_name || ':' || issue_id,detail,now(),NULL
  FROM current_findings WHERE league='EPL' AND severity IN ('ERROR','WARNING')
  ON CONFLICT (fingerprint) WHERE fingerprint IS NOT NULL DO UPDATE SET
    table_name=excluded.table_name,row_id=excluded.row_id,message=excluded.message,severity=excluded.severity,
    status='ACTIVE',details=excluded.details,last_seen_at=now(),resolved_at=NULL
  RETURNING warning_id
),
upsert_rpl AS (
  INSERT INTO rpl.data_warnings
    (table_name,row_id,message,source,check_name,severity,status,fingerprint,details,last_seen_at,resolved_at)
  SELECT
    CASE
      WHEN check_name IN ('accurate_passes_gt_total','opp_accurate_passes_gt_total','own_accurate_passes_gt_total',
        'successful_dribbles_gt_attempts','invalid_rating_or_negative_core_stats',
        'duplicate_playerstats_match_player','playerstats_without_active_contract') THEN 'PlayerStats'
      WHEN check_name IN ('matchstats_accurate_passes_gt_total','matchstats_shots_on_target_gt_shots') THEN 'MatchStats'
      WHEN check_name='duplicate_xglab_player_stat_id' THEN 'xGLab'
      WHEN check_name='match_possession_sum_outside_tolerance' THEN 'Matches' ELSE 'Data' END,
    COALESCE(NULLIF(detail->>'player_stat_id','')::bigint,NULLIF(detail->>'match_stats_id','')::bigint,
      CASE WHEN check_name='match_possession_sum_outside_tolerance' THEN NULLIF(detail->>'match_id','')::bigint END,
      CASE WHEN check_name='playerstats_without_active_contract' THEN NULLIF(detail->>'row_id','')::bigint END),
    left(check_name || ': ' || detail::text,4000),
    'DATA_QUALITY_AUDIT',check_name,severity,'ACTIVE',check_name || ':' || issue_id,detail,now(),NULL
  FROM current_findings WHERE league='RPL' AND severity IN ('ERROR','WARNING')
  ON CONFLICT (fingerprint) WHERE fingerprint IS NOT NULL DO UPDATE SET
    table_name=excluded.table_name,row_id=excluded.row_id,message=excluded.message,severity=excluded.severity,
    status='ACTIVE',details=excluded.details,last_seen_at=now(),resolved_at=NULL
  RETURNING warning_id
),
stale_epl AS (
  UPDATE epl.data_warnings w SET status='RESOLVED',resolved_at=now(),last_seen_at=now()
  WHERE w.source='DATA_QUALITY_AUDIT' AND w.status='ACTIVE'
    AND NOT EXISTS (SELECT 1 FROM current_findings f WHERE f.league='EPL' AND f.severity IN ('ERROR','WARNING')
      AND f.check_name || ':' || f.issue_id=w.fingerprint)
  RETURNING warning_id
),
stale_rpl AS (
  UPDATE rpl.data_warnings w SET status='RESOLVED',resolved_at=now(),last_seen_at=now()
  WHERE w.source='DATA_QUALITY_AUDIT' AND w.status='ACTIVE'
    AND NOT EXISTS (SELECT 1 FROM current_findings f WHERE f.league='RPL' AND f.severity IN ('ERROR','WARNING')
      AND f.check_name || ':' || f.issue_id=w.fingerprint)
  RETURNING warning_id
)
SELECT
 (SELECT count(*) FROM legacy_epl) epl_legacy_warnings_checked,
 (SELECT count(*) FROM legacy_rpl) rpl_legacy_warnings_checked,
 (SELECT count(*) FROM upsert_epl) epl_active_warnings,
 (SELECT count(*) FROM upsert_rpl) rpl_active_warnings,
 (SELECT count(*) FROM stale_epl) epl_resolved,
 (SELECT count(*) FROM stale_rpl) rpl_resolved;
