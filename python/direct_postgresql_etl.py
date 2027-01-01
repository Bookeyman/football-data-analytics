# -*- coding: utf-8 -*-
# FDAP: PS + MS + xGLab → PostgreSQL (Supabase)
# Среда: Google Colab. Секрет: DATABASE_URL.
# Установка зависимостей: pip install "psycopg[binary]" pandas requests

# @title Единый парсер PS + MS + xGLab → PostgreSQL
import json, re, time, unicodedata
from pathlib import Path
from datetime import datetime, timedelta
import pandas as pd
import requests
import psycopg
from google.colab import userdata

def choose_league():
    while True:
        v = input("Выберите лигу (1 - RPL, 2 - EPL): ").strip()
        if v in ("1", "2"): return {"1":"rpl", "2":"epl"}[v]
        print("Неверный ввод.")

league = SCHEMA = choose_league()
DATABASE_URL = userdata.get("DATABASE_URL")
if not DATABASE_URL: raise RuntimeError("Нет DATABASE_URL в Colab Secrets")

# ETL audit helpers: journal writes use independent short-lived transactions.
RUN_ID = None
ACTIVE_DETAIL_ID = None

def audit_execute(sql, params=()):
    with psycopg.connect(DATABASE_URL) as audit_conn:
        with audit_conn.cursor() as audit_cur:
            audit_cur.execute(sql, params)
            return audit_cur.fetchone() if audit_cur.description else None

def start_etl_run(schema):
    row = audit_execute(
        f'''INSERT INTO "{schema}".etl_runs (etl_name,status,summary)
            VALUES (%s,'RUNNING',%s::jsonb) RETURNING run_id''',
        ("direct_postgresql_etl", json.dumps({
            "schema":schema,"source_files":"SofaScore PS/MS JSON + xGLab API",
            "write_strategy":"replace_by_match"
        },ensure_ascii=False)))
    return row[0]

def start_etl_step(schema, run_id, step_name):
    row = audit_execute(
        f'''INSERT INTO "{schema}".etl_run_details (run_id,step_name,status)
            VALUES (%s,%s,'RUNNING') RETURNING detail_id''',
        (run_id,step_name))
    return row[0]

def finish_etl_step(schema, detail_id, status="SUCCESS", **counts):
    allowed={"rows_read","rows_inserted","rows_updated","rows_deleted",
             "rows_replaced","rows_skipped","error_count","warning_count"}
    values={k:int(v) for k,v in counts.items() if k in allowed}
    assignments=["status=%s","finished_at=now()"]
    params=[status]
    for key,value in values.items():
        assignments.append(f"{key}=%s")
        params.append(value)
    if "error_message" in counts:
        assignments.append("error_message=%s")
        params.append(str(counts["error_message"]))
    assignments.append("details=%s::jsonb")
    params.append(json.dumps({k:v for k,v in counts.items() if k not in allowed and k != "error_message"},
                             ensure_ascii=False,default=str))
    params.append(detail_id)
    audit_execute(
        f'UPDATE "{schema}".etl_run_details SET {", ".join(assignments)} WHERE detail_id=%s',
        tuple(params))

def finish_etl_run(schema, run_id, status, summary=None, error_message=None):
    summary=summary or {}
    audit_execute(
        f'''UPDATE "{schema}".etl_runs
            SET status=%s,finished_at=now(),summary=%s::jsonb,error_message=%s,
                matches_processed=COALESCE((%s::jsonb->>'matches_processed')::integer,0)
            WHERE run_id=%s''',
        (status,json.dumps(summary,ensure_ascii=False,default=str),error_message,
         json.dumps(summary),run_id))

RUN_ID = None
ACTIVE_DETAIL_ID = None

