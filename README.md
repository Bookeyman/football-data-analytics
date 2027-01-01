# Football Data Analytics Platform

A personal football data analytics project for the Russian Premier League (RPL) and English Premier League (EPL), built around **PostgreSQL 17 / Supabase**, Python, SQL, REST APIs and Metabase.

The project began as an Excel tracker in 2020 and evolved into a relational analytics platform. The current implementation uses one Supabase project with separate `rpl` and `epl` schemas. SQLite files have been moved to `archive/sqlite/` and are retained only as historical material.

## Current architecture

- **Database:** PostgreSQL 17 hosted on Supabase; schemas `rpl` and `epl`.
- **ETL:** [`python/direct_postgresql_etl.py`](python/direct_postgresql_etl.py) loads PlayerStats and MatchStats from SofaScore and retrieves xGLab metrics directly from its API.
- **Weather:** [`python/weather.ipynb`](python/weather.ipynb) updates match weather data in PostgreSQL. It uses the Colab Secret `DATABASE_URL` and lets you select `rpl` or `epl`.
- **SQL definitions:** PostgreSQL structure and view snapshots are in [`sql/postgresql/`](sql/postgresql/); Supabase view scripts are in [`sql/supabase/`](sql/supabase/).
- **Analytics:** Metabase dashboards and Python visualisations.

## Data workflow

1. Prepare SofaScore JSON source files.
2. Parse PlayerStats into XLSX, then manually review/fill player positions, penalties and cards.
3. Load the completed PlayerStats workbook into the selected PostgreSQL schema.
4. Load MatchStats JSON directly into PostgreSQL (no XLSX intermediate step).
5. Retrieve xGLab fixtures and player metrics directly through the xGLab API and store EPV metrics.
6. Validate the imported data and analyse it through PostgreSQL views, Python and Metabase.

Cross-source matching uses `sofascore_player_id` and `xglab_player_id` in Players, and `sofascore_team_id` and `xglab_team_id` in Teams.

## Database

The Supabase project contains two league schemas, `rpl` and `epl`. Each schema has 17 tables and 22 analytical views (snapshot as of 31 December 2026; live data and object counts may change).

- [EPL structure snapshot](sql/postgresql/epl_structure_snapshot.sql)
- [RPL structure snapshot](sql/postgresql/rpl_structure_snapshot.sql)
- [EPL views snapshot](sql/postgresql/epl_views_snapshot.sql)
- [RPL views snapshot](sql/postgresql/rpl_views_snapshot.sql)
- [Supabase view scripts](sql/supabase/)

The SQL snapshots document the current database; they are not a complete, standalone migration sequence. The actual database and credentials are not included in this repository. Never commit secrets or the Supabase connection string.

## Dashboards

### Team review
![Team review](dashboards/team_review.png)

### Team comparison
![Teams comparison](dashboards/teams_comparison.png)

### Player radar
![Player radar](dashboards/two%E2%80%91player%20radar.png)

The radar and match-report notebooks are temporarily absent from the active Python folder while their PostgreSQL versions are being prepared. They will be added when the updated notebooks are ready.

## Repository layout

See [PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md) for the current folder and file guide. Historical SQLite implementation files are preserved under [`archive/sqlite/`](archive/sqlite/).

## Data sources

SofaScore, xGLab, Understat and Transfermarkt. Data availability and permitted use are subject to each provider's terms.

## About

An independent long-term portfolio project demonstrating relational database design, SQL analytics, ETL, data validation and visualisation.
