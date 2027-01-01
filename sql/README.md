# SQL

The active SQL folder contains PostgreSQL / Supabase materials only.

- **[postgresql/](postgresql/)** — schema and view snapshots for the epl and rpl schemas.
- **[supabase/](supabase/)** — SQL view definitions, the read-only data quality audit, the data warning refresh SQL, and the ETL audit table definitions.

data_warnings_refresh.sql upserts current ERROR/WARNING findings and marks no-longer-present audit findings as RESOLVED. It does not repair source statistics.

The ETL audit tables are created separately in both schemas:
- etl_runs — one record per ETL execution.
- etl_run_details — one record per ETL step, with row counters and error details.

The former SQLite DDL and analytics examples are preserved in archive/sqlite/sql/. Do not use those archived scripts to modify the live Supabase database.