try:
    RUN_ID = start_etl_run(SCHEMA)
    ACTIVE_DETAIL_ID = start_etl_step(SCHEMA,RUN_ID,"prepare_and_parse_sources")
    SEASON_UUID = {"rpl":"0f011bd8-2228-439c-9a55-c6c387ce9b86",
                   "epl":"a9f2a51a-afc2-41f1-ac3a-bb476851257a"}[league]
    HEADERS = {"User-Agent":"Mozilla/5.0", "Referer":"https://xglab.pro/", "Accept":"application/json"}
    FORMATIONS = {line.split()[0]:line.split()[1:] for line in """343 GK RCB CB LCB RWB CM CM LWB RW FW LW
    352 GK RCB CB LCB RWB RCM CDM LCM LWB RFW LFW
    433 GK RB CB CB LB RCM CDM LCM RW FW LW
    442 GK RB CB CB LB RM CM CM LM RFW LFW
    451 GK RB CB CB LB RM RCM CDM LCM LM FW
    532 GK RWB RCB CB LCB LWB RCM CDM LCM RFW LFW
    541 GK RWB RCB CB LCB LWB RM CM CM LM FW
    3142 GK RCB CB LCB CDM RWB CM CM LWB RFW LFW
    3241 GK RCB CB LCB RDM LDM RM CM CM LM FW
    3412 GK RCB CB LCB RWB CM CM LWB CAM RFW LFW
    3421 GK RCB CB LCB RWB CM CM LWB RAM LAM FW
    3511 GK RCB CB LCB RWB RCM CDM LCM LWB CAM FW
    4132 GK RB CB CB LB CDM RAM CAM LAM RFW LFW
    4141 GK RB CB CB LB CDM RM CM CM LM FW
    4222 GK RB CB CB LB RDM LDM RAM LAM RFW LFW
    4231 GK RB CB CB LB RDM LDM RAM CAM LAM FW
    4312 GK RB CB CB LB RCM CDM LCM CAM RFW LFW
    4321 GK RB CB CB LB RCM CDM LCM RAM LAM FW
    4411 GK RB CB CB LB RM CM CM LM CAM FW""".splitlines()}
    assert all(len(v)==11 and v[0]=="GK" for v in FORMATIONS.values())
    
    def normalize_name(name):
        if pd.isna(name): return None
        name = unicodedata.normalize('NFKD', name).encode('ASCII', 'ignore').decode('utf-8')
        return name.strip().casefold()
    
    def parse_value(raw, numeric):
        if numeric is not None: return numeric
        if raw is None: return None
        try: return int(raw)
        except (TypeError, ValueError):
            try: return float(raw)
            except (TypeError, ValueError): return raw
    
    # ============================================================
    # Хелперы для карточек и пенальти из playeractions
    # ============================================================
    def load_playeractions(conn, schema, match_id):
        """Загружает playeractions для матча."""
        with conn.cursor() as cur:
            cur.execute(f"""
                SELECT player_id, team_id, action_type, action_details
                FROM "{schema}".playeractions
                WHERE match_id = %s
            """, (match_id,))
            rows = cur.fetchall()
        return pd.DataFrame(rows, columns=['player_id', 'team_id', 'action_type', 'action_details'])
    
    def build_card_maps(pa_df):
        """
        Возвращает 4 структуры:
        - yellow: set player_id (action_type == 'Yellow card')
        - second_yellow: set player_id (action_type == 'Second yellow')
        - red: set player_id (action_type == 'Red card')
        - penalty_realized: dict player_id -> count (Goal + action_details LIKE 'Pen%')
        """
        if pa_df.empty:
            return set(), set(), set(), {}
        action = pa_df['action_type'].astype(str).str.strip()
        yellow = set(pa_df.loc[action == 'Yellow card', 'player_id'].dropna().astype(int).unique())
        second_yellow = set(pa_df.loc[action == 'Second yellow', 'player_id'].dropna().astype(int).unique())
        red = set(pa_df.loc[action == 'Red card', 'player_id'].dropna().astype(int).unique())
        details = pa_df['action_details'].astype(str).str.strip()
        pen_mask = (action == 'Goal') & (details.str.startswith('Pen', na=False))
        pen_counts = pa_df.loc[pen_mask].groupby('player_id').size().to_dict()
        return yellow, second_yellow, red, pen_counts
    
    def extract_ms_cards(ms_json_path):
        """Возвращает {'yellow_home': ..., 'yellow_away': ..., 'red_home': ..., 'red_away': ...} или None."""
        if not ms_json_path.exists():
            return None
        try:
            with open(ms_json_path, 'r', encoding='utf-8') as f:
                data = json.load(f)
        except Exception:
            return None
        yh = ya = rh = ra = None
        for period in data.get('statistics', []):
            if period.get('period') != 'ALL':
                continue
            for group in period.get('groups', []):
                for item in group.get('statisticsItems', []):
                    name = item.get('name')
                    if name == 'Yellow cards':
                        yh = parse_value(item.get('home'), item.get('homeValue'))
                        ya = parse_value(item.get('away'), item.get('awayValue'))
                    elif name == 'Red cards':
                        rh = parse_value(item.get('home'), item.get('homeValue'))
                        ra = parse_value(item.get('away'), item.get('awayValue'))
            break
        return {
            'yellow_home': yh or 0,
            'yellow_away': ya or 0,
            'red_home': rh or 0,
            'red_away': ra or 0,
        }
    
    
    column_mapping = {
        'goals':'goals','goalAssist':'assists','totalClearance':'clearances',
        'ballRecovery':'recovery','outfielderBlock':'blocked_shots','interceptionWon':'interceptions',
        'totalTackle':'total_tackles','wonTackle':'tackles_won','challengeLost':'dribbled_past',
        'duelLost':'ground_duels','duelWon':'ground_duels_won','aerialLost':'aerial_duels',
        'aerialWon':'aerial_duels_won','possessionLostCtrl':'possession_lost','fouls':'fouls',
        'wasFouled':'was_fouled','touches':'touches','unsuccessfulTouch':'touches_unsuc',
        'totalPass':'passes_total','accuratePass':'passes_accurate',
        'totalOppositionHalfPasses':'passes_in_opp_total',
        'accurateOppositionHalfPasses':'passes_in_opp_accurate',
        'totalOwnHalfPasses':'passes_in_own_total',
        'accurateOwnHalfPasses':'passes_in_own_accurate',
        'keyPass':'key_passes','totalCross':'crosses_total','accurateCross':'crosses_accurate',
        'totalLongBalls':'long_balls_total','accurateLongBalls':'long_balls_accurate',
        'onTargetScoringAttempt':'shots_on_target','shotOffTarget':'shots_off_target',
        'blockedScoringAttempt':'shots_blocked','totalContest':'dribble_att',
        'wonContest':'dribble_succ','rating':'rating','bigChanceCreated':'big_chances_created',
        'bigChanceMissed':'big_chances_missed','totalOffside':'offsides',
        'hitWoodwork':'hit_woodwork','clearanceOffLine':'clearance_off_line',
        'ownGoals':'own_goals','errorLeadToAShot':'errors_lead_to_shot',
        'errorLeadToAGoal':'errors_lead_to_goal','penaltyWon':'penalty_won',
        'penaltyConceded':'penalty_committed','penaltyMiss':'penalty_unrealized',
        'kilometersCovered':'distance_covered','topSpeed':'top_speed',
        'numberOfSprints':'number_of_sprints','metersCoveredRunningKm':'running',
        'metersCoveredHighSpeedRunningKm':'high_speed_running',
        'metersCoveredSprintingKm':'sprinting',
        'totalBallCarriesDistance':'total_carrying_distance',
        'ballCarriesCount':'carries','progressiveBallCarriesCount':'progressive_carries',
        'totalProgression':'total_progression',
        'totalProgressiveBallCarriesDistance':'progressive_carrying_distance',
        'bestBallCarryProgression':'longest_progressive_carry'
    }
    final_columns = [
        'match_id','player_stat_id','player_name','player_id','team_id','minutes_played',
        'goals','assists','yellow_card','second_yellow_card','red_card',
        'xg','xa','xGChain','xGBuildup','clearances','recovery',
        'blocked_shots','interceptions','total_tackles','tackles_won','dribbled_past',
        'ground_duels','ground_duels_won','aerial_duels','aerial_duels_won',
        'possession_lost','fouls','was_fouled','touches','touches_unsuc',
        'passes_total','passes_accurate','passes_in_opp_total','passes_in_opp_accurate',
        'passes_in_own_total','passes_in_own_accurate','key_passes',
        'crosses_total','crosses_accurate','long_balls_total','long_balls_accurate',
        'shots_on_target','shots_off_target','shots_blocked','dribble_att',
        'dribble_succ','starting_player','position_on_field','rating',
        'big_chances_created','big_chances_missed','offsides','hit_woodwork',
        'clearance_off_line','own_goals','errors_lead_to_shot','errors_lead_to_goal',
        'penalty_won','penalty_committed','penalty_realized','penalty_unrealized',
        'distance_covered','top_speed','number_of_sprints','running',
        'high_speed_running','sprinting','total_carrying_distance','carries',
        'progressive_carries','total_progression','progressive_carrying_distance',
        'longest_progressive_carry'
    ]
    special_fields = ['xg','xa','xGChain','xGBuildup','distance_covered','top_speed',
                      'number_of_sprints','running','high_speed_running','sprinting']
    round_fields = ['total_carrying_distance','total_progression',
                    'progressive_carrying_distance','longest_progressive_carry',
                    'distance_covered','top_speed']
    bool_fields = ['yellow_card', 'second_yellow_card', 'red_card']
    CLASS_TO_COLUMN = {
        "Carry_BETA.MINUS":"epv_carry_n","Carry_BETA.PLUS":"epv_carry_p",
        "Open_Play.Accurate.MINUS":"epv_open_play_acc_n",
        "Open_Play.Accurate.PLUS":"epv_open_play_acc_p",
        "Open_Play.Inaccurate.Intercepted":"epv_open_play_inacc_intercept",
        "Open_Play.Inaccurate.To_Offside":"epv_open_play_inacc_offside",
        "Open_Play.Inaccurate.To_Out":"epv_open_play_inacc_out",
        "Set_Piece.Corner.Accurate_MINUS":"epv_set_piece_corner_acc_n",
        "Set_Piece.Corner.Accurate_PLUS":"epv_set_piece_corner_acc_p",
        "Set_Piece.Corner.Inaccurate":"epv_set_piece_corner_inacc",
        "Set_Piece.Free_Kick.Accurate_MINUS":"epv_set_piece_freekick_acc_n",
        "Set_Piece.Free_Kick.Accurate_PLUS":"epv_set_piece_freekick_acc_p",
        "Set_Piece.Free_Kick.Inaccurate":"epv_set_piece_freekick_inacc",
        "Set_Piece.Throw_In.Accurate_MINUS":"epv_set_piece_throw_acc_n",
        "Set_Piece.Throw_In.Accurate_PLUS":"epv_set_piece_throw_acc_p",
        "Set_Piece.Throw_In.Inaccurate":"epv_set_piece_throw_inacc"
    }
    EPV_COLUMNS = list(CLASS_TO_COLUMN.values())
    SPLIT_STATS = {
        'Long balls':('Long balls','Accurate long balls'),'Crosses':('Crosses','Accurate crosses'),
        'Ground duels':('Ground duels','Ground duels won'),'Aerial duels':('Aerial duels','Aerial duels won'),
        'Dribbles':('Dribbles','Dribbles successful'),
        'Final third phase':('Final third phase','Successful final third phase'),
    }
    STAT_MAPPING = {
        'corners':'Corner kicks','yellow_cards':'Yellow cards','red_cards':'Red cards',
        'offsides':'Offsides','fouls':'Fouls','saves':'Goalkeeper saves',
        'possession':'Ball possession','shots':'Total shots','shots_on_target':'Shots on target',
        'hit_woodwork':'Hit woodwork','shots_off_target':'Shots off target',
        'blocked_shots':'Blocked shots','shots_inside_box':'Shots inside box',
        'shots_outside_box':'Shots outside box','passes':'Passes','accurate_passes':'Accurate passes',
        'final_third_phase':'Final third phase',
        'accurate_final_third_phase':'Successful final third phase',
        'long_balls':'Long balls','accurate_long_balls':'Accurate long balls',
        'crosses':'Crosses','accurate_crosses':'Accurate crosses',
        'ground_duels':'Ground duels','ground_duels_won':'Ground duels won',
        'aerial_duels':'Aerial duels','aerial_duels_won':'Aerial duels won',
        'dribbles':'Dribbles','dribbles_succ':'Dribbles successful',
        'throw_ins':'Throw-ins','through_balls':'Through balls',
        'distance_covered':'Distance covered','number_of_sprints':'Number of sprints',
        'touches_in_opp_box':'Touches in penalty area',
        'final_third_entries':'Final third entries','fouled_in_final_third':'Fouled in final third',
    }
    COLUMNS = [
        'match_id','team_id','goals','xg','ppda','deep','corners','yellow_cards','red_cards',
        'offsides','fouls','saves','possession','shots','shots_on_target','hit_woodwork',
        'shots_off_target','blocked_shots','shots_inside_box','shots_outside_box','passes',
        'accurate_passes','final_third_phase','accurate_final_third_phase','long_balls',
        'accurate_long_balls','crosses','accurate_crosses','ground_duels','ground_duels_won',
        'aerial_duels','aerial_duels_won','dribbles','dribbles_succ','throw_ins','through_balls',
        'distance_covered','number_of_sprints','touches_in_opp_box',
        'final_third_entries','fouled_in_final_third',
    ]
    
    def parse_split(raw, numeric):
        successful = total = None
        if isinstance(raw, str):
            found = re.search(r'(\d+)\s*/\s*(\d+)', raw)
            if found: successful, total = map(int, found.groups())
            else:
                found = re.search(r'\d+', raw)
                if found: total = int(found.group())
        if total is None and numeric is not None: total = numeric
        if successful is None and total is not None: successful = 0
        return total, successful
    
    def get_team_ids(conn, match_id):
        with conn.cursor() as cur:
            cur.execute(f'SELECT team1_id, team2_id FROM "{SCHEMA}".matches WHERE match_id = %s', (match_id,))
            row = cur.fetchone()
        if row is None: raise ValueError(f'match_id={match_id} отсутствует в Matches')
        return row
    
    def calculate_goals_from_ps(match_id, ps_json_path):
        if not ps_json_path.exists(): return 0, 0
        with open(ps_json_path, encoding='utf-8') as f: data = json.load(f)
        home_goals = sum((p.get('statistics', {}).get('goals', 0) or 0) for p in data.get('home', {}).get('players', []))
        away_goals = sum((p.get('statistics', {}).get('ownGoals', 0) or 0) for p in data.get('home', {}).get('players', []))
        away_goals += sum((p.get('statistics', {}).get('goals', 0) or 0) for p in data.get('away', {}).get('players', []))
        home_goals += sum((p.get('statistics', {}).get('ownGoals', 0) or 0) for p in data.get('away', {}).get('players', []))
        return home_goals, away_goals
    
    def read_match_data(ms_json_path, ps_json_path, match_id, team_ids):
        goals_home, goals_away = calculate_goals_from_ps(match_id, ps_json_path)
        with ms_json_path.open(encoding='utf-8') as file: data = json.load(file)
        aggregated = {}
        for period in data.get('statistics', []):
            if period.get('period') != 'ALL': continue
            for group in period.get('groups', []):
                for item in group.get('statisticsItems', []):
                    name = item.get('name')
                    if not name: continue
                    for side in ('home', 'away'):
                        raw, numeric = item.get(side), item.get(side + 'Value')
                        if name in SPLIT_STATS:
                            total_name, successful_name = SPLIT_STATS[name]
                            total, successful = parse_split(raw, numeric)
                            aggregated[f'{side}_{total_name}'] = total
                            aggregated[f'{side}_{successful_name}'] = successful
                        else:
                            value = parse_value(raw, numeric)
                            if value is not None: aggregated[f'{side}_{name}'] = value
            break
        if not aggregated: return []
        rows = []
        for side, team_id, goals_val in zip(('home', 'away'), team_ids, (goals_home, goals_away)):
            row = {column: None for column in COLUMNS}
            row.update({'match_id': match_id, 'team_id': team_id, 'goals': goals_val})
            for excel_column, json_name in STAT_MAPPING.items():
                row[excel_column] = aggregated.get(f'{side}_{json_name}')
            if row['red_cards'] is None: row['red_cards'] = 0
            if row['hit_woodwork'] is None: row['hit_woodwork'] = 0
            if row['through_balls'] is None: row['through_balls'] = 0
            if row['offsides'] is None: row['offsides'] = 0
            if row['fouled_in_final_third'] is None: row['fouled_in_final_third'] = 0
            if row['final_third_entries'] is None: row['final_third_entries'] = 0
            if row['distance_covered'] is not None:
                row['distance_covered'] = round(float(row['distance_covered']), 1)
            rows.append(row)
        return rows
    
    
    
    # Справочники читаем до любых изменений. Все записи готовим в памяти.
    def fetch_json(url, **kwargs):
        r = requests.get(url, headers=HEADERS, timeout=40, **kwargs)
        r.raise_for_status()
        return r.json()
    
    def read_rows(conn, sql, params=()):
        with conn.cursor() as cur:
            cur.execute(sql, params)
            return cur.fetchall()
    
    with psycopg.connect(DATABASE_URL) as conn:
        players = read_rows(conn, f'SELECT player_id, sofascore_player_id, xglab_player_id, player_name, player_position FROM "{SCHEMA}".players')
        teams = read_rows(conn, f'SELECT team_id, sofascore_team_id, xglab_team_id FROM "{SCHEMA}".teams')
        matches = read_rows(conn, f'SELECT match_id, match_date, team1_id, team2_id FROM "{SCHEMA}".matches')
        max_id = read_rows(conn, f'SELECT COALESCE(MAX(player_stat_id),0) FROM "{SCHEMA}".playerstats')[0][0]
        db_columns = [r[0] for r in read_rows(conn, """SELECT column_name FROM information_schema.columns
            WHERE table_schema=%s AND table_name='playerstats' ORDER BY ordinal_position""", (SCHEMA,))]
        pa_by_match = {}
    
    def unique_map(rows, key, value):
        out = {}
        for r in rows:
            k = key(r)
            if k is None: continue
            if k in out and out[k] != value(r):
                out[k] = None  # неоднозначное имя / ID не используем
            else: out[k] = value(r)
        return out
    
    by_sofa = unique_map(players, lambda r:r[1], lambda r:r[0])
    by_name = unique_map(players, lambda r:normalize_name(r[3]), lambda r:r[0])
    by_id = {r[0]:r for r in players}
    by_xg = unique_map(players, lambda r:str(r[2]) if r[2] else None, lambda r:r[0])
    team_map = {r[1]:r[0] for r in teams if r[1] is not None}
    xg_teams = {str(r[2]):r[0] for r in teams if r[2]}
    match_map = {r[0]:r for r in matches}
    ps_files = sorted(Path('.').glob(f'ps_{league}_*.json'))
    ms_files = sorted(Path('.').glob(f'ms_{league}_*.json'))
    if not ps_files and not ms_files: raise FileNotFoundError("Нет PS/MS JSON в текущей папке Colab")
    
    # Проверяем только игроков, выходивших на поле.
    # Проверка выполняется до любых изменений в базе.
    prepared = {}
    unknown = set()
    
    for path in ps_files:
        m = re.fullmatch(rf'ps_{league}_(\d+)\.json', path.name)
        if not m:
            continue
        mid = int(m.group(1))
        if mid not in match_map:
            raise ValueError(f"Матч {mid} отсутствует в matches")
        data = json.loads(path.read_text(encoding='utf-8'))
        sides = {}
        for side in ('home', 'away'):
            sides[side] = []
            for p in data.get(side, {}).get('players', []):
                stats = p.get('statistics') or {}
                sub = bool(p.get('substitute', False))
                # Пропускаем запасных, не выходивших на поле
                if sub and not stats.get('minutesPlayed', 0):
                    continue
                info = p.get('player') or {}
                name = info.get('name') or '<без имени>'
                sid = info.get('id')
                pid = by_sofa.get(sid) if sid is not None else None
                if pid is None:
                    pid = by_name.get(normalize_name(name))
                if pid is None:
                    unknown.add(name)
                    continue
                sides[side].append((p, pid, name))
        prepared[mid] = (path, data, sides)
    if unknown:
        for name in sorted(unknown):
            print(
                f"Обнаружен новый игрок: '{name}'. "
                f"Заполните players и playerteams для этого игрока, "
                f"а затем запустите скрипт заново"
            )
        raise RuntimeError(
            "Загрузка отменена: есть неидентифицированные игроки. "
            "База не изменена."
        )
    
    # xGLab: сопоставление по командам и дате, как в исходном блокноте.
    api = fetch_json("https://xglab.pro/api/matches", params={"seasonUuid":SEASON_UUID})
    api_matches = api if isinstance(api,list) else next((v for v in api.values() if isinstance(v,list)), [])
    def find_xg(mid):
        _, date, home, away = match_map[mid]
        candidates = []
        for m in api_matches:
            if (xg_teams.get(str(m.get('homeUuid'))), xg_teams.get(str(m.get('awayUuid')))) != (home,away): continue
            if not m.get('startDate'): continue
            d = datetime.fromisoformat(m['startDate'].replace('Z','+00:00')).date()
            if abs((d-date).days)<=1: candidates.append((abs((d-date).days),m['uuid']))
        if not candidates: return None
        candidates.sort()
        if len(candidates)>1 and candidates[0][0]==candidates[1][0]:
            raise ValueError(f"Неоднозначное сопоставление xGLab для матча {mid}")
        return candidates[0][1]
    
    # Схема вводится отдельно для каждой команды каждого матча.
    # Полевые игроки идут в порядке массива players из JSON; вратарь определяется по справочнику.
    def ask_formation(label):
        while True:
            code = input(f"{label} — код схемы: ").strip().replace('-','')
            if code in FORMATIONS: return code
            print("Неизвестная схема. Доступны:", ', '.join(FORMATIONS))
    
    positions = {}
    for mid, (path, data, sides) in prepared.items():
        _, date, home, away = match_map[mid]
        # Полные названия команд из JSON
        ht = data.get('home', {}).get('team') or {}
        at = data.get('away', {}).get('team') or {}
        home_name = ht.get('name') or ht.get('shortName') or 'Home'
        away_name = at.get('name') or at.get('shortName') or 'Away'
        match_name = f"{home_name} — {away_name}"
        for side, tid in [('home', home), ('away', away)]:
            starters = [
                (p, pid, n)
                for p, pid, n in sides[side]
                if not p.get('substitute', False)]
            keepers = [
                (p, pid, n)
                for p, pid, n in starters
                if by_id[pid][4] == 'Goalkeeper']
            team_name = home_name if side == 'home' else away_name
            if len(starters) != 11 or len(keepers) != 1:
                raise ValueError(
                    f"Матч: {match_name}. "
                    f"Команда: {team_name}. "
                    f"Стартовых: {len(starters)}, "
                    f"вратарей: {len(keepers)}.")
            print(f"\nДата: {date}")
            print(f"Матч: {match_name}")
            print(f"Команда: {team_name}")
            code = ask_formation(
                f"{match_name} | {team_name}")
            outfield = iter(FORMATIONS[code][1:])
            for p, pid, n in starters:
                if by_id[pid][4] == 'Goalkeeper':
                    positions[(mid, pid)] = 'GK'
                else:
                    positions[(mid, pid)] = next(outfield)
            print(
                "Расстановка:",
                ", ".join(
                    f"{n}: {positions[(mid, pid)]}"
                    for p, pid, n in starters))
    
    # Собираем статистику и EPV до транзакции.
    all_ps, all_ms, all_xg = [], [], []
    with psycopg.connect(DATABASE_URL) as conn:
        for mid, (path,data,sides) in prepared.items():
            pa = load_playeractions(conn, SCHEMA, mid)
            yellow, second, red, pens = build_card_maps(pa)
            uuid = find_xg(mid)
            records = []
            if uuid:
                metrics = fetch_json(f"https://xglab.pro/api/matches/{uuid}/metrics/1")
                records = metrics.get('records', [])
            else: raise RuntimeError(f"Матч {mid}: xGLab не найден. Загрузка отменена, чтобы не потерять EPV.")
            minutes = {str(r['playerUuid']):r.get('minsPlayed') for r in records if r.get('playerUuid')}
            for side,tid in [('home',match_map[mid][2]),('away',match_map[mid][3])]:
                for p,pid,name in sides[side]:
                    stats = p.get('statistics') or {}
                    sub = bool(p.get('substitute',False))
                    if sub and not stats.get('minutesPlayed',0): continue
                    xgid = str(by_id[pid][2]) if by_id[pid][2] else None
                    row = {c.lower():None for c in final_columns}
                    row.update(match_id=mid, player_name=name, player_id=pid, team_id=tid,
                               minutes_played=minutes.get(xgid) or 1,
                               starting_player=0 if sub else 1, position_on_field='Sub' if sub else positions[(mid,pid)],
                               yellow_card=pid in yellow, second_yellow_card=pid in second,
                               red_card=pid in red, penalty_realized=int(pens.get(pid,0)))
                    for key, col in column_mapping.items():
                        if col.lower() == 'rating':
                            row[col.lower()] = stats.get(key)
                        else:
                            row[col.lower()] = (
                                stats.get(key) if stats.get(key) is not None else 0
                             )
                    for col in row:
                        if (
                             row[col] is None
                             and col != 'rating'
                             and col not in [x.lower() for x in special_fields]
                        ):
                             row[col] = 0
                    for col in round_fields:
                        k=col.lower()
                        if row.get(k) is not None: row[k]=round(float(row[k]),2)
                    row['player_stat_id'] = int(max_id)+len(all_ps)+1
                    all_ps.append(row)
            stat_map = {r['player_id']:r['player_stat_id'] for r in all_ps if r['match_id']==mid}
            for rec in records:
                pid = by_xg.get(str(rec.get('playerUuid')))
                if pid not in stat_map: continue
                row = {c:0.0 for c in EPV_COLUMNS}
                row['player_stat_id'] = stat_map[pid]
                for item in rec.get('classes',[]):
                    col = CLASS_TO_COLUMN.get(item.get('className'))
                    if col: row[col]=round(float(item.get('value') or 0),3)
                all_xg.append(row)
            ms_path = Path(f'ms_{league}_{mid}.json')
            if ms_path.exists():
                all_ms.extend(read_match_data(ms_path,path,mid,match_map[mid][2:4]))
            print(f"Матч {mid}: подготовлен.")
        # MS без PS: голы без PS не вычисляем, поэтому не перезаписываем.
        for path in ms_files:
            mid = int(re.fullmatch(rf'ms_{league}_(\d+)\.json',path.name).group(1))
            if mid not in prepared: print(f"Пропуск {path.name}: нет соответствующего PS.")
    
    if not all_ps and not all_ms: raise RuntimeError("Нет данных для загрузки")
    finish_etl_step(
        SCHEMA,ACTIVE_DETAIL_ID,status="SUCCESS",
        rows_read=len(ps_files)+len(ms_files),matches_processed=len(prepared),
        playerstats_prepared=len(all_ps),matchstats_prepared=len(all_ms),
        xglab_prepared=len(all_xg),
        unmatched_ms_files=max(0,len(ms_files)-len(prepared))
    )
    ACTIVE_DETAIL_ID=start_etl_step(SCHEMA,RUN_ID,"transactional_replace")
    
    # В одной транзакции: при любой ошибке все изменения откатываются.
    # Перед запуском не запускайте параллельно другой импорт в ту же схему.
    def insert_rows(cur, table, columns, rows):
        if not rows: return
        cols = ', '.join('"'+c+'"' for c in columns)
        placeholders = ', '.join(['%s']*len(columns))
        cur.executemany(f'INSERT INTO "{SCHEMA}".{table} ({cols}) VALUES ({placeholders})',
                        [tuple(r.get(c) for c in columns) for r in rows])
    
    deleted_xglab=deleted_playerstats=deleted_matchstats=0
    with psycopg.connect(DATABASE_URL) as conn:
        with conn.cursor() as cur:
            mids=sorted({r['match_id'] for r in all_ps})
            if mids:
                cur.execute(f'DELETE FROM "{SCHEMA}".xglab WHERE player_stat_id IN (SELECT player_stat_id FROM "{SCHEMA}".playerstats WHERE match_id = ANY(%s))',(mids,))
                deleted_xglab=max(cur.rowcount,0)
                cur.execute(f'DELETE FROM "{SCHEMA}".playerstats WHERE match_id = ANY(%s)',(mids,))
                deleted_playerstats=max(cur.rowcount,0)
                cols=[c for c in db_columns if c in {k for r in all_ps for k in r}]
                insert_rows(cur,'playerstats',cols,all_ps)
                insert_rows(cur,'xglab',['player_stat_id']+EPV_COLUMNS,all_xg)
            ms_ids=sorted({r['match_id'] for r in all_ms})
            if ms_ids:
                cur.execute(f'DELETE FROM "{SCHEMA}".matchstats WHERE match_id = ANY(%s)',(ms_ids,))
                deleted_matchstats=max(cur.rowcount,0)
                insert_rows(cur,'matchstats',COLUMNS,all_ms)
    
    processed_matches=len({r['match_id'] for r in all_ps}|{r['match_id'] for r in all_ms})
    deleted_total=deleted_xglab+deleted_playerstats+deleted_matchstats
    finish_etl_step(
        SCHEMA,ACTIVE_DETAIL_ID,status="SUCCESS",
        rows_read=len(all_ps)+len(all_ms)+len(all_xg),
        rows_inserted=len(all_ps)+len(all_ms)+len(all_xg),
        rows_deleted=deleted_total,rows_replaced=deleted_total,
        matches_processed=processed_matches,
        playerstats_inserted=len(all_ps),matchstats_inserted=len(all_ms),
        xglab_inserted=len(all_xg),playerstats_deleted=deleted_playerstats,
        matchstats_deleted=deleted_matchstats,xglab_deleted=deleted_xglab)
    finish_etl_run(SCHEMA,RUN_ID,"SUCCESS",{
        "matches_processed":processed_matches,"playerstats_inserted":len(all_ps),
        "matchstats_inserted":len(all_ms),"xglab_inserted":len(all_xg),
        "rows_deleted":deleted_total,"write_strategy":"replace_by_match"})
    print(f"Готово: playerstats — {len(all_ps)}, matchstats — {len(all_ms)}, xglab — {len(all_xg)}.")
    
except Exception as exc:
    try:
        if ACTIVE_DETAIL_ID is not None:
            finish_etl_step(SCHEMA,ACTIVE_DETAIL_ID,status="FAILED",
                            error_count=1,error_message=str(exc),
                            error_type=type(exc).__name__)
        if RUN_ID is not None:
            finish_etl_run(SCHEMA,RUN_ID,"FAILED",
                           {"schema":SCHEMA,"failure_stage":"ETL execution"},
                           error_message=f"{type(exc).__name__}: {exc}")
    except Exception as audit_exc:
        print(f"Не удалось записать ошибку в ETL-журнал: {audit_exc}")
    raise
