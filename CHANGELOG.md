# Changelog

Все значимые изменения Megasploit фиксируются в этом файле. Проект остаётся developer preview; номера стабильных релизов пока не присваиваются.

## [Unreleased]

Checkpoint разработки — 2026-12-04.

### Added

- Tracked `modules/` и `documentation/modules/` как единый источник собственных исходников Breeze и FUXA. Rails по умолчанию читает top-level `modules/`, а `bin/setup` идемпотентно создаёт symlink в `MSF_CFGROOT_CONFIG`, не перезаписывая существующие directories. Runtime больше не зависит от untracked module copies; fork остаётся только для PR packaging.
- Git-backed repository discovery: `labs/<name>/lab.yml` содержит Compose metadata, targets и verification presets. **Labs → Load definitions** добавляет/обновляет их идемпотентно, без запуска containers, удаления targets или потери scope links. Добавлены `lab.yml` для Breeze/FUXA и `lab.yml.example`; инструкции сокращены.
- Source-controlled `labs/` для Breeze и FUXA: Compose/Dockerfiles, seed/settings, MU helpers, verification `.rc` и текстовые console evidence. Registered labs запускаются прямо из tracked directories; volumes, logs, vendor source archives и runtime-артефакты не включаются. Добавлены пояснения Prepare statuses и разницы Reset & clean / Reset & Stop.
- **Prepare lab** с persisted `operation_steps`: Compose start, target health wait, listener-port bind checks и container-to-host callback probes через temporary TCP listeners. UI автообновляется во время operation и показывает **Ready for verification** только после всех проверок. Добавлен `compose_service` у LabTarget и **Reset & Stop**.
- Сохранённые quick verification presets на странице лаборатории: один **Prepare lab** до **Ready for verification**, launcher для `msfconsole`, копируемые `reload_all`/`use`/`set`/`check`/`run` с IP/port текущего target и отдельный короткий patched control. Breeze и FUXA presets заполнены фактически проверенными options.
- Независимая локальная библиотека модулей вне Metasploit git checkout. `/modules` закрепляет собственные модули в **Your modules**, получает live metadata через `module.info`, исключает дубли и оставляет локальные entries доступными при framework RPC outage.
- Второй модуль MVP: `exploit/linux/http/fuxa_heartbeat_auth_bypass_rce` для CVE-2026-25893, с upstream module documentation, research note, PR description и воспроизводимой FUXA 1.2.9/1.2.10 лабораторией. Topic branch опубликована в `NanoTrash/metasploit-framework`, commit `51a097bc23`; открыт [PR #22219 в Rapid7](https://github.com/rapid7/metasploit-framework/pull/22219).
- Обязательный короткий `research/<CVE>-manual-verification.md` для каждого собственного модуля. Подробные negative controls, quality gates и evidence вынесены в research/PR materials, чтобы ежедневная проверка оставалась простой.
- Отдельный persistent RPC config root с user modules и отдельной БД Metasploit `msf`, не смешанной с Rails PostgreSQL database.
- Тесты independent module catalog, metadata enrichment, RPC-offline behavior, framework/local deduplication и всех стандартных module-type routes.

### Changed

- `/modules` разделён на **Your modules** и **Metasploit Framework catalog**. Стандартный поиск сохраняется, включая `psexec` и module types `exploit`, `auxiliary`, `post`, `payload`, `encoder`, `nop`, `evasion`.
- README и roadmap отражают текущий developer-first этап: 2 из 3 модулей MVP, открытые upstream PR #22208/#22219, сопровождение review, удобство лабораторий и коротких developer/student workflows.
- FUXA Lab доступна в UI как Lab 2 с vulnerable, patched и authentication-disabled targets; run evidence сохраняется после Reset & clean.
- Breeze и FUXA runtime-копии хранятся отдельно от Framework checkout и проверены на чистом `upstream/master` вместе со стандартным `exploit/windows/smb/psexec`.

### Fixed

- Prepare status вынесен в крупную **Lab status** панель сразу под header: running с текущим шагом и N/4, Ready, actionable Failed, Clean & stopped или Lab stopped. Панель расположена выше quick-инструкции и Reset.
- Reset & Stop использует отдельную CSRF-форму вместо `formaction` с token другого action; добавлен regression spec и подтверждён реальный POST через UI.
- Quick guide для Breeze использует поддерживаемые PHP Meterpreter команды `getuid`/`sysinfo` вместо отсутствующих встроенных `whoami`/`uname`.
- Start/Restart/Reset автоматически останавливают configured exploit helper services. Это освобождает callback ports для ручного `msfconsole`, а не только для UI exploit; Breeze `payload` больше не занимает 9100 после запуска лаборатории.
- Target form отправляет lowercase `http`/`https`/`tcp`, совместимые с model validation; добавлен regression test.
- Dashboard больше не показывает `Database Not Loaded` / `Offline` при работающем RPC: отдельная БД `msf` подключена и migrations применены.
- Поиск framework catalog больше не завершается HTTP 500 на `encoder` и других стандартных module types.
- Новый локальный раздел не зависит от того, что RPC `module.search` не возвращает external user modules: metadata загружается отдельно через `module.info`.

### Verified

- Tracked `modules/` и `documentation/modules/` побайтово совпадают с PR topic branches. Чистый `msfconsole` загрузил Breeze, FUXA и стандартный `psexec`; RPC `module.info` возвращает все троих. Dashboard `Connected`, Breeze/FUXA остаются Ready.
- Повторная проверка после переноса: Breeze дал PHP Meterpreter/`www-data` с FileDropper cleanup, FUXA — command shell/`root` в `/usr/src/app/FUXA/server`; оба patched controls `not exploitable`. Load definitions сохранил scopes, Reset & Stop + повторный Prepare восстановили обе лаборатории в Ready.
- Git-backed discovery: два последовательных **Load definitions** обновили Breeze/FUXA без дубликатов, все scope links сохранены; последующий Prepare для обеих labs снова дал 4/4 checks и Ready.
- Prepare lab через authenticated UI на Breeze и FUXA: containers и targets healthy, listener ports доступны, reverse/HTTP callbacks из vulnerable containers успешны, temporary listeners закрыты. Negative test с занятым 4447 остановил pipeline до callback; после освобождения Ready восстановлен. Reset & Stop очистил volumes и остановил targets, повторный Prepare снова вернул Ready.
- Breeze: vulnerable PHP Meterpreter/session evidence, `www-data`, FileDropper cleanup, patched negative control и Reset & clean.
- FUXA: independent baseline с administrator JWT и harmless marker; vulnerable `check` → `vulnerable`; command shell с `id` → `uid=0(root)` и `pwd` → `/usr/src/app/FUXA/server`; repeat run; patched forced exploit → `no-access` без session; insecure/wrong/unreachable controls.
- UI runs 14/15/16: FUXA `vulnerable`/`safe`/`safe`; run 17: exploit `completed`, session saved and closed.
- Restart и Reset & clean через UI: `succeeded`; все три FUXA containers пересозданы, targets восстановлены с ожидаемыми `secureEnabled` значениями.
- Независимый RPC из чистого upstream checkout загрузил Breeze, FUXA и стандартный `psexec` одновременно.
- Web CI: **126 RSpec examples, 0 failures**, 96 Ruby files без RuboCop offenses, Brakeman 0 warnings, gem/importmap audits чистые.
- FUXA quality gates: Ruby syntax, RuboCop, `msftidy`, `msftidy_docs`, `git diff --check`.

### Upstream review

- Breeze: открыт [PR #22208](https://github.com/rapid7/metasploit-framework/pull/22208). CodeRabbit требует отдельного triage reason strings для version-based `CheckCode` и `# Research` author role; эти замечания не выдаются за исправленные.
- FUXA: открыт [PR #22219](https://github.com/rapid7/metasploit-framework/pull/22219). Автор вручную повторил vulnerable check/session, `id`/`pwd`/`whoami` и patched check; description source и screenshot evidence сохранены.
- Оба PR находятся в review; fork publication и opened PR не означают acceptance или merge.
- Следующий platform increment: новые lab templates и удобство developer/student workflows. ZIP export/import заменён более простым Git-backed `lab.yml` discovery; VM Proxmox/SSH и Ansible оставлены только как краткое будущее направление.
