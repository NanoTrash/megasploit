# Megasploit Web: продукт и архитектура

## Текущая реализация

Первый read-only вертикальный срез реализован в `web/`:

- Rails 8.1.4.1 / Ruby 3.4.13, PostgreSQL 17, Hotwire, importmap и Tailwind CSS.
- Rails authentication с signed sessions и login rate limiting; роли `viewer`, `operator`, `admin` присутствуют в модели пользователя.
- Dashboard с версией Metasploit, workspace/job/session counts и module preview.
- Каталог модулей с поиском и страница деталей: description, targets, notes, references, basic/advanced options. **Your modules** — canonical tracked библиотека в `modules/` внутри Megasploit Git; Rails и `msfconsole` читают её напрямую, она остаётся доступной при framework update или RPC outage.
- JSON-RPC adapter с фиксированным read-only allowlist, timeouts и TLS verification.
- Admin UI для одного `MsfInstance`: endpoint и CA file, write-only Bearer token с Active Record encryption, audit и приоритет сохранённой записи над environment fallback.
- RSpec, RuboCop, Brakeman, dependency audits и GitHub Actions с PostgreSQL service.
- Реальная проверка с Metasploit JSON-RPC, CSRF login/logout и browser screenshots подтверждают работающий срез.
- Controlled checks и lab-only exploits используют canonical module fullname, фиксированные callback/module options, idempotency key, RPC uuid, bounded result polling и durable results. Для session-based exploit успех требует фактической новой session; session metadata сохраняется и session закрывается. Произвольные RPC-опции и credentials в params не поддерживаются.
- Labs: source-controlled Compose definitions в `labs/` с `lab.yml` для repository discovery. **Load definitions** идемпотентно добавляет/обновляет labs и targets без container operations, дубликатов или удаления scope links. Project isolation, background start/stop/restart с operation token, live services, последние 100 log lines и vulnerable/patched targets с HTTP/TCP health. Reset & clean после явного `RESET` выполняет `down --volumes --remove-orphans` и повторный `up`, удаляя exploit artefacts и изменения данных. Helper services, например Breeze `payload`, останавливаются после Start/Restart/Reset и повторно перед UI exploit, освобождая callback-порты.
- **Prepare lab** запускает containers, ждёт все targets, проверяет listener ports через temporary sockets и container-to-host callback из `compose_service` vulnerable target. Шаги сохраняются в `operation_steps`, страница обновляется автоматически, а крупная **Lab status** панель сразу под header показывает running/ready/failed/stopped и прогресс N/4. **Ready for verification** появляется только после успеха всех проверок. Reset & Stop очищает и останавливает проект через отдельную CSRF-форму.
- Quick msfconsole verification presets сохраняются вместе с lab: module full name, check/exploit action и `NAME=value` options. UI подставляет RHOSTS/RPORT из target, добавляет `reload_all`, показывает четыре шага и копируемые блоки для vulnerable/patched. Для PHP Meterpreter документированы `getuid`/`sysinfo`, для command shell — обычные OS commands.
- Реальные Breeze 2.4.4/2.4.5 и FUXA 1.2.9/1.2.10 проверки подтвердили Start/Reset, свободный callback listener, sessions/command execution, patched controls и cleanup. Открыты upstream PR [#22208](https://github.com/rapid7/metasploit-framework/pull/22208) и [#22219](https://github.com/rapid7/metasploit-framework/pull/22219); merge не заявляется.

Это developer preview. Git-backed `lab.yml` discovery и Prepare реализованы. Ближайший фокус — удобство лабораторий и коротких developer/student workflows; возможные VM labs через Proxmox/SSH и Ansible рассматриваются только под конкретную среду. Актуальные команды находятся в `web/README.md`.

## 1. Продуктовая идея

Megasploit Web — workbench разработчика Metasploit-модулей, а не корпоративный control plane и не обёртка над текстовой консолью. Приложение должно помогать аналитику:

- перейти от advisory/CVE к scaffold модуля и документации в локальном Metasploit checkout;
- один раз сохранить лабораторию и быстро воспроизводить её vulnerable/patched цели;
- запускать check/exploit в lab, повторять сценарии и проверять cleanup;
- видеть реальный output, session evidence и причины неудач;
- подготовить достоверные Scenarios, diff и upstream PR без выдуманных результатов;
- превращать отлаженные процедуры в будущую автоматизацию анализа защищённости.

`msfconsole` остаётся инструментом разработчика и отладки. Web UI не стремится дублировать каждую команду.

## 2. Релизная функциональность

### v0.1 — Read-only foundation

- Email/password authentication, базовые роли и защищённая сессия.
- Подключение одного Metasploit instance с проверкой TLS и health status.
- Dashboard: доступность, версия, активные jobs/sessions, последние ошибки синхронизации.
- Каталог модулей: поиск, фильтры по типу/platform/rank, просмотр metadata.
- Read-only workspaces, jobs и sessions.
- Настройки retention и базовый audit событий приложения.
- Нет запуска exploit/auxiliary, интерактивных sessions и scheduler.

### v0.2 — Controlled execution

- Target scopes: разрешённые CIDR/hosts и ограничения портов/протоколов там, где применимо.
- Форма параметров модуля с типами, обязательными полями, defaults и описаниями.
- Запуск `module.check` и разрешённых auxiliary/exploit-модулей в background.
- Явное подтверждение state-changing запуска с отображением модуля, цели и побочных эффектов.
- Отслеживание job/uuid, результатов, остановка поддерживаемой задачи и сохранение истории.
- RBAC и per-scope authorization, concurrency limits и полный audit.
- Эксплуатация отключена конфигурацией по умолчанию до настройки scope и политики.

### v0.3 — Safe automation

- Runbooks из ограниченного набора поддерживаемых действий.
- Версионирование runbooks, dry-run и preview параметров.
- Approval gates перед state-changing шагами.
- Ограничение parallelism, stop conditions, timeout и ручная отмена.
- Scheduler только для явно одобренных неразрушающих проверок в первой версии.
- Уведомления и экспорт отчёта без секретов.

### v1.0 — Operational release

- Несколько instances и надёжная синхронизация после недоступности.
- Accessibility audit, обновляемый UI kit и законченная документация.
- Backup/restore, retention, monitoring, alerting и upgrade runbook.
- Security review, dependency scanning, integration/system tests и signed release process при наличии инфраструктуры.

### После v1.0

Интерактивные sessions, SSO/LDAP, организации, distributed workers и plugin SDK требуют отдельного design/security review и не входят в MVP.

## 3. UX и информационная архитектура

Основная навигация:

1. **Dashboard** — состояние системы и действия, требующие внимания.
2. **Modules** — поиск, фильтры, карточка модуля, metadata, документация и запуск по правам.
3. **Workspaces** — hosts/services/vulnerabilities в объёме, доступном через API.
4. **Runs** — очередь, активные/завершённые запуски, результат и связанные события.
5. **Sessions** — read-only список в MVP, без web terminal.
6. **Runbooks** — сценарии, версии, approvals и история применения.
7. **Scopes** — разрешённые цели и политики.
8. **Audit** — кто, когда, с какими параметрами и результатом инициировал действие.
9. **Settings** — пользователи, instances, secrets status, retention и политики.

Принципы дизайна:

- Спокойная тёмная тема, нейтральные поверхности и один акцентный цвет; статус никогда не кодируется только цветом.
- Светлая тема и responsive layout после стабилизации компонентов; desktop-first для рабочих таблиц.
- Единые component primitives: page header, status badge, filter bar, data table, detail panel, confirmation dialog, empty/error/loading states.
- Поиск и фильтры доступны с клавиатуры; заметные focus states, semantic HTML и WCAG AA contrast.
- В карточке запуска сначала видны цель, модуль, риск и обязательные параметры; advanced options скрыты по умолчанию.
- Длинные значения и console output не ломают layout. Output считается небезопасными данными и экранируется.
- Деструктивное подтверждение содержит конкретное действие и цель, а не универсальное «Are you sure?».
- Нет бесконечных spinner: отображаются последняя синхронизация, задержка и доступные действия.

До реализации подготовить low-fidelity wireframes для Dashboard, Module Details, New Run, Run Details и Runbook Editor. Сначала проверить сценарии на 3–5 пользователях или хотя бы провести самостоятельные task-based walkthroughs с записью результатов.

## 4. Архитектура

### ADR-001: модульный монолит и JSON-RPC

**Статус:** подтверждено read-only spike и реальной интеграцией с Metasploit JSON-RPC.

```text
Browser
   │ HTTPS / Hotwire
   ▼
Rails Web ───────────────┐
   │                     │
   ▼                     ▼
PostgreSQL          Background Jobs
(данные Megasploit)       │
                          ▼
                    Isolated RPC Adapter
                          │ HTTPS + Bearer token
                          ▼
                    Metasploit JSON-RPC
                          │
                          ▼
                    Metasploit / its DB
```

Решения:

- **Ruby on Rails modular monolith.** Домены разделяются namespace/service boundaries, но развёртываются как одно приложение. Микросервисы преждевременны.
- **Hotwire (Turbo + Stimulus).** Серверный рендеринг, Turbo Streams для изменения статусов; Stimulus только для локальной интерактивности. SPA не требуется.
- **PostgreSQL.** Основное хранилище приложения и, при выборе соответствующего queue backend, фоновых задач.
- **Background jobs.** Предпочтителен поддерживаемый Rails-native backend выбранной версии Rails, например Solid Queue. Redis/Sidekiq добавляется только при доказанной потребности.
- **JSON-RPC через HTTPS.** Поддерживает search/execution/results/jobs/sessions и `db.*` методы. MessagePack RPC — запасной вариант после сравнения.
- **REST Web Service — не основной execution API.** Он предназначен для взаимодействия с data models; не смешивать его назначение с JSON-RPC.
- **Нет прямых записей в базу Metasploit.** Состояние меняется через поддерживаемый API. Прямой read-only доступ рассматривается только как отдельный ADR при доказанных ограничениях RPC.
- **Нет `system`, backticks или shell wrapper для `msfconsole`.** Браузер не передаёт командную строку и произвольное имя RPC-метода.

Альтернативы: MessagePack RPC остаётся совместимой заменой внутри adapter; запуск resource scripts и прямой доступ к БД отклонены для MVP из-за более слабого контроля контракта и изоляции.

Официальные источники:

- [Metasploit JSON-RPC](https://docs.metasploit.com/docs/using-metasploit/advanced/RPC/how-to-use-metasploit-json-rpc.html)
- [Metasploit MessagePack RPC](https://docs.metasploit.com/docs/using-metasploit/advanced/RPC/how-to-use-metasploit-messagepack-rpc.html)
- [Metasploit Web Service](https://docs.metasploit.com/docs/using-metasploit/advanced/metasploit-web-service.html)
- [Rapid7 Acceptance Guidelines: automation belongs outside Framework](https://docs.metasploit.com/docs/development/maintainers/process/guidelines-for-accepting-modules-and-enhancements.html)

### ADR-002: сохранённая конфигурация одного instance

**Статус:** принято и реализовано в `web/`.

**Контекст:** environment variables достаточны для spike, но не дают управляемого admin workflow и не фиксируют изменения конфигурации в audit. Сохранять RPC token открытым текстом в PostgreSQL недопустимо.

**Решение:**

- В MVP существует не более одной записи `MsfInstance`; singleton enforcement подтверждён уникальным индексом БД, а не только валидацией Rails.
- Только administrator просматривает и изменяет endpoint, token и CA file. Токен шифруется через Active Record encryption и после записи не отображается; пустое поле при редактировании сохраняет текущее значение.
- Ключи шифрования поступают из environment или Rails credentials и обязательны при production boot. Локальные development/test defaults не предназначены для реальных секретов.
- Сохранённая запись имеет приоритет над `MSF_RPC_*` environment fallback. Создание, обновление и rotation токена фиксируются без token/ciphertext в audit metadata.
- HTTPS всегда проверяет сертификат. Custom CA задаётся путём к PEM-файлу на Rails host; отключение TLS verification не поддерживается.

**Последствия:** потеря ключей делает сохранённый токен нечитаемым, поэтому key backup/rotation обязательны в production runbook. Дамп БД содержит ciphertext и endpoint metadata и остаётся чувствительным. Переход на внешний secret manager или несколько instances потребует нового ADR; plaintext token и неявное смешивание нескольких источников конфигурации отклонены.

### ADR-003: developer-first workbench и лаборатории

**Статус:** принято; заменяет enterprise-first очерёдность предыдущего плана.

**Контекст:** продукт создаётся для скорости и удобства аналитика, который исследует новые публичные уязвимости, разрабатывает Metasploit-модули, проверяет их на воспроизводимых лабораториях и публикует качественные upstream PR. Расширенные RBAC/production-функции не сокращают этот путь.

**Решение:**

- Главный workflow: candidate/CVE → module workspace → saved lab → vulnerable/patched/repeat/cleanup verification → evidence → upstream PR.
- Первый инфраструктурный домен — сохранённые лаборатории с Docker Compose definition, managed services, targets и health/status. Управление Compose использует фиксированные операции и аргументы без shell-строки из браузера.
- Lab paths ограничены настроенным `MEGASPLOIT_LABS_ROOT`; цели ограничены loopback/private/link-local IP. Это базовая защита от случайного внешнего запуска, а не enterprise authorization system.
- `check` и позднее `exploit` предназначены для сохранённых lab targets. Session commands и capture реальных Scenarios допустимы внутри этого developer workflow; нынешнее отсутствие exploit execution описывает реализацию, а не долгосрочный продуктовый запрет.
- Существующие authentication, CSRF, encrypted token и output escaping сохраняются. Дальнейшие RBAC, multi-tenancy, secret manager, production compliance и scheduler откладываются до готовности developer workflow.
- Реализованный вертикальный срез: Labs catalog → register existing Compose lab → background start/stop/restart → service/target health → quick `msfconsole` preset с target IP/port и готовыми options → patched check → Reset & clean. Следующие slices: новые lab templates и улучшение developer/student UX.

**Последствия:** история запусков нужна прежде всего как воспроизводимое evidence, а не как корпоративный audit. Надёжность jobs остаётся важной для удобства, но не должна вытеснять Labs, module authoring, verification и PR export из ближайших итераций.

## 5. Граница интеграции

Весь RPC-доступ сосредоточен в отдельном адаптере, например `MsfIntegration::Client`. Контроллеры не знают JSON-RPC payloads.

Логический контракт адаптера:

- health/version и workspaces;
- search и подробные metadata модулей;
- check/execute;
- running stats/results/acknowledge;
- jobs/sessions и поддерживаемые stop operations.

На read-only spike необходимо подтвердить актуальные имена и форматы endpoints для metadata/options, а не проектировать формы по предположениям.

Подтверждённые официальной документацией методы включают `module.search`, `module.check`, `module.execute`, `module.running_stats`, `module.results`, `module.ack`, `job.list`, `session.list`, `session.stop`, `db.status` и `db.workspaces`.

### Правила клиента

- Небольшие connection/read timeouts, ограниченные retries только для безопасных read operations.
- Для execute не повторять запрос вслепую после неоднозначного timeout: сначала reconciliation по uuid/job id и состоянию Metasploit.
- TLS verification обязательна; self-signed certificate добавляется явно в trust store, а не отключает проверку глобально.
- Bearer token передаётся только в Authorization header, никогда в query string.
- Список разрешённых RPC-вызовов и валидация параметров находятся на сервере.
- В ответах Rails API/UI отсутствуют токены, произвольные внутренние stack traces и непроверенные RPC params.
- Совместимость фиксируется contract tests для поддерживаемых версий Metasploit.

### Жизненный цикл запуска

1. Пользователь выбирает модуль и цель; сервер повторно проверяет роль, scope и политику.
2. Создаётся `ModuleRun` с нормализованными параметрами и уникальным idempotency key.
3. Для state-changing действия фиксируется подтверждение пользователя и snapshot рисков модуля.
4. Background job вызывает RPC и сохраняёт `job_id`/`uuid`.
5. Отдельный polling/reconciliation процесс получает состояние с ограниченным backoff.
6. Результат и события сохраняются транзакционно; UI обновляется через Turbo Stream.
7. `module.ack` вызывается только после durable сохранения результата, чтобы не терять данные и не накапливать result resources в Metasploit.
8. При перезапуске приложения незавершённые записи сверяются с Metasploit. Неоднозначное состояние получает `unknown`, а не автоматически `failed` или повторный запуск.

Внутренние состояния: `queued`, `dispatching`, `running`, `completed`, `failed`, `cancel_requested`, `cancelled`, `unknown`. Пользовательские подписи не должны обещать успех до получения фактического результата.

## 6. Модель данных Megasploit

| Сущность | Назначение |
|---|---|
| `User` | Аутентификация и глобальный статус пользователя |
| `RoleAssignment` | Роль admin/operator/viewer и область полномочий |
| `MsfInstance` | Endpoint, TLS settings reference, версия и health; не сам plaintext token |
| `TargetScope` | Разрешённые сети/hosts, политики и владельцы |
| `WorkspaceMirror` | Ссылка на Metasploit workspace и время синхронизации |
| `ModuleSnapshot` | Кеш metadata/version для каталога и исторического контекста |
| `ModuleRun` | Кто/что/где запустил, параметры, uuid/job_id, состояние |
| `RunEvent` | Изменения состояния, timestamps и безопасные diagnostics |
| `MsfSessionSnapshot` | Исторический read-only снимок session, не Rails session |
| `Runbook` / `RunbookVersion` | Владелец, определение и неизменяемые опубликованные версии |
| `Approval` | Подтверждение конкретной версии и конкретного запуска |
| `AuditEvent` | Append-only действия пользователей и системы |

Секреты не сохранять в обычных текстовых колонках, params snapshots или logs. Токены instances хранятся через механизм шифрования Rails либо внешний secret store; выбор фиксируется ADR до v0.1. Encryption keys находятся вне БД и репозитория.

Hosts, services, vulnerabilities и loot принадлежат Metasploit. Megasploit хранит только необходимые ссылки/снимки, чтобы не создавать второй несогласованный источник истины.

## 7. Модель безопасности

### Обязательные controls до первого execution

- **RBAC:** admin управляет конфигурацией, operator запускает разрешённые действия, viewer только читает.
- **Server-side scope enforcement:** любое целевое значение проверяется при создании и повторно перед dispatch. Нельзя полагаться на disabled fields или JavaScript.
- **Корректный парсинг адресов:** IPv4/IPv6, CIDR, hostname resolution и повторная проверка resolved address. Не использовать строковый prefix как проверку сети.
- **Policy by module/action:** тип модуля и риск учитываются отдельно; exploit включён только явной политикой.
- **Подтверждение:** перед state-changing действием показываются модуль, цель, payload-related настройки при наличии, заявленные side effects и scope.
- **Allowlist операций:** нет generic RPC endpoint, произвольного console и автоматической цепочки модулей.
- **Rate/concurrency limits:** глобальные, per-instance и per-user; ограничение размера output и количества целей.
- **Audit:** аутентификация, изменение scope/политик, запуск/остановка, approval и выгрузки фиксируются без секретов.
- **Web security:** Rails CSRF, secure cookies, CSP, escaping untrusted output, защита от clickjacking и безопасные redirects.
- **Network isolation:** RPC слушает loopback или выделенную private network; не публикуется напрямую в интернет.
- **Secrets:** rotation, минимальные права, redaction logs и запрет попадания токенов в exceptions/audit.

### Дополнительные controls для runbooks

- Неизменяемая опубликованная версия; изменение runbook не меняет уже одобренный запуск незаметно.
- Approval привязан к версии, параметрам, scope и сроку действия.
- Нет неявного расширения scope при hostname resolution или пользовательском вводе.
- Scheduler не может обходить RBAC/approval; отозванный scope блокирует будущие запуски.
- Stop condition и ручная отмена видны оператору.

## 8. Нефункциональные требования

- MVP: одна команда, один instance, до 5 одновременных module runs по умолчанию; лимит настраивается после нагрузочной проверки.
- Каталог модулей кешируется с версией instance и ручной/автоматической инвалидацией.
- Все сетевые вызовы имеют timeouts; деградация Metasploit не блокирует Rails web процесс.
- Состояние runs доступно после deploy/restart; workers поддерживают graceful shutdown.
- Часовые пояса хранятся в UTC, отображаются локально.
- Retention и удаление result/output настраиваются; audit удаляется только по отдельной политике.
- Логи структурированы, содержат correlation ID и не содержат RPC Authorization, target credentials или session secrets.

## 9. Проверка архитектуры

### Read-only spike

На реальном лабораторном Metasploit:

- запустить JSON-RPC с authentication и TLS;
- выполнить health, search, metadata/options и workspaces запросы;
- проверить invalid token, expired/self-signed certificate behavior, timeout и большой ответ;
- записать фактические request/response schemas без секретов;
- сравнить JSON и MessagePack только если JSON-RPC не покрывает потребности.

### v0.1 acceptance

- Пользователь входит, добавляет instance без сохранения токена в открытом виде и видит реальные modules/workspaces.
- Недоступность RPC даёт понятный статус и не роняет приложение.
- Contract tests и одна реальная integration проверка выполняются в CI или документированном лабораторном pipeline.

### v0.2 acceptance

- Operator не может запустить модуль вне scope или поднять свои права через params.
- Успешный check, patched/negative result, RPC timeout, restart worker и остановка задачи проверены на лабораторном instance.
- Повторный HTTP request не создаёт нежелательный второй запуск.
- Audit позволяет восстановить картину действия без раскрытия секретов.

## 10. Что не оптимизируем заранее

- Собственный RPC protocol, GraphQL, микросервисы и Kubernetes.
- Отдельный frontend framework и сложный client-side state.
- Универсальный DSL для произвольных действий.
- Масштабирование на сотни instances до появления соответствующих пользователей и замеров.

Сначала — надёжный вертикальный срез: login → instance → module search → controlled check → durable result → audit.
