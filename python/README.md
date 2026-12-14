# Python notebooks

- **direct_sqlite_etl.ipynb** — прямой ETL PlayerStats и MatchStats в SQLite, получение EPV-метрик из xGLab API и сопоставление SofaScore/xGLab ID.
- **json_to_excel.ipynb** — legacy-ноутбук для прежнего процесса подготовки Excel.
- **match_report.ipynb** — сравнение команд на основе SQL-выборок из SQLite.
- **radar.ipynb** — расчёт показателей на 90 минут и радарное сравнение игроков.
- **weather.ipynb** — погодные данные для городов проведения матчей.

Запуск: Jupyter / Google Colab. Перед запуском настройте путь к БД, маски JSON, лигу и UUID сезона xGLab. XLSX не требуется для загрузки статистики в базу.
