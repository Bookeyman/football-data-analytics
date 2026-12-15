# Структура репозитория

Документ описывает назначение папок и файлов проекта.

## Корень репозитория
| Путь | Назначение |
|---|---|
| README.md | Документация проекта на английском |
| README_RU.md | Русская версия документации |
| PROJECT_STRUCTURE.md | Справочник по структуре проекта |

## dashboards/
Скриншоты аналитических отчётов Metabase и Python: обзор команды, сравнение команд и радар игроков.

## docs/images/
| Файл | Назначение |
|---|---|
| schema.png | ER-диаграмма базы данных в PNG, с актуальными ID источников |

## python/
| Файл | Назначение |
|---|---|
| direct_sqlite_etl.ipynb | Основной ETL: PlayerStats JSON → XLSX → ручное заполнение позиций/пенальти/карточек → SQLite; MatchStats JSON → SQLite; xGLab API → EPV в SQLite |
| match_report.ipynb | SQL-отчёт для сравнения двух команд |
| radar.ipynb | Расчёт показателей на 90 минут и радарное сравнение игроков |
| weather.ipynb | Погодные данные для городов проведения матчей |

## sql/database/
| Файл | Назначение |
|---|---|
| 01_schema.sql | DDL 17 таблиц, включая `sofascore_player_id`, `xglab_player_id`, `sofascore_team_id`, `xglab_team_id` и `data_warnings` |
| 02_indexes.sql | 7 индексов, включая индексы внешних ID игроков и команд |
| 03_views.sql | 22 представления, включая V_Goalkeepers |
| 04_triggers.sql | 39 триггеров аудита и проверки целостности |

## sql/analytics/
Шесть SQL-кейсов: командная и индивидуальная статистика, EPV, игровые состояния, голевой вклад и трансферы.

В `Players` хранятся `sofascore_player_id` и `xglab_player_id`; в `Teams` — `sofascore_team_id` и `xglab_team_id`. `GoalkeeperStats` также содержит `goals_prevented`.

## ETL workflow
1. Подготовить исходные JSON SofaScore.
2. Сформировать PlayerStats XLSX; минуты игроков подтягиваются из xGLab API автоматически.
3. Вручную заполнить в PlayerStats XLSX позиции игроков, пенальти и карточки, затем импортировать файл в SQLite.
4. Загрузить MatchStats JSON напрямую в SQLite — без промежуточного XLSX.
5. xGLab ETL самостоятельно получает список матчей сезона через API, сопоставляет матчи с БД по внешним ID команд и датам, загружает метрики игроков и EPV.
6. Проверить data_warnings и использовать SQL views для аналитики.

Отдельный файл со списком матчей xGLab не требуется: его получает сам скрипт. Перед запуском ноутбука необходимо настроить путь к БД, лигу, маски JSON и UUID сезона xGLab.
