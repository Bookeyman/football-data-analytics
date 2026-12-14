# Python notebooks

- **direct_sqlite_etl.ipynb** — основной ETL-ноутбук из четырёх этапов: PlayerStats JSON → XLSX (включая получение минут через xGLab API); MatchStats JSON → SQLite напрямую; ручное заполнение позиций игроков, пенальти и карточек в PlayerStats XLSX с последующим импортом в SQLite; загрузка EPV из xGLab API. Список матчей xGLab скрипт получает самостоятельно.
- **json_to_excel.ipynb** — предыдущая версия конвейера JSON → XLSX (legacy).
- **match_report.ipynb** — сравнение команд на основе SQL-выборок из SQLite.
- **radar.ipynb** — расчёт показателей на 90 минут и радарное сравнение игроков.
- **weather.ipynb** — погодные данные для городов проведения матчей.

Для ETL настройте лигу, маски исходных JSON, путь к базе и UUID сезона xGLab. PlayerStats требует ручного завершения XLSX перед импортом; MatchStats загружается непосредственно из JSON в SQLite.
