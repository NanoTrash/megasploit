# Контрибуции в Metasploit Framework

## 1. Что именно отправляем в Rapid7

Цель — не перенести готовый PoC построчно, а создать поддерживаемый модуль Metasploit:

- решает одну понятную задачу;
- использует Framework API, `Rex`, существующие mixins и libraries;
- имеет точные metadata, targets, references и лицензию;
- по возможности реализует безопасный и информативный `check`;
- документирует уязвимые/исправленные версии и настройку лаборатории;
- содержит реальные сценарии выполнения и ограничения;
- проходит требуемые lint/docs/spec проверки;
- сопровождается автором во время review.

Exploit должен давать ожидаемый результат, обычно session; auxiliary и post должны иметь чёткую полезную задачу. Автоматизация цепочек модулей остаётся во внешнем UI, а не внутри модуля.

## 2. Официальные источники

Проверено 2 декабря 2026 года:

- [Upstream CONTRIBUTING.md](https://github.com/rapid7/metasploit-framework/blob/master/CONTRIBUTING.md) — основной регламент, evidence, AI disclosure, правила новых модулей.
- [Upstream AGENTS.md](https://github.com/rapid7/metasploit-framework/blob/master/AGENTS.md) — актуальные технические соглашения для изменений и review.
- [Acceptance Guidelines](https://docs.metasploit.com/docs/development/maintainers/process/guidelines-for-accepting-modules-and-enhancements.html) — критерии модулей и место внешней автоматизации.
- [Developer Environment](https://docs.metasploit.com/docs/development/get-started/setting-up-a-metasploit-development-environment.html) — fork, Ruby, зависимости, hooks и тесты.
- [Creating Your First PR](https://docs.metasploit.com/docs/development/get-started/creating-your-first-pr.html) — topic branch, RuboCop, msftidy и отправка PR.
- [Writing Module Documentation](https://docs.metasploit.com/docs/development/quality/writing-module-documentation.html) — расположение и разделы документации.
- [Contributing to Metasploit](https://docs.metasploit.com/docs/development/get-started/contributing-to-metasploit.html) — дополнительные способы помочь проекту.
- [ExploitDB: verified, has app, no Metasploit module](https://www.exploit-db.com/search?verified=true&hasapp=true&nomsf=true) — рекомендованный upstream источник первых кандидатов.

На момент исследования upstream `.ruby-version` содержит `3.4.13`, а gemspec указывает минимум Ruby `>= 3.2`. Это не постоянная константа: перед установкой всегда читать текущие файлы upstream.

## 3. Репозитории и окружение

Использовать два независимых рабочих дерева:

```text
/home/lolkek/git/megasploit           # документация и будущий Rails-проект
/home/lolkek/git/metasploit-framework # личный fork + upstream Rapid7
```

Не копировать upstream внутрь Rails-приложения и не добавлять его как submodule без отдельной причины.

План настройки, выполняемый отдельно после появления GitHub fork:

```bash
cd /home/lolkek/git
git clone git@github.com:<GITHUB_USERNAME>/metasploit-framework.git
cd metasploit-framework
git remote add upstream git@github.com:rapid7/metasploit-framework.git
git fetch upstream
cat .ruby-version
gem install bundler
bundle install
```

Установить Ruby через `rbenv` или `rvm`, сверившись с `.ruby-version`. Версии и bundles Megasploit Web и Metasploit не смешивать.

Для Linux upstream рекомендует hooks:

```bash
ln -sf ../../tools/dev/pre-commit-hook.rb .git/hooks/pre-commit
ln -sf ../../tools/dev/pre-commit-hook.rb .git/hooks/post-merge
```

Лаборатория должна быть отделена от production и внешних сетей. Перед эксплуатацией делать VM snapshots; не запускать непроверенный PoC на основной рабочей машине.

## 4. Выбор кандидатов

### Обязательные фильтры

Кандидат отклоняется или ставится на паузу, если:

- уже есть модуль, активный PR или дублирующая issue;
- нельзя легально и воспроизводимо получить vulnerable target;
- уязвимость не раскрыта и disclosure не завершён;
- невозможно показать полезный результат без неприемлемо разрушающего действия;
- нет надёжного способа отличить уязвимую версию от исправленной;
- происхождение или лицензия PoC не позволяют корректно использовать материал;
- заявленные targets нельзя реально проверить.

### Источники

1. `suggestion-module` issues в Rapid7; подходящую открытую issue нужно назначить на себя согласно upstream процессу.
2. ExploitDB filter `verified=true&hasapp=true&nomsf=true`, затем повторная ручная проверка отсутствия модуля.
3. Unstable modules и небольшие bug/documentation/test contributions для первого опыта.
4. Публичные vendor advisories и CVE после проверки практической ценности и доступности ПО.

### Проверка уникальности

Зафиксировать в карточке кандидата дату и ссылки на поиск:

- по CVE, продукту, типу уязвимости в `modules/` и `documentation/modules/`;
- по открытым и закрытым issues/PR, включая `suggestion-module`;
- по похожим протоколам и libraries, которые можно переиспользовать;
- по upstream discussions при неясной ценности или объёме.

### Оценка

Каждый пункт оценивается от 0 до 2. Использовать [шаблон](templates/module-candidate.md).

| Критерий | 0 | 1 | 2 |
|---|---|---|---|
| Воспроизводимость | Нет среды | Сложная среда | Docker/VM и версии доступны |
| Польза | Узкий/неясный случай | Полезная проверка | Распространённое ПО, ясный defensive value |
| Уникальность | Дубликат | Есть связанная работа | Нет модуля и активного дубликата |
| Надёжность | Нестабильно | Требует условий | Повторяемо, минимальная настройка |
| Безопасный check | Невозможен | Только ограниченный | Точный check и patched control |
| Доказательства | Недоступны | Частичные | Можно записать полные sanitized evidence |
| Атрибуция/лицензия | Непонятны | Требуют проверки | Источники и права ясны |

Приоритет — кандидатам с 11–14 баллами без обязательных блокеров. Первый модуль не выбирается только по громкости CVE.

## 5. Жизненный цикл модуля

```text
idea → screening → assigned → lab → implementation
     → local-verification → PR → review → merged / closed / archived
```

### A. Research

- Заполнить карточку кандидата и указать первоисточники, авторов и роли: discovery, PoC, module implementation.
- Определить affected/fixed releases, включая отдельные ветки исправлений.
- Сформулировать ожидаемый тип модуля, результат, побочные эффекты и критерий прекращения работы.
- Для новой уязвимости сначала согласовать disclosure с vendor/Rapid7; публичный PR не является способом disclosure.

### B. Lab

- Поднять минимум уязвимую и исправленную версии, если исправление доступно.
- Зафиксировать ОС, версии, зависимости, конфигурацию, образы и точные команды.
- Проверить исходный PoC только в изолированной среде, понять протокол и не переносить его вслепую.
- Подготовить матрицу: vulnerable, patched, wrong service, unreachable, invalid input; для повторных запусков проверить cleanup, если применимо.

### C. Implementation

- Создать skeleton актуальным генератором upstream, сначала в dry-run:

```bash
MSF_DRY_RUN=1 bundle exec rake 'msf:generate[exploit,linux/http/example_vuln]'
```

- Путь и тип выбираются по реальному кандидату; пример выше не является выбранной уязвимостью.
- Удалить все `TODO`, `PLACEHOLDER` и template-значения до отправки.
- Использовать `MSF_LICENSE` и совместимую лицензию: BSD 3-clause, BSD 2-clause или MIT.
- Переиспользовать `lib/msf`, `lib/rex`, `lib/metasploit`; не создавать собственные TCP/HTTP протоколы, если Framework уже предоставляет API.
- Для exploit с реализованным `check` предпочитать `prepend Msf::Exploit::Remote::AutoCheck`.
- Возвращать `CheckCode` с содержательной причиной. Не выдавать banner/version за доказательство эксплуатации.
- Указывать только реально протестированные targets и честные `Stability`, `SideEffects`, `Reliability`.
- Общие parsers/protocol helpers выносить в `lib/` и покрывать focused RSpec; не раздувать PR несвязанными улучшениями.

### D. Documentation

Документ располагается в `documentation/modules/`, повторяя путь модуля. Обязательная основа:

- `Vulnerable Application`: affected/fixed versions и полная настройка цели;
- `Verification Steps`: команды/действия и ожидаемые результаты;
- `Options`: специфичные настройки и последствия опасных режимов;
- `Scenarios`: реальный, sanitised console output, а не сгенерированный желаемый результат.

Для **каждого собственного модуля** дополнительно обязателен короткий `research/<CVE>-manual-verification.md`. Его ежедневный сценарий занимает несколько шагов: **Prepare lab в UI до Ready for verification → запуск настроенного msfconsole → Copy/Paste готового preset с target IP, портом и options → проверка сессии → patched check → Reset & clean или Reset & Stop**. Подробные negative controls, forced execution, wrong/unreachable targets, quality gates и evidence хранятся в research note, module documentation и PR checklist, а не раздувают быстрый сценарий. Личный sign-off остаётся обязательным и не отмечается заранее. Примеры: [Breeze](../research/CVE-2026-3844-manual-verification.md) и [FUXA](../research/CVE-2026-25893-manual-verification.md).

## 6. Git и PR workflow

Перед каждым новым изменением:

```bash
cd /home/lolkek/git/metasploit-framework
git switch master
git fetch upstream
git merge --ff-only upstream/master
bundle install
git switch -c module/<cve-or-product>-<short-description>
```

- `origin` — личный fork, `upstream` — Rapid7.
- Не работать непосредственно в `master`.
- Commit subject — до 50 символов, body переносится примерно на 72 символа; одно логическое изменение за commit.
- RuboCop-only изменения отделять от функциональных, если они нужны.
- Пуш в собственный fork и PR в `rapid7/metasploit-framework:master` выполняются только после локальной готовности и явного намерения автора опубликовать PR.

Проверки по изменённым файлам:

```bash
bundle exec rubocop <module.rb>
ruby tools/dev/msftidy.rb <module.rb>
ruby tools/dev/msftidy_docs.rb <documentation.md>
bundle exec rspec <relevant-spec.rb>
```

Дополнительно: проверить синтаксис, прогнать реальные lab scenarios и GitHub Actions. Полный suite запускать, когда этого требует характер изменения или процесс upstream; как минимум все релевантные проверки должны быть зелёными.

### Содержимое PR

- Что добавлено и зачем; CVE/advisory и связанная issue.
- Тип уязвимости, affected/fixed versions и точная среда тестирования.
- Инструкция по воссозданию vulnerable target.
- Verification steps как незаполненные `- [ ]` для reviewer, даже если автор уже выполнил их.
- Отдельный раздел с фактическими результатами автора: sanitized console output, screenshots/recordings и CI.
- Негативные сценарии, untested limits и специальные риски.
- AI disclosure: указать Kimi Code CLI или другие инструменты и их реальную роль. Если AI не применялся — `None`.
- Draft/WIP для незавершённой работы; не выдавать непроверенный код за готовый.

Перед отправкой использовать [PR readiness checklist](templates/pr-readiness-checklist.md). Не включать реальные внешние IP, credentials, hostnames, hashes credentials или секреты. В specs использовать TEST-NET-1, в lab-документации — private/local адреса согласно upstream правилам.

## 7. Review и сопровождение

- Проверить GitHub Actions сразу после публикации и исправить относящиеся к изменению ошибки.
- Цель автора — отвечать на замечания в течение 2–3 рабочих дней; это внутренний ориентир, не SLA Rapid7.
- Не спорить ради исходной реализации: сначала воспроизвести замечание и обсудить технические trade-offs.
- Не разбавлять PR новой функциональностью после начала review.
- Не забрасывать PR. По актуальному `CONTRIBUTING.md` примерно через две недели без ответа maintainers могут завершить работу сами с сохранением co-author credit.
- Merge отмечать только после фактического включения в upstream, со ссылкой на commit/PR.

## 8. Стратегия первых контрибуций

1. **Contribution 0:** документация, небольшой test/bug fix или одна точечная модернизация — знакомство с процессом без смешивания рисков исследования и review.
2. **Contribution 1:** один модуль по лучшему кандидату, полноценная лаборатория и evidence.
3. **Contribution 2:** второй модуль или улучшение library по опыту первого review; не начинать несколько больших PR одновременно.
4. **Ongoing:** review чужих PR, документация и поддержка собственных модулей.

Все артефакты портфолио должны показывать реальный вклад: problem statement, воспроизводимость, качество кода, конструктивный review и результат для пользователей.
