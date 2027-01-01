# Football Data Analytics Platform

Персональный проект по сбору, подготовке, хранению и анализу футбольной статистики РПЛ и АПЛ с использованием **PostgreSQL 17 / Supabase, SQL, Python, REST API и Metabase**.

Проект начался в 2020 году с Excel-таблицы и постепенно вырос в реляционную аналитическую платформу. Сейчас обе лиги находятся в одном проекте Supabase, в отдельных схемах `rpl` и `epl`. Старые материалы SQLite перенесены в `archive/sqlite/` и сохранены только как архив предыдущей реализации.

## Актуальная архитектура

- **База данных:** PostgreSQL 17 на Supabase; схемы `rpl` и `epl`.
- **Основной ETL:** [`python/direct_postgresql_etl.py`](python/direct_postgresql_etl.py) загружает PlayerStats и MatchStats из SofaScore, а метрики xGLab получает напрямую через API.
- **Погода:** [`python/weather.ipynb`](python/weather.ipynb) обновляет погодные данные матчей в PostgreSQL. Используется Colab Secret `DATABASE_URL`, при запуске выбирается схема `rpl` или `epl`.
- **SQL-структура:** снимки PostgreSQL находятся в [`sql/postgresql/`](sql/postgresql/), скрипты представлений для Supabase — в [`sql/supabase/`](sql/supabase/).
- **Аналитика:** дашборды Metabase и визуализации Python.

## Процесс подготовки данных

1. Подготовить исходные JSON-файлы SofaScore.
2. Разобрать PlayerStats в XLSX, затем вручную проверить и заполнить позиции игроков, пенальти и карточки.
3. Загрузить заполненный XLSX с PlayerStats в выбранную схему PostgreSQL.
4. Загружать MatchStats из JSON напрямую в PostgreSQL — без промежуточного XLSX.
5. Получать список матчей и метрики игроков xGLab напрямую через API и сохранять EPV.
6. Проверять качество данных и использовать представления PostgreSQL для аналитики в Python и Metabase.

Для сопоставления источников используются `sofascore_player_id` и `xglab_player_id` в Players, а также `sofascore_team_id` и `xglab_team_id` в Teams.

## База данных

В проекте Supabase две схемы: `rpl` и `epl`. В каждой — 17 таблиц и 22 аналитических представления (снимок на 31 декабря 2026 года; состав данных и число объектов могут меняться).

- [Структура EPL](sql/postgresql/epl_structure_snapshot.sql)
- [Структура RPL](sql/postgresql/rpl_structure_snapshot.sql)
- [Представления EPL](sql/postgresql/epl_views_snapshot.sql)
- [Представления RPL](sql/postgresql/rpl_views_snapshot.sql)
- [SQL-скрипты представлений Supabase](sql/supabase/)

SQL-снимки документируют текущую базу, но не являются полной самостоятельной последовательностью миграции. Сама база и учётные данные в репозиторий не добавляются. Не публикуйте секреты и строку подключения Supabase.

## Аналитические отчёты

### Обзор команды
![Обзор команды](dashboards/team_review.png)

### Сравнение команд
![Сравнение команд](dashboards/teams_comparison.png)

### Радар игроков
![Радар игроков](dashboards/two%E2%80%91player%20radar.png)

Ноутбуки Match Report и Radar временно убраны из активной папки Python: PostgreSQL-версии будут добавлены после получения и проверки обновлённых файлов.

## Структура репозитория

Подробное описание папок и файлов: [PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md). Исторические материалы SQLite сохранены в [`archive/sqlite/`](archive/sqlite/).

## Источники данных

SofaScore, xGLab, Understat и Transfermarkt. Доступность данных и условия их использования определяются соответствующими поставщиками.

## О проекте

Самостоятельный долгосрочный учебно-практический проект и портфолио, демонстрирующий навыки проектирования реляционных баз данных, SQL-аналитики, ETL, проверки качества данных и визуализации.
