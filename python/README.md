# Python scripts

The active Python folder contains PostgreSQL / Supabase code only.

- **[`direct_postgresql_etl.py`](direct_postgresql_etl.py)** — primary ETL script for Google Colab. Loads PlayerStats and MatchStats from SofaScore, retrieves xGLab metrics directly through its API, and writes to PostgreSQL. Selects the `rpl` or `epl` schema at runtime. Reads the connection string from Colab Secrets (`DATABASE_URL`).
- **[`weather.ipynb`](weather.ipynb)** — retrieves historical weather from Open-Meteo and updates match weather fields in PostgreSQL. Selects `rpl` or `epl` and uses the same `DATABASE_URL` secret.
- **[`data_quality_audit.ipynb`](data_quality_audit.ipynb)** — repeatable, read-only data quality audit for both leagues. Run it in Google Colab to get a current report with errors, warnings, resolved data warnings, and informational checks.

The PostgreSQL versions of Match Report and Radar have not yet been added. They will be restored here after the updated notebooks are provided and checked. Their previous SQLite versions are preserved in `archive/sqlite/python/`.
