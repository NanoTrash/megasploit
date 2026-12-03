# Megasploit

Megasploit — рабочее название проекта с двумя самостоятельными, но взаимодополняющими направлениями:

1. **Metasploit Contributions** — исследование публично раскрытых уязвимостей и подготовка качественных Ruby-модулей для включения в официальный репозиторий [Rapid7 Metasploit Framework](https://github.com/rapid7/metasploit-framework).
2. **Megasploit Web** — lab workbench для разработчика Metasploit-модулей: независимое хранение модулей и `lab.yml`, быстрые Prepare/Stop/Reset, проверка targets и callbacks, готовые настройки для `msfconsole` и сохранение evidence. Платформа убирает рутину вокруг лабораторий, но не заменяет консоль: уязвимость и patched control разработчик всегда проверяет вручную.

Проект создаётся для пользы сообщества ИБ, развития инженерной экспертизы и формирования проверяемого портфолио. Публикация PR не гарантирует merge: решение принимают maintainers Rapid7.

## Текущий статус

- **MVP: 2 проверенных модуля из 3.** Оба доступны вместе со стандартными модулями Metasploit и уже отправлены в Rapid7; merge ещё не выполнялся и не заявляется.
- [CVE-2026-3844 / Breeze](research/CVE-2026-3844.md) проверен и опубликован в `NanoTrash/metasploit-framework`; открыт [PR #22208 в Rapid7](https://github.com/rapid7/metasploit-framework/pull/22208). [PR notes](research/CVE-2026-3844-pr.md) и [pre-flight review](research/CVE-2026-3844-review.md) сохранены.
- [CVE-2026-25893 / FUXA](research/CVE-2026-25893.md) реализован и проверен на FUXA 1.2.9/1.2.10: active check подтверждает administrator JWT, vulnerable exploit даёт повторяемую command session, patched/insecure controls не создают session. Topic branch опубликована в `NanoTrash/metasploit-framework`, commit `51a097bc23`; открыт [PR #22219 в Rapid7](https://github.com/rapid7/metasploit-framework/pull/22219).
- [Web UI](web/README.md) включает сохранённые Compose-лаборатории и **Prepare lab**: запуск containers, ожидание target health, проверку listener ports и container-to-host callbacks с пошаговым статусом и автообновлением. Доступны Reset & clean и Reset & Stop. Quick verification presets генерируют готовые `msfconsole` команды с IP, портом, payload и callbacks.
- [Исходные определения лабораторий](labs/README.md) и текстовые console evidence хранятся непосредственно в Git в `labs/`. Registered labs используют эти tracked каталоги; volumes, logs, vendor archives и runtime-артефакты не публикуются.
- `/modules` содержит независимый раздел **Your modules** над стандартным framework catalog. Локальная библиотека хранится вне Metasploit checkout, поэтому branch switching/rebase/upstream update не удаляет собственные модули.
- Для каждого собственного модуля обязателен короткий `research/<CVE>-manual-verification.md`: запуск лаборатории в один клик, готовые команды `msfconsole` на странице лаборатории, vulnerable/patched checks, Reset & clean и личный sign-off автора.
- Проверены реальные Breeze/FUXA workflows, Prepare с reverse/HTTP callback probes, occupied-port negative, Reset & Stop, чистый upstream RPC с независимой библиотекой и стандартным `psexec`, UI runs и dashboard с отдельной БД Metasploit. Web CI: **125 RSpec examples, 0 failures**, RuboCop/Brakeman/dependency audits чистые.

Текущий lab workflow завершён: tracked `lab.yml`, **Load definitions**, **Prepare lab**, quick verification и Reset & Stop. Основной фокус дальше — удобство лабораторий и коротких инструкций для разработчика модулей и студентов, а не замена `msfconsole`. Новые pushes и публикации в upstream выполняются только с разрешения пользователя; opened PR не означает acceptance или merge.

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
- **Metasploit JSON-RPC** используется для live metadata, module catalog и состояния instance, а не как замена привычного `msfconsole`. Проверка модулей выполняется разработчиком вручную в консоли.
- Операции с лабораториями выполняются фоном: Prepare с health/callback checks, Stop, Restart, Reset & clean и Reset & Stop. Статус и результат сохраняются и не зависят от открытой страницы.
- Первые исследования ведутся только над публично раскрытыми уязвимостями в изолированной лаборатории. Новые уязвимости проходят coordinated disclosure до публикации кода.

## Планируемые результаты

- **Track A:** PR с Ruby-модулем и доказательствами тестирования, затем серия полезных контрибуций. Цель — merge, но внешний review не входит в контролируемые сроки.
- **Track B / beta MVP:** независимая библиотека модулей, source-controlled лаборатории, Load definitions, Prepare с явным статусом, quick presets и evidence. Этот этап реализован и проверен на Breeze/FUXA.
- **Дальше:** больше удобных лабораторий и коротких сценариев для разработчика и студентов, затем третий модуль после triage текущих review.
- **Возможное будущее:** VM-лаборатории через Proxmox и SSH, с Ansible для provisioning — только под конкретную учебную среду, без превращения Megasploit в BAS или замену `msfconsole`.

## Ближайшие действия

1. Сопровождать [PR #22208](https://github.com/rapid7/metasploit-framework/pull/22208) и [PR #22219](https://github.com/rapid7/metasploit-framework/pull/22219): проверить GitHub Actions, обработать CodeRabbit/reviewer feedback и при необходимости обновить evidence.
2. Использовать Git-backed lab discovery: `lab.yml` в `labs/` загружается кнопкой **Load definitions** без ZIP, дубликатов и запуска containers.
3. Дальше развивать удобство лабораторий и короткие developer/student workflows; после triage текущих review перейти к третьему модулю MVP.

Полный список задач и критерии выхода: [дорожная карта](docs/03-roadmap-and-backlog.md).

## База исследования

Документация подготовлена по официальным материалам Rapid7, проверенным 2 декабря 2026 года. Перед каждым новым PR необходимо повторно читать upstream `CONTRIBUTING.md`, `AGENTS.md` и acceptance guidelines: требования могут измениться.

Megasploit не является продуктом Rapid7 и не заявляет аффилиацию с Rapid7. До публичного релиза следует проверить название, оформление и лицензию проекта.
