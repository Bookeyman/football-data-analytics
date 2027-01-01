# PostgreSQL relational model

This logical ER diagram applies to both `rpl` and `epl` schemas. The table names, primary keys and foreign-key relationships were read from the live Supabase catalog. Each league has its own independent tables; there are no cross-schema relationships in this diagram.

## ER diagram

```mermaid
erDiagram
    cities {
        int8 city_id PK
    }
    coaches {
        int8 coach_id PK
        int8 city_id FK
    }
    teams {
        int8 team_id PK
        int8 sofascore_team_id
        text xglab_team_id
        int8 city_id FK
    }
    players {
        int8 player_id PK
        int8 sofascore_player_id
        text xglab_player_id
        int8 city_id FK
    }
    referees {
        int8 referee_id PK
        int8 city_id FK
    }
    stadiums {
        int8 stadium_id PK
        int8 city_id FK
    }
    matches {
        int8 match_id PK
        int8 team1_id FK
        int8 team2_id FK
        int8 referee_id FK
        int8 stadium_id FK
    }
    coachteams {
        int8 coach_team_id PK
        int8 coach_id FK
        int8 team_id FK
    }
    playerteams {
        int8 player_team_id PK
        int8 player_id FK
        int8 team_id FK
    }
    standings {
        int8 standing_id PK
        int8 team_id FK
    }
    playeractions {
        int8 action_id PK
        int8 match_id FK
        int8 player_id FK
        int8 team_id FK
        int8 assist_by FK
        int8 pre_assist_by FK
    }
    matchstats {
        int8 match_stats_id PK
        int8 match_id FK
        int8 team_id FK
    }
    playerstats {
        int8 player_stat_id PK
        int8 match_id FK
        int8 player_id FK
        int8 team_id FK
    }
    goalkeeperstats {
        int8 goalkeeper_stat_id PK
        int8 player_stat_id FK
    }
    xglab {
        int8 xglab_id PK
        int8 player_stat_id FK
    }
    audit_log {
        int8 audit_id PK
    }
    data_warnings {
        int8 warning_id PK
    }
    cities |o--o{ coaches : "city_id"
    cities |o--o{ teams : "city_id"
    cities |o--o{ players : "city_id"
    cities |o--o{ referees : "city_id"
    cities |o--o{ stadiums : "city_id"
    referees |o--o{ matches : "referee_id"
    stadiums |o--o{ matches : "stadium_id"
    teams |o--o{ matches : "team1_id"
    teams |o--o{ matches : "team2_id"
    coaches |o--o{ coachteams : "coach_id"
    teams |o--o{ coachteams : "team_id"
    players |o--o{ playerteams : "player_id"
    teams |o--o{ playerteams : "team_id"
    teams |o--o{ standings : "team_id"
    players |o--o{ playeractions : "assist_by"
    matches |o--o{ playeractions : "match_id"
    players |o--o{ playeractions : "player_id"
    players |o--o{ playeractions : "pre_assist_by"
    teams |o--o{ playeractions : "team_id"
    matches |o--o{ matchstats : "match_id"
    teams |o--o{ matchstats : "team_id"
    matches |o--o{ playerstats : "match_id"
    players |o--o{ playerstats : "player_id"
    teams |o--o{ playerstats : "team_id"
    playerstats |o--o{ goalkeeperstats : "player_stat_id"
    playerstats |o--o{ xglab : "player_stat_id"
```

## How to read the diagram

- Only primary keys, foreign keys and external source IDs are shown; see the [RPL](../sql/postgresql/rpl_structure_snapshot.sql) and [EPL](../sql/postgresql/epl_structure_snapshot.sql) structure snapshots for all columns and constraints.
- Relationships show declared foreign keys. A parent can have many child rows; the child-to-parent end is shown as optional to accommodate nullable foreign keys. Actual uniqueness and nullability are defined by the SQL constraints.
- `players` and `teams` retain source identifiers for Sofascore and xGLab. The internal IDs connect the analytical tables.
- `playerstats` links a player, team and match. `goalkeeperstats` and `xglab` reference player statistics.
- `matchstats` stores team-level match statistics; `playeractions` records events and can reference an assisting player or pre-assisting player.
- `playerteams` and `coachteams` record team affiliations over time.
- `audit_log` and `data_warnings` are operational tables. No foreign keys connect them to the analytical tables in this snapshot.

The diagram is a documentation snapshot, not a migration. It omits views, triggers, indexes and non-key columns.
