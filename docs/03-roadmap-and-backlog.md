# Дорожная карта и backlog

## Текущий статус

Первый вертикальный MVP выполнен вне исходной последовательности этапов, чтобы проверить research → lab → module → verification до начала Rails UI:

- Выбран и задокументирован [CVE-2026-3844](../research/CVE-2026-3844.md); duplicate search на момент реализации не выявил существующего модуля или PR.
- Подняты отдельные WordPress/MariaDB containers с Breeze 2.4.4 и 2.4.5; исходный PoC воспроизведён на обеих версиях.
- Создан `exploit/unix/webapp/wp_breeze_gravatar_upload` и документация в topic branch `module/cve-2026-3844-breeze-gravatar-upload`.
- Подтверждены PHP Meterpreter, выполнение команды в сессии, patched negative control, повторный запуск, FileDropper cleanup и unreachable target behavior.
- Ruby syntax, RuboCop, msftidy, msftidy_docs пройдены.
- Topic branch Breeze опубликована в `NanoTrash/metasploit-framework`; итоговые commits `f8bbae756c`, `7773d4f3eb` и `9b4c8a6aa5`. Дополнительный [pre-flight review](../research/CVE-2026-3844-review.md) исправил PR template, переносимость lab и failure paths.
- Открыт [PR #22208 в Rapid7](https://github.com/rapid7/metasploit-framework/pull/22208) с reviewer steps, реальным evidence, untested limits и AI disclosure. Текущее действие — проверять GitHub Actions и сопровождать review. Merge ещё не выполнялся и не заявляется.
- Второй вклад [CVE-2026-25893 / FUXA](../research/CVE-2026-25893.md) реализован в topic branch `module/cve-2026-25893-fuxa-heartbeat-rce` от `upstream/master` `9dac7347a9` и опубликован в `NanoTrash/metasploit-framework`, commit `51a097bc23`. Подтверждены independent baseline, active check с фактическим admin JWT, command session/root и `id`/`pwd`, patched forced-run `no-access` без session, insecure/wrong/unreachable controls и повторный запуск. Автор вручную повторил основной сценарий и сохранил screenshot evidence. Syntax, RuboCop, msftidy, msftidy_docs и diff check пройдены; открыт [PR #22219 в Rapid7](https://github.com/rapid7/metasploit-framework/pull/22219). Для MVP готовы **2 из 3 модулей**; третий начинается после следующего platform increment и triage текущих review.
- Rails read-only срез и controlled checks реализованы в `web/`: authentication, live dashboard, module search/details, target scopes, background `module.check`, durable results и audit. Добавлена admin-конфигурация одного `MsfInstance` с зашифрованным токеном, TLS settings и environment fallback. Проверены реальные RPC, browser workflows, scope/confirmation negatives и security tooling. Перед production остаются hardening, deployment, key rotation и reconciliation.
- Labs реализованы как основной developer workflow: Compose registration, path containment, private-only targets, background start/stop/restart, live `ps`, logs, HTTP/TCP health и lab-only check/exploit. **Prepare lab** запускает containers, ждёт все targets, проверяет listener ports и container-to-host callback, сохраняет пошаговый статус и показывает **Ready for verification** только после всех проверок. Страница автообновляется во время operation. Quick presets генерируют готовые `msfconsole` команды; Reset & clean и Reset & Stop используют независимые CSRF-подтверждённые формы. Breeze и FUXA Prepare, negative occupied-port, callback и Reset & Stop проверены через UI. Source-controlled определения Breeze/FUXA и текстовые evidence хранятся в `labs/` и используются для запуска. Вместо ZIP export/import реализовано Git-backed discovery: `lab.yml` загружается через **Load definitions** идемпотентно и без container operations. Основной приоритет — удобство лабораторий и коротких инструкций для разработчика модулей и студентов.
- Следующий этап по Track A: сопровождение PR #22208/#22219, GitHub Actions и замечаний reviewers. Git-backed `lab.yml` discovery и Prepare lab завершены и проверены пользователем. По Track B приоритет — удобство лабораторий и коротких developer/student workflows, evidence и PR packaging. Никакие новые git push/publish не выполняются без явного разрешения пользователя.

### Актуальный developer-first порядок

1. **Labs для разработчика модулей:** хранение `lab.yml` и модулей, Load definitions, Prepare, Stop/Restart, Reset & clean/Stop, явные статусы и короткие инструкции.
2. **Verification в `msfconsole`:** готовые target/payload/callback options, vulnerable/patched проверки, repeat/cleanup и текстовые evidence.
3. **Upstream:** checklist, реальные Scenarios, PR description и публикация только по явному действию пользователя.
4. **Следующие модули и учебные лаборатории:** развитие текущего developer/student workflow без замены `msfconsole`.
5. **Возможное будущее:** Proxmox VM labs через SSH и Ansible для provisioning — только при появлении конкретной VM-среды.

Базовые controls ограничены local authentication, CSRF, escaping, encrypted token и lab-only targets. Дальнейшие RBAC, multi-tenancy, production secret management/compliance, enterprise audit и scheduler не входят в ближайшие задачи. Существующие реализации этих базовых controls сохраняются без дополнительного усложнения.

## 1. Подход

Два track развиваются параллельно, но не связываются искусственно:

- Metasploit PR не зависит от готовности Web UI.
- Web UI использует официальные модули через RPC и не требует merge собственных модулей.
- Внешняя задержка review не останавливает разработку приложения.
- Новый крупный модуль не начинается, если предыдущий требует активной доработки.

План рассчитан на 24 недели и уточняется после первых двух недель. Это timeboxes, а не обещание сроков merge или публичного релиза.

## 2. Этапы

| Этап | Track A — Metasploit | Track B — Web UI | Критерий выхода |
|---|---|---|---|
| **M0, недели 1–2: Foundation** | Fork, Ruby по `.ruby-version`, bundle, hooks, lab; повторное чтение правил | Wireframes, threat model, RPC ADR, окружение разработки | Воспроизводимые environment notes; выбран первый небольшой PR; RPC запущен локально |
| **M1, недели 3–6: Discovery** | Contribution 0 в review; shortlist трёх модулей и выбор одного | Read-only JSON-RPC spike; Rails skeleton, auth и design primitives | PR имеет полное описание/evidence; spike подтверждает реальные RPC schemas |
| **M2, недели 7–12: Vertical slices** | Лаборатория, модуль, docs, локальные проверки; PR готов/отправлен | v0.1: instance, catalog, workspaces, read-only jobs/sessions | Реальный модуль проверен на vulnerable/patched; read-only UI работает end-to-end |
| **M3, недели 13–16: Controlled execution** | Исправления review; поддержка PR | v0.2: scopes, RBAC, запуск check/module, durable results, audit | Security checklist пройден; успешные и негативные RPC сценарии проверены |
| **M4, недели 17–20: Automation** | Следующий focused contribution по итогам ретроспективы | v0.3: runbooks, approvals, limits, notifications | Runbook нельзя выполнить вне scope/без требуемого approval |
| **M5, недели 21–24: Hardening** | Продолжение review, поддержка и публикация итогов | v1.0 RC: recovery, retention, backup, accessibility, docs, demo | Staging acceptance, release candidate и честно опубликованные результаты |

Если модуль оказался невоспроизводимым, Track A возвращается к выбору кандидата без переноса слабого PoC в PR. Если execution UI не проходит security controls, выпускается read-only версия без ослабления требований.

## 3. Первый sprint: конкретные действия

Приоритет первых задач на M0:

### Организация

- [ ] **ORG-001.** Создать GitHub Project с полями `Track`, `Priority`, `Status`, `Milestone` и вести работу через небольшие issues.
- [ ] **ORG-002.** Определить видимость Megasploit repo, проверить рабочее название/отсутствие заявления аффилиации и выбрать лицензию до публикации кода.
- [ ] **ORG-003.** Завести weekly log: сделано, доказано, заблокировано, следующий результат.

### Track A

- [ ] **MSF-001.** Создать личный fork Rapid7 и клонировать его в `/home/lolkek/git/metasploit-framework`; настроить `origin`/`upstream`.
- [ ] **MSF-002.** Установить Ruby по актуальному `.ruby-version`, выполнить `bundle install`, hooks и smoke-check среды.
- [ ] **MSF-003.** Подготовить изолированную lab network, VM snapshots и правило запрета внешних целей.
- [ ] **MSF-004.** Найти один маленький Contribution 0: документация, focused test/bug fix или одна модернизация; проверить дубликаты до начала.
- [ ] **MSF-005.** Заполнить три карточки кандидатов по шаблону, оценить и выбрать основной/запасной вариант. Не писать модуль до прохождения фильтров.

### Track B

- [ ] **WEB-001.** Описать пять ключевых user journeys и подготовить wireframes Dashboard, Module Details, New Run, Run Details, Settings.
- [ ] **WEB-002.** Провести threat modeling для browser → Rails → RPC → Metasploit и записать trust boundaries.
- [ ] **WEB-003.** Запустить Metasploit JSON-RPC только в lab/private network с token и TLS; задокументировать фактические responses.
- [ ] **WEB-004.** Реализовать минимальный Ruby read-only client spike с timeouts и redaction; без Rails UI и без execution.
- [ ] **WEB-005.** После успешного spike создать Rails app на поддерживаемой stable версии, PostgreSQL, RSpec и базовый CI.

Немедленный порядок: `MSF-001` и `WEB-001` можно начать параллельно; `WEB-005` зависит от `WEB-003/004`.

## 4. Backlog Track A

### P0 — необходимо для первого PR

- **A-ENV:** developer environment, lab и документированные версии.
- **A-DISC:** candidate screening, duplicate search, issue assignment и источники.
- **A-LAB:** vulnerable/patched setup и матрица поведения.
- **A-MODULE:** один Ruby-модуль с metadata, check и Framework APIs.
- **A-DOCS:** документация модуля и реальные scenarios.
- **A-VERIFY:** RuboCop, msftidy, docs lint, relevant specs, functional evidence.
- **A-PR:** полное описание, unchecked reviewer steps, фактические результаты и AI disclosure.

### P1 — качество и продолжение

- RSpec для нового reusable library/helper.
- Повторные запуски и cleanup, если модуль создаёт artefacts.
- Дополнительный target только после реального теста.
- Исправления review и актуализация ветки без несвязанных изменений.
- Contribution 0 и помощь в testing/review чужих PR.

### P2 — после первого стабильного цикла

- Второй модуль или shared protocol library.
- Модернизация связанных модулей одним pattern за PR.
- Публичная техническая статья с архитектурой исследования и sanitized evidence.

## 5. Backlog Track B

### P0 — v0.1

- Rails app, PostgreSQL, конфигурация через environment/credentials без секретов в Git.
- Authentication, password reset policy, базовые роли и authorization tests.
- `MsfInstance` и зашифрованный/внешний secret reference.
- JSON-RPC adapter, timeouts, TLS verification, redaction и structured errors.
- Module search/details и workspace read model.
- Read-only jobs/sessions и health dashboard.
- Audit конфигурационных действий.
- Component primitives и доступные empty/error/loading states.
- Contract tests + реальная read-only integration.

### P0 — перед v0.2 execution

- TargetScope, server-side enforcement и authorization для каждого запуска.
- ModuleRun state machine, idempotency, background dispatch и reconciliation.
- Confirmation UI и policy gates для exploit/state-changing действий.
- Результаты, acknowledgement после durable save и ограничение размера output.
- Concurrency/rate limits, audit и cancellation.
- Негативные security/system tests: вне scope, чужой scope, replay, timeout, restart.

### P1 — v0.3

- Runbook editor ограниченных действий и схема параметров.
- Версии, dry-run, approvals, stop conditions и ручная отмена.
- Scheduler только для одобренных неразрушающих действий.
- Notifications и sanitized report export.
- Несколько instances после проверки изоляции конфигурации и токенов.

### P1 — v1.0

- Backup/restore drill, retention, monitoring и alerting.
- Accessibility, browser/system tests и performance check основных списков.
- Dependency update policy, security scan и release checklist.
- Установка, upgrade, troubleshooting и безопасная demo-лаборатория.

### P2 — отдельные ADR и product discovery

- Интерактивный web terminal/session IO.
- SSO/LDAP, organizations и сложная multi-tenancy.
- Distributed workers, high availability и Kubernetes.
- Plugin SDK и внешний публичный API.

## 6. Definition of Ready

Задачу можно брать в реализацию, когда:

- сформулирован пользовательский/технический результат и он входит в текущий milestone;
- известны зависимости, риски и объём небольшого PR;
- есть acceptance criteria и способ проверки;
- для модуля заполнена карточка, пройден duplicate filter и известна лаборатория;
- для execution UI описаны authorization, scope, failure states и audit;
- не требуется смешивать несколько модулей или несвязанных изменений.

## 7. Definition of Done

### Для Metasploit contribution

- Актуальные upstream требования перечитаны; diff сфокусирован.
- Код и документация соответствуют текущим conventions.
- Все указанные локальные проверки выполнены, результаты сохранены честно.
- Vulnerable/patched/negative scenarios проверены либо ограничения явно указаны.
- PR содержит actionable reviewer steps, evidence и AI disclosure.
- CI проверен, замечания обработаны; статус не завышен.
- Merge отмечается только после фактического merge.

### Для Web UI

- Реализован вертикальный пользовательский сценарий, включая ошибки и пустые состояния.
- Authorization и безопасность проверяются на сервере и покрыты негативными тестами.
- Unit/contract/integration/system тесты соответствуют риску изменения и проходят.
- Нет секретов и чувствительного output в репозитории, screenshots и logs.
- Документация и миграции/upgrade notes обновлены.
- Реальная RPC integration проверена для изменений адаптера; одни mocks недостаточны.

## 8. Ритм работы и отчётность

Еженедельно:

- один демонстрируемый результат по каждому активному track;
- обновление блокеров и сроков ответа на review;
- проверка, что работа не расширяет MVP;
- review открытых secrets/security/dependency issues;
- короткая ретроспектива: что замедлило исследование, RPC или UX.

Метрики:

- число воспроизводимых candidates и процент отклонённых до реализации;
- lead time локальной готовности PR и время ответа на review отдельно;
- количество review rounds по причинам, а не как оценка личности;
- прохождение end-to-end сценариев UI и security negative tests;
- должен ли оператор вмешиваться вручную для восстановления runs после сбоя;
- фактические merged contributions и releases без подмены этих статусов opened PR.

## 9. Главные зависимости

- Доступность уязвимого ПО и качественного advisory.
- Время и обратная связь maintainers Rapid7.
- Стабильность RPC schemas поддерживаемых версий Metasploit.
- Наличие isolated lab и возможность проверять patched controls.
- Готовность security controls до execution/automation.

Если зависимость заблокирована, задача явно получает статус `blocked`, причина фиксируется, а работа переключается на независимый результат без обхода требований.
