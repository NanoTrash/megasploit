# Changelog

Все значимые изменения Megasploit фиксируются в этом файле. Проект остаётся developer preview; номера стабильных релизов пока не присваиваются.

## [Unreleased]

Checkpoint разработки — 2026-12-03.

### Added

- Сохранённые quick verification presets на странице лаборатории: один **Start lab**, launcher для `msfconsole`, копируемые `use`/`set`/`check`/`run` с IP/port текущего target и отдельный короткий patched control. Breeze и FUXA presets заполнены фактически проверенными options.
- Независимая локальная библиотека модулей вне Metasploit git checkout. `/modules` закрепляет собственные модули в **Your modules**, получает live metadata через `module.info`, исключает дубли и оставляет локальные entries доступными при framework RPC outage.
- Второй модуль MVP: `exploit/linux/http/fuxa_heartbeat_auth_bypass_rce` для CVE-2026-25893, с upstream module documentation, research note, PR description и воспроизводимой FUXA 1.2.9/1.2.10 лабораторией. Topic branch опубликована в `NanoTrash/metasploit-framework`, commit `51a097bc23`; открыт [PR #22219 в Rapid7](https://github.com/rapid7/metasploit-framework/pull/22219).
- Обязательный короткий `research/<CVE>-manual-verification.md` для каждого собственного модуля. Подробные negative controls, quality gates и evidence вынесены в research/PR materials, чтобы ежедневная проверка оставалась простой.
- Отдельный persistent RPC config root с user modules и отдельной БД Metasploit `msf`, не смешанной с Rails PostgreSQL database.
- Тесты independent module catalog, metadata enrichment, RPC-offline behavior, framework/local deduplication и всех стандартных module-type routes.

### Changed

- `/modules` разделён на **Your modules** и **Metasploit Framework catalog**. Стандартный поиск сохраняется, включая `psexec` и module types `exploit`, `auxiliary`, `post`, `payload`, `encoder`, `nop`, `evasion`.
- README и roadmap отражают текущий developer-first этап: 2 из 3 модулей MVP, открытые upstream PR #22208/#22219, сопровождение review, Module Workspace, lab archive packaging и последующий третий модуль.
- FUXA Lab доступна в UI как Lab 2 с vulnerable, patched и authentication-disabled targets; run evidence сохраняется после Reset & clean.
- Breeze и FUXA runtime-копии хранятся отдельно от Framework checkout и проверены на чистом `upstream/master` вместе со стандартным `exploit/windows/smb/psexec`.

### Fixed

- Quick guide для Breeze использует поддерживаемые PHP Meterpreter команды `getuid`/`sysinfo` вместо отсутствующих встроенных `whoami`/`uname`.
- Start/Restart/Reset автоматически останавливают configured exploit helper services. Это освобождает callback ports для ручного `msfconsole`, а не только для UI exploit; Breeze `payload` больше не занимает 9100 после запуска лаборатории.
- Target form отправляет lowercase `http`/`https`/`tcp`, совместимые с model validation; добавлен regression test.
- Dashboard больше не показывает `Database Not Loaded` / `Offline` при работающем RPC: отдельная БД `msf` подключена и migrations применены.
- Поиск framework catalog больше не завершается HTTP 500 на `encoder` и других стандартных module types.
- Новый локальный раздел не зависит от того, что RPC `module.search` не возвращает external user modules: metadata загружается отдельно через `module.info`.

### Verified

- Breeze: vulnerable PHP Meterpreter/session evidence, `www-data`, FileDropper cleanup, patched negative control и Reset & clean.
- FUXA: independent baseline с administrator JWT и harmless marker; vulnerable `check` → `vulnerable`; command shell с `id` → `uid=0(root)` и `pwd` → `/usr/src/app/FUXA/server`; repeat run; patched forced exploit → `no-access` без session; insecure/wrong/unreachable controls.
- UI runs 14/15/16: FUXA `vulnerable`/`safe`/`safe`; run 17: exploit `completed`, session saved and closed.
- Restart и Reset & clean через UI: `succeeded`; все три FUXA containers пересозданы, targets восстановлены с ожидаемыми `secureEnabled` значениями.
- Независимый RPC из чистого upstream checkout загрузил Breeze, FUXA и стандартный `psexec` одновременно.
- Web CI: **101 RSpec examples, 0 failures**, 89 Ruby files без RuboCop offenses, Brakeman 0 warnings, gem/importmap audits чистые.
- FUXA quality gates: Ruby syntax, RuboCop, `msftidy`, `msftidy_docs`, `git diff --check`.

### Upstream review

- Breeze: открыт [PR #22208](https://github.com/rapid7/metasploit-framework/pull/22208). CodeRabbit требует отдельного triage reason strings для version-based `CheckCode` и `# Research` author role; эти замечания не выдаются за исправленные.
- FUXA: открыт [PR #22219](https://github.com/rapid7/metasploit-framework/pull/22219). Автор вручную повторил vulnerable check/session, `id`/`pwd`/`whoami` и patched check; description source и screenshot evidence сохранены.
- Оба PR находятся в review; fork publication и opened PR не означают acceptance или merge.
- Следующие platform increments: sync/diff в Module Workspace и переносимые lab archive export/import.
