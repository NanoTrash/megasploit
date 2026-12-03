# Megasploit

Megasploit — рабочее название проекта с двумя самостоятельными, но взаимодополняющими направлениями:

1. **Metasploit Contributions** — исследование публично раскрытых уязвимостей и подготовка качественных Ruby-модулей для включения в официальный репозиторий [Rapid7 Metasploit Framework](https://github.com/rapid7/metasploit-framework).
2. **Megasploit Web** — developer workbench на Ruby on Rails для аналитика ИБ: создание и учёт Metasploit-модулей, сохранение и быстрое развёртывание лабораторий, vulnerable/patched-тестирование, сбор реальных evidence и подготовка upstream PR.

Проект создаётся для пользы сообщества ИБ, развития инженерной экспертизы и формирования проверяемого портфолио. Публикация PR не гарантирует merge: решение принимают maintainers Rapid7.

## Текущий статус

- **MVP: 2 проверенных модуля из 3.** Оба доступны вместе со стандартными модулями Metasploit и уже отправлены в Rapid7; merge ещё не выполнялся и не заявляется.
- [CVE-2026-3844 / Breeze](research/CVE-2026-3844.md) проверен и опубликован в `NanoTrash/metasploit-framework`; открыт [PR #22208 в Rapid7](https://github.com/rapid7/metasploit-framework/pull/22208). [PR notes](research/CVE-2026-3844-pr.md) и [pre-flight review](research/CVE-2026-3844-review.md) сохранены.
- [CVE-2026-25893 / FUXA](research/CVE-2026-25893.md) реализован и проверен на FUXA 1.2.9/1.2.10: active check подтверждает administrator JWT, vulnerable exploit даёт повторяемую command session, patched/insecure controls не создают session. Topic branch опубликована в `NanoTrash/metasploit-framework`, commit `51a097bc23`; открыт [PR #22219 в Rapid7](https://github.com/rapid7/metasploit-framework/pull/22219).
- [Web UI](web/README.md) включает сохранённые Compose-лаборатории и **Prepare lab**: запуск containers, ожидание target health, проверку listener ports и container-to-host callbacks с пошаговым статусом и автообновлением. Доступны Reset & clean и Reset & Stop. Quick verification presets генерируют готовые `msfconsole` команды с IP, портом, payload и callbacks.
- [Исходные определения лабораторий](labs/README.md) и текстовые console evidence хранятся непосредственно в Git в `labs/`. Registered labs используют эти tracked каталоги; volumes, logs, vendor archives и runtime-артефакты не публикуются.
- `/modules` содержит независимый раздел **Your modules** над стандартным framework catalog. Локальная библиотека хранится вне Metasploit checkout, поэтому branch switching/rebase/upstream update не удаляет собственные модули.
- Для каждого собственного модуля обязателен короткий `research/<CVE>-manual-verification.md`: запуск лаборатории в один клик, готовые команды `msfconsole` на странице лаборатории, vulnerable/patched checks, Reset & clean и личный sign-off автора.
- Проверены реальные Breeze/FUXA workflows, Prepare с reverse/HTTP callback probes, occupied-port negative, Reset & Stop, чистый upstream RPC с независимой библиотекой и стандартным `psexec`, UI runs и dashboard с отдельной БД Metasploit. Web CI: **119 RSpec examples, 0 failures**, RuboCop/Brakeman/dependency audits чистые.

Следующий development checkpoint: ручная приёмка Prepare lab пользователем, затем archive export/import для лабораторий отдельным этапом. Module Workspace начинается после этих двух lab-фич. Новые pushes и публикации в upstream выполняются только с разрешения пользователя; opened PR не означает acceptance или merge.

## С чего начать

1. [Устав проекта](docs/00-project-charter.md) — цели, границы, критерии успеха и допущения.
2. [Контрибуции в Metasploit](docs/01-metasploit-contributions.md) — актуальный процесс Rapid7, выбор кандидатов, Git workflow и PR checklist.
3. [Продукт и архитектура Web UI](docs/02-web-ui-product-architecture.md) — функциональность, UX, JSON-RPC интеграция, данные и безопасность.
4. [Дорожная карта и backlog](docs/03-roadmap-and-backlog.md) — этапы на 24 недели, первый sprint и Definition of Done.
5. [Инженерные стандарты](docs/04-engineering-and-operations.md) — репозитории, тестирование, CI, эксплуатация и портфолио.
6. [Риски и безопасная работа](docs/05-risks-and-safety.md) — правовые, исследовательские и эксплуатационные риски.
7. [Changelog](CHANGELOG.md) — реализованная функциональность, исправления и фактические проверки текущего developer preview.

Реализация Web UI: [`web/README.md`](web/README.md) — актуальные версии, настройка PostgreSQL и JSON-RPC, запуск, конфигурация и проверки.

Ручная проверка собственных модулей:

- [Breeze / CVE-2026-3844](research/CVE-2026-3844-manual-verification.md) — PHP Meterpreter, FileDropper cleanup, patched control и Reset & clean.
- [FUXA / CVE-2026-25893](research/CVE-2026-25893-manual-verification.md) — active JWT check, command session, patched/insecure controls, repeat и cleanup.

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

1. Сопровождать [PR #22208](https://github.com/rapid7/metasploit-framework/pull/22208) и [PR #22219](https://github.com/rapid7/metasploit-framework/pull/22219): проверить GitHub Actions, обработать CodeRabbit/reviewer feedback и при необходимости обновить evidence.
2. После ручной приёмки Prepare lab пользователем реализовать переносимые archive export/import для лабораторий; до отдельного sign-off эта фича не начинается.
3. Затем развивать Module Workspace: scaffold, diff между PR source и runtime-копией, sync, quality gates и PR packaging; после triage текущих review перейти к третьему модулю MVP.

Полный список задач и критерии выхода: [дорожная карта](docs/03-roadmap-and-backlog.md).

## База исследования

Документация подготовлена по официальным материалам Rapid7, проверенным 2 декабря 2026 года. Перед каждым новым PR необходимо повторно читать upstream `CONTRIBUTING.md`, `AGENTS.md` и acceptance guidelines: требования могут измениться.

Megasploit не является продуктом Rapid7 и не заявляет аффилиацию с Rapid7. До публичного релиза следует проверить название, оформление и лицензию проекта.
