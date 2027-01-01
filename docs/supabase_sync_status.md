# Supabase ↔ GitHub synchronization check

**Checked:** 2027-01-01  
**Supabase project:** Football Data Analytics Platform  
**Project ref:** `gpdiofimqsgpnwfmohoo`  
**Database:** PostgreSQL 17  
**Schemas:** `epl`, `rpl`

This is a metadata-only inventory. No match, player, or other application rows were copied into GitHub.

## Live database inventory

| Object | EPL | RPL |
|---|---:|---:|
| Base tables | 17 | 17 |
| Analytical views | 22 | 22 |
| User-defined triggers | 39 | 38 |
| Functions | 38 | 38 |
| Indexes | 26 | 26 |

The database contains 152 table constraints across both schemas. The Supabase migration-history endpoint currently returns no migration entries; the live schema exists, but its creation history is not represented as tracked Supabase migrations.

## Repository snapshot files

The following SQL reference snapshots are present in `sql/postgresql/`:

- `epl_structure_snapshot.sql` and `rpl_structure_snapshot.sql` — tables, constraints, indexes, trigger functions and triggers.
- `epl_views_snapshot.sql` and `rpl_views_snapshot.sql` — analytical view definitions.

The object counts in these snapshots match the live inventory above (17 tables, 22 views, 38 functions per schema; trigger counts 39/38). This check confirms inventory/count parity, not a byte-for-byte comparison of every SQL definition. The existing view snapshot headers retain their original export date, 2026-12-31.

## Important security note

Row Level Security is currently disabled on all 34 tables in `epl` and `rpl`. Before exposing either schema through the Supabase Data API or using it from an untrusted client, review schema exposure, grants and access policies. Do not enable public access merely to make the tables visible; define the intended access model first.

## Python documentation

The Python folder now documents the PostgreSQL ETL script as the main importer and explicitly marks `match_report.ipynb`, `radar.ipynb` and `weather.ipynb` as SQLite-based legacy notebooks in the current repository. They have not been silently relabelled as PostgreSQL-compatible.

## Recommended next synchronization step

Create and maintain versioned Supabase migration files for future schema changes. The current live database has no recorded migration history, so the SQL snapshots are reference exports rather than a reproducible migration chain.
