# Практическая работа № 2. Способы хранения данных

Тема: хранение журналов событий и телеметрии корпоративной ИТ-инфраструктуры.

Программа считывает события из PostgreSQL (Supabase) через REST API и из локального файла events.json. Результаты отображаются в браузере. Данные учебные.

## Онлайн-версия (GitHub Pages)

В Settings → Pages выберите Deploy from a branch, ветку main и папку /(root), затем Save. Адрес сайта: https://bosinnenjoyer123123.github.io/Practice-2-5semester/ . Веб-страница index.html запрашивает данные PostgreSQL через REST API и читает events.json по HTTP, автоматически повторяя запросы через 5 секунд после их завершения. PHP и локальный сервер не требуются. Файл JSON хранится в репозитории; его изменения появляются на сайте после публикации GitHub Pages.

## Запуск
Windows 10/11: скачайте репозиторий, распакуйте его и запустите `start.cmd`. Используется Windows PowerShell 5.1, дополнительные библиотеки не нужны. Для PostgreSQL нужен интернет. При запуске программа получает актуальные данные, а не подставляет сохранённые результаты.

## Веб-сайт с автообновлением (PHP)

Требуется PHP 7.3 или новее с HTTPS (cURL либо OpenSSL и allow_url_fopen). В папке проекта выполните:

```cmd
php -S 127.0.0.1:8000 -t public
```

Откройте http://127.0.0.1:8000/ в браузере. Каждые 5 секунд страница перечитывает events.json и запрашивает события из Supabase. Для остановки сервера нажмите Ctrl+C. Вариант start.cmd сохранён для компьютеров без PHP.

## Реляционная модель в 3НФ

```mermaid
erDiagram
    devices ||--o{ log_events : generates
    devices ||--o{ telemetry : provides
    metric_types ||--o{ telemetry : defines
    log_events ||--o{ analysis_results : analyzed
    devices {
        uuid id PK
        inet ip_address UK
        text name
        text platform
        text collection_method
    }
    log_events {
        uuid id PK
        uuid device_id FK
        timestamptz occurred_at
        text severity
        text source
        text message
    }
    metric_types {
        text metric_name PK
        text unit
    }
    telemetry {
        uuid id PK
        uuid device_id FK
        text metric_name FK
        timestamptz measured_at
        float metric_value
    }
    analysis_results {
        uuid id PK
        uuid log_event_id FK
        text model_name
        text risk_level
        text summary
    }
```

Диаграмма содержит основные атрибуты; полный состав полей приведён в schema.sql.

- 1НФ: поля содержат одиночные значения в пределах принятой модели. JSONB-поля raw_data и labels трактуются как непрозрачные исходные данные, не как наборы повторяющихся реляционных атрибутов.
- 2НФ: неключевые атрибуты зависят от полного кандидатного ключа; составных кандидатных ключей в данной модели нет.
- 3НФ: справочная информация хранится отдельно, характеристики устройства не дублируются в событиях и телеметрии. Единица измерения определяется типом метрики, поэтому перенесена из telemetry в metric_types.

До нормализации: telemetry.id → metric_name → unit. После нормализации: telemetry.id → metric_name, metric_types.metric_name → unit. Название метрики в telemetry служит внешним ключом. Предполагается, что для каждой метрики закреплена одна единица измерения, а платформа не определяет единственный протокол сбора. При этих предметных зависимостях модель соответствует 3НФ.

## Файлы
- public/index.php — PHP-сайт с автоматическим обновлением.
- app.ps1 — запрос к API, чтение JSON и формирование HTML.
- start.cmd — запуск.
- events.json — локальное файловое хранилище.
- template.html — веб-интерфейс.
- schema.sql — полная нормализованная схема для новой базы.
- setup.sql — заполнение демонстрационными данными и права чтения.
- normalize.sql — миграция старой схемы с четырьмя таблицами; уже выполнена в рабочей БД.

В клиенте используется только публикуемый ключ Supabase. RLS разрешает анонимное чтение трёх учебных событий и только разрешённых столбцов. Остальные данные недоступны. Интерфейс предназначен для чтения.
