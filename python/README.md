# Python scripts and notebooks

## PostgreSQL / Supabase

- **[direct_postgresql_etl.py](direct_postgresql_etl.py)** — основной ETL-скрипт для Google Colab. Загружает PlayerStats и MatchStats из Sofascore, получает xGLab-метрики напрямую через API и записывает результаты в PostgreSQL (Supabase). Схема выбирается при запуске: `rpl` или `epl`. Подключение берётся из Colab Secrets (`DATABASE_URL`). Для работы нужны `psycopg[binary]`, `pandas` и `requests`.

## Дополнительные ноутбуки

- **[match_report.ipynb](match_report.ipynb)** — сравнение команд на основе SQL-выборок. Текущая версия ноутбука использует SQLite.
- **[radar.ipynb](radar.ipynb)** — расчёт показателей на 90 минут и радарное сравнение игроков. Текущая версия в репозитории использует SQLite.
- **[weather.ipynb](weather.ipynb)** — получение погодных данных для городов проведения матчей. Текущая версия использует SQLite.

> Важно: основной ETL уже переведён на PostgreSQL, но перечисленные вспомогательные ноутбуки пока не мигрированы. Не следует считать их PostgreSQL-совместимыми без отдельного обновления и проверки.
