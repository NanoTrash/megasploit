# Megasploit

Megasploit — рабочее название проекта с двумя самостоятельными, но взаимодополняющими направлениями:

1. **Metasploit Contributions** — исследование публично раскрытых уязвимостей и подготовка качественных Ruby-модулей для включения в официальный репозиторий [Rapid7 Metasploit Framework](https://github.com/rapid7/metasploit-framework).
2. **Megasploit Web** — developer workbench на Ruby on Rails для аналитика ИБ: создание и учёт Metasploit-модулей, сохранение и быстрое развёртывание лабораторий, vulnerable/patched-тестирование, сбор реальных evidence и подготовка upstream PR.

Проект создаётся для пользы сообщества ИБ, развития инженерной экспертизы и формирования проверяемого портфолио. Публикация PR не гарантирует merge: решение принимают maintainers Rapid7.

> Статус: модуль [CVE-2026-3844](research/CVE-2026-3844.md) проверен и опубликован в `NanoTrash/metasploit-framework`; [PR draft](research/CVE-2026-3844-pr.md) и [pre-flight review](research/CVE-2026-3844-review.md) готовы, но PR в Rapid7 ещё не открыт. UI на Rails реализован в [`web/`](web/README.md): сохранённые Compose-лаборатории, start/stop/restart, Reset & clean с заменой volumes, vulnerable/patched targets и lab-only check/exploit с session evidence. Breeze 2.4.4 успешно эксплуатируется из UI с последующим cleanup; patched 2.4.5 остаётся negative control. Следующий этап — archive export/import, Module Workspace и PR packaging. Никакие изменения не публикуются в GitHub без явного разрешения пользователя.

## С чего начать

1. [Устав проекта](docs/00-project-charter.md) — цели, границы, критерии успеха и допущения.
2. [Контрибуции в Metasploit](docs/01-metasploit-contributions.md) — актуальный процесс Rapid7, выбор кандидатов, Git workflow и PR checklist.
3. [Продукт и архитектура Web UI](docs/02-web-ui-product-architecture.md) — функциональность, UX, JSON-RPC интеграция, данные и безопасность.
4. [Дорожная карта и backlog](docs/03-roadmap-and-backlog.md) — этапы на 24 недели, первый sprint и Definition of Done.
5. [Инженерные стандарты](docs/04-engineering-and-operations.md) — репозитории, тестирование, CI, эксплуатация и портфолио.
6. [Риски и безопасная работа](docs/05-risks-and-safety.md) — правовые, исследовательские и эксплуатационные риски.

Реализация Web UI: [`web/README.md`](web/README.md) — актуальные версии, настройка PostgreSQL и JSON-RPC, запуск, конфигурация и проверки.

Ручная проверка первого модуля: [`research/CVE-2026-3844-manual-verification.md`](research/CVE-2026-3844-manual-verification.md) — пошаговые команды, ожидаемые результаты, negative controls и cleanup.

Рабочие шаблоны:

- [Карточка кандидата на модуль](docs/templates/module-candidate.md)
- [Проверка готовности PR в Metasploit](docs/templates/pr-readiness-checklist.md)

## Ключевые решения

- Форк `metasploit-framework` и приложение `megasploit` живут в **разных Git-репозиториях**. Это сохраняет нормальный upstream workflow и не смешивает лицензии, зависимости и релизные циклы.
- В Rapid7 отправляется завершённый модуль, а не изолированный PoC: код на Ruby, документация, воспроизводимая лаборатория, реальные результаты проверок и чистые `RuboCop`/`msftidy`.
- Один PR — один модуль, bug fix или связанное логическое изменение. Без массовых и шаблонных PR.
- Web UI — модульный Rails-монолит с Hotwire, PostgreSQL и фоновыми задачами. Тяжёлая SPA на первом этапе не нужна.
- Основной канал управления — **Metasploit JSON-RPC через HTTPS**. REST Web Service используется только при необходимости работы с его data models; прямой доступ приложения к базе Metasploit и запуск shell-команд не являются основой интеграции.
- Выполнение модулей всегда асинхронно, с ограничением scope, проверкой прав, явным подтверждением опасных действий и аудитом.
- Первые исследования ведутся только над публично раскрытыми уязвимостями в изолированной лаборатории. Новые уязвимости проходят coordinated disclosure до публикации кода.

## Планируемые результаты

- **Track A:** первый полноценный PR с Ruby-модулем и доказательствами тестирования, затем серия полезных контрибуций. Цель — merge, но внешний review не входит в контролируемые сроки.
- **Track B / v0.1:** аутентификация, dashboard, подключение одного Metasploit instance, поиск модулей и read-only просмотр workspaces/jobs/sessions.
- **Track B / v0.2:** контролируемый запуск `check`, auxiliary и exploit-модулей в утверждённом scope, отслеживание результатов и аудит.
- **Track B / v0.3:** runbooks, approval gates, уведомления и ограниченное планирование неразрушающих задач.
- **Track B / v1.0:** стабильный релиз, hardening, резервное копирование, документация развёртывания и безопасная демонстрация.

## Ближайшие действия

1. Настроить отдельный fork и developer environment Metasploit по `.ruby-version` upstream.
2. Выбрать один небольшой первый PR для знакомства с review и трёх кандидатов на будущий модуль.
3. Параллельно подготовить wireframes Web UI, threat model и read-only JSON-RPC spike.
4. Начинать Rails MVP только после проверки RPC-интеграции на реальном Metasploit в лаборатории.

Полный список задач и критерии выхода: [дорожная карта](docs/03-roadmap-and-backlog.md).

## База исследования

Документация подготовлена по официальным материалам Rapid7, проверенным 2 декабря 2026 года. Перед каждым новым PR необходимо повторно читать upstream `CONTRIBUTING.md`, `AGENTS.md` и acceptance guidelines: требования могут измениться.

Megasploit не является продуктом Rapid7 и не заявляет аффилиацию с Rapid7. До публичного релиза следует проверить название, оформление и лицензию проекта.
