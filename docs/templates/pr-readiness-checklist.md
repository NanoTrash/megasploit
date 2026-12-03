# Checklist готовности PR в Metasploit

> Использовать перед публикацией PR. Пустые пункты ниже относятся к самопроверке автора. В описании upstream PR verification steps для reviewer остаются незаполненными согласно правилам Rapid7.

## Актуальность и scope

- [ ] `CONTRIBUTING.md`, `AGENTS.md` и acceptance guidelines перечитаны на дату работы.
- [ ] Ветка создана от актуального `upstream/master`, не из устаревшего `master`.
- [ ] PR содержит один модуль, bug fix или связанное логическое изменение.
- [ ] Нет несвязанного formatting/refactoring и generated artefacts.
- [ ] Duplicate search выполнен; связанная issue указана/назначена по процессу.
- [ ] Работа не раскрывает новую уязвимость без coordinated disclosure.

## Код

- [ ] Модуль имеет одну понятную цель и полезный результат.
- [ ] Используются Framework/Rex APIs и подходящие существующие mixins/libraries.
- [ ] Metadata, references, authors/roles, `DisclosureDate`, `Rank` и `Notes` корректны для типа модуля.
- [ ] Используется `MSF_LICENSE`; происхождение и атрибуция исходников проверены.
- [ ] Targets соответствуют только реально протестированным системам.
- [ ] `check` не даёт необоснованных positives и возвращает содержательные reason strings.
- [ ] Для подходящего exploit применяется `prepend Msf::Exploit::Remote::AutoCheck`.
- [ ] Обработаны nil/timeouts/ожидаемые ошибки; нет silently discarded failures.
- [ ] Все TODO/PLACEHOLDER/template-значения удалены.
- [ ] Новый reusable library behavior имеет focused RSpec.
- [ ] Нет opaque binary blobs, секретов и реальных целей.

## Документация

- [ ] Файл находится в правильном `documentation/modules/` path.
- [ ] Указаны vulnerable/fixed versions и воспроизводимая настройка среды.
- [ ] Есть `Vulnerable Application`, `Verification Steps`, `Options`, `Scenarios`.
- [ ] Scenarios содержат реальный sanitized output и точные версии.
- [ ] Специальные/опасные options и последствия объяснены.
- [ ] Ограничения и untested cases указаны честно.
- [ ] Создан короткий `research/<CVE>-manual-verification.md`: Prepare lab в UI до Ready for verification, запуск msfconsole, готовый module/target preset, expected session output, patched check, Reset & clean или Reset & Stop и незаполненный личный sign-off.

## Фактические проверки автора

Заполнить команды, дату и результат; не отмечать заранее.

- [ ] `bundle exec rubocop <module.rb>` — `<дата/результат>`
- [ ] `ruby tools/dev/msftidy.rb <module.rb>` — `<дата/результат>`
- [ ] `ruby tools/dev/msftidy_docs.rb <documentation.md>` — `<дата/результат>`
- [ ] `bundle exec rspec <relevant-spec.rb>` — `<дата/результат>`
- [ ] Vulnerable target check/run — `<версия + ссылка на sanitized evidence>`
- [ ] Patched/negative target — `<версия + результат>`
- [ ] Wrong service/unreachable/invalid input — `<результат>`
- [ ] Repeat/cleanup — `<результат или not applicable + причина>`
- [ ] Автор выполнил `research/<CVE>-manual-verification.md` вручную и отметил личный sign-off — `<дата + отличия от предыдущего evidence>`
- [ ] Изменённые library/shared paths проверены на regressions — `<результат>`

## Содержимое PR

- [ ] Название конкретное и searchable.
- [ ] Summary объясняет проблему, решение и пользу.
- [ ] Указаны CVE/advisory и связанные issues.
- [ ] Указаны ОС, target versions, config и lab image/setup.
- [ ] Reviewer verification steps оформлены как `- [ ]` с ожидаемыми результатами.
- [ ] Фактические результаты автора приведены отдельно от reviewer checklist.
- [ ] Приложены необходимые sanitized console output/screenshots/recordings/pcap.
- [ ] Untested limits и риски перечислены.
- [ ] AI tools и их реальная роль раскрыты; если не использовались — `None`.
- [ ] Template boilerplate удалён; описание не пустое.
- [ ] Незавершённая работа помечена Draft/WIP, а не выдана за готовую.

## После публикации

- [ ] GitHub Actions проверены; относящиеся failures исправлены.
- [ ] Reviewer может воспроизвести среду без личных вопросов о базовой настройке.
- [ ] Ответы на замечания запланированы в течение 2–3 рабочих дней.
- [ ] Новые несвязанные возможности не добавляются в PR во время review.
- [ ] Публичный статус соответствует факту: opened/review/merged/closed.
- [ ] После завершения обновлена карточка кандидата и сохранён merge/closed outcome.
