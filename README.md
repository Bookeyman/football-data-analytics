# Football Data Analytics Platform

[Русская версия](README_RU.md)

An independent football data engineering and analytics project covering the Russian Premier League (RPL) and English Premier League (EPL).

The platform collects match and player statistics from football data providers, consolidates them in PostgreSQL, monitors data quality and provides reusable analytical views for SQL, Python and Metabase.

## Project at a glance

| Area | Current implementation |
|---|---|
| Competitions | RPL and EPL |
| Database | PostgreSQL 17 on Supabase |
| Data model | One Supabase project; separate rpl and epl schemas |
| ETL runtime | Python in Google Colab |
| Main inputs | SofaScore JSON files; xGLab REST API |
| Database connection | PostgreSQL driver; Colab Secret DATABASE_URL |
| Analytics | SQL views, pandas, Matplotlib, Metabase |
| Quality monitoring | Repeatable SQL audit and data_warnings |
| ETL history | etl_runs and etl_run_details |

## Current data pipeline

1. Download SofaScore player-statistics (PS) and match-statistics (MS) JSON files for the selected league.
2. Run python/direct_postgresql_etl.py in Google Colab and choose RPL or EPL.
3. The script matches players, teams and fixtures against database reference tables. Unknown players stop the import before database writes.
4. Enter the formation for each team and match; player positions are assigned from the selected formation.
5. The script retrieves the xGLab match list and player metrics directly through the xGLab API.
6. PlayerStats, MatchStats and xGLab metrics are written to the selected PostgreSQL schema in a transaction.
7. A separate connection records the ETL run and its steps. If the import transaction fails, its changes roll back while the failure record remains committed.

The current loading strategy replaces statistics for selected matches: existing rows are deleted and the prepared rows are inserted again in one transaction. The ETL journal therefore distinguishes inserted rows from deleted/replaced rows; it does not report replacements as UPSERT updates.

### JSON inputs

- ps_<league>_<match_id>.json — SofaScore lineups and individual player statistics.
- ms_<league>_<match_id>.json — SofaScore team match statistics.

xGLab match metadata and player metrics are fetched from the API at runtime. There is no XLSX stage in the current workflow.

## Database model

The Supabase project contains two league schemas, rpl and epl. Each schema stores its competition data, reference entities, audit objects and analytical views.

Main entities include matches, teams, players, playerstats, matchstats, playeractions, goalkeeperstats, playerteams, coaches, referees, stadiums, cities and xglab. Audit and operations tables include audit_log, data_warnings, etl_runs and etl_run_details.

SofaScore and xGLab identifiers are stored in the player and team reference tables to link records across providers.

### SQL and documentation

- [PostgreSQL structure snapshots](sql/postgresql/)
- [Supabase SQL scripts and views](sql/supabase/)
- [Repository structure guide](PROJECT_STRUCTURE.md)

SQL snapshots document the database structure; they are not a complete automated provisioning or migration sequence. Credentials and private source data are not included.

## Data quality monitoring

sql/supabase/data_quality_audit.sql checks duplicates, missing relationships and statistical consistency in both league schemas.

python/data_quality_audit.ipynb runs the repeatable audit from Colab and refreshes data_warnings. Findings are stored with stable fingerprints, detailed JSON context and ACTIVE/RESOLVED lifecycle status. Informational conditions, such as not-yet-populated RPL xGLab mappings, are not treated as data errors.

The audit reports issues; it does not silently rewrite football statistics.

## ETL observability

Every execution creates a record in <league>.etl_runs. Individual processing stages are stored in <league>.etl_run_details with timestamps, status, row counters and error details.

This makes it possible to review the league, execution time, processed matches, inserted and replaced rows, and failures. The ETL journal is written through a separate database connection so an import rollback does not erase the failure record.

## Analytics and dashboards

### Team review
![Team review](dashboards/team_review.png)

### Team comparison
![Teams comparison](dashboards/teams_comparison.png)

### Player radar
![Player radar](dashboards/two%E2%80%91player%20radar.png)

Metabase dashboards and SQL views support team comparisons, player performance analysis and season-level reporting.

## Project history

| Period | Milestone |
|---|---|
| 2006–2010 | Early manual collection of live match statistics in notebooks. |
| 2020 | A structured Excel tracker was created for a favourite club and expanded to season-wide match and player statistics. |
| February 2025 | The first relational database, rpl.db, was created in SQLite with Matches, Players and PlayerStats. |
| 2025–2026 | The model and ingestion workflow expanded to two competitions, richer player/team statistics, SofaScore and xGLab identifiers, SQL views, triggers and Python parsing. |
| December 2026 | Migration from SQLite to PostgreSQL on Supabase; separate rpl and epl schemas were established. |
| December 2026 | PostgreSQL views and database automation were migrated and checked for both competitions. |
| January 2027 | Repeatable data-quality monitoring, warning lifecycle management and ETL run/detail logging were added. |

The earlier SQLite implementation is preserved under archive/sqlite/ for historical reference only; it is not part of the current production workflow.

## Repository layout

- python/ — active Python ETL and audit notebooks.
- sql/postgresql/ — PostgreSQL structure snapshots.
- sql/supabase/ — Supabase view and maintenance scripts.
- docs/ — architecture and project documentation.
- dashboards/ — exported dashboard images.
- archive/sqlite/ — historical SQLite implementation.

See [PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md) for the detailed file guide.

## Data sources

SofaScore and xGLab are used in the current automated match and player data pipeline. Other football data providers may be used for research and cross-checking. Provider terms and data-use conditions apply.

## Purpose

An independent portfolio project demonstrating relational data modelling, SQL analytics, Python ETL, PostgreSQL/Supabase, data-quality controls and football performance analysis.
