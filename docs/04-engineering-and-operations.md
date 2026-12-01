# Инженерные стандарты и эксплуатация

## 1. Структура репозиториев

Проект использует два независимых lifecycle:

| Репозиторий | Назначение | Основная ветка |
|---|---|---|
| Личный fork `metasploit-framework` с `upstream` Rapid7 | Модули и вклад в Framework | `master`, topic branches |
| `megasploit` | Документация и Rails Web UI | `main`, feature branches |

Не объединять их в один diff и не копировать изменения Megasploit Web в PR Rapid7. Для Metasploit действуют правила upstream; для Megasploit — собственные ADR и release process.

Текущее содержимое Megasploit — только документация. Целевая структура после scaffold:

```text
megasploit/
├── app/
│   ├── components/       # повторно используемые UI components, если выбран этот подход
│   ├── controllers/
│   ├── jobs/
│   ├── models/
│   ├── services/
│   │   └── msf_integration/
│   └── views/
├── config/
├── db/
├── docs/
│   ├── decisions/        # ADR по мере появления
│   └── templates/
├── spec/
│   ├── contracts/
│   ├── integration/
│   └── system/
├── README.md
└── CHANGELOG.md          # после первого публичного релиза
```

Каталоги создаются по мере необходимости и по conventions выбранной версии Rails, а не заранее пустыми.

## 2. Ruby, Rails и зависимости

- Для Metasploit использовать актуальный `.ruby-version` и его собственный `Gemfile.lock`.
- Для Megasploit выбрать поддерживаемую стабильную пару Ruby/Rails на дату scaffold и зафиксировать её в `.ruby-version`, `Gemfile` и lockfile.
- Использовать `rbenv` или `rvm`; не полагаться на случайный system Ruby.
- Не разделять `GEM_HOME` между двумя проектами.
- До добавления gem проверить, нет ли нужной возможности в Ruby/Rails/Metasploit и уже установленных зависимостях.
- Оценивать maintenance, security history, лицензию, совместимость и размер зависимости. Каждая новая инфраструктурная зависимость требует короткого обоснования.
- Обновления зависимостей делать отдельными небольшими PR с проверкой changelog и lockfile diff.

Базовый Web stack: Rails, PostgreSQL, Hotwire, серверный CSS/component approach и фоновые jobs. Выбор Tailwind, ViewComponent, Solid Queue или Sidekiq фиксируется при scaffold по совместимости и реальной потребности; SPA framework не нужен.

## 3. Git workflow

### Megasploit

- Небольшие ветки `feat/<scope>`, `fix/<scope>`, `docs/<scope>`.
- Один PR — один вертикальный результат или связанное техническое изменение.
- Commit subject в повелительном наклонении, без смешивания не связанных изменений.
- Перед review: актуализировать ветку, разрешить конфликты и повторить релевантные проверки.
- Не коммитить secrets, lab dumps, real target output, generated logs или dependency/build artefacts.
- Не менять историю опубликованной общей ветки.

### Metasploit

Применяются более конкретные правила [Contribution Guide](01-metasploit-contributions.md), включая 50/72 commit messages, один модуль на PR и актуальный `upstream/master`.

## 4. Тестовая стратегия Megasploit

Тесты добавляются вместе с кодом и соответствуют риску, а не ради процента coverage.

### Unit

- Нормализация параметров и адресов/CIDR.
- Авторизация и политики module/action/scope.
- Состояния ModuleRun, idempotency и runbook validation.
- RPC serialization, ошибки, redaction и mapping ответов.

### Contract

- Зафиксированные sanitized request/response schemas для поддерживаемых Metasploit versions.
- Пустые, большие, неизвестные и ошибочные ответы.
- Несовместимые поля не должны молча приводить к опасному действию.
- Fixtures не содержат tokens, реальных целей, credentials или session secrets.

### Integration с реальным Metasploit

- Health, search, metadata/options, workspaces.
- Check/execute/results/ack для безопасного lab module.
- Timeout, остановка, перезапуск worker и reconciliation.
- Проверка, что mocks не скрывают расхождение с реальным RPC.

### System/UI

- Login → подключение instance → поиск модуля.
- Operator вне scope получает отказ, viewer не видит execution action и не может вызвать его напрямую.
- Успешный запуск, явное подтверждение, негативный результат, отмена и audit.
- Keyboard navigation, dialogs, длинный output и ошибки RPC.

### Security

- Brakeman и dependency audit в CI после добавления toolchain.
- Authorization negative tests для каждого controller/job entry point.
- CSRF, XSS в module/output rendering, open redirect, mass assignment и secret redaction.
- Тесты на hostname/IP scope bypass и повторный dispatch.

## 5. CI и качество

После scaffold README должен содержать фактические стандартные команды. Ориентир:

```bash
bundle exec rspec
bundle exec rubocop
bundle exec brakeman --no-pager
bundle exec bundler-audit check
```

Также CI проверяет миграции, сборку assets и system tests по мере появления. Нельзя считать перечисленные команды доступными до создания приложения и добавления соответствующих зависимостей.

Pipeline:

1. Установка locked dependencies и подготовка тестовой БД.
2. Lint/security/static checks.
3. Unit и contract tests.
4. Integration/system tests с нужными services.
5. Сборка release artefact только после успешных проверок.

Правила:

- Красные релевантные проверки блокируют merge.
- Pre-existing failures документируются отдельно и не выдаются за результат изменения.
- Flaky test не скрывается retry без issue и анализа причины.
- Не ослаблять linter/security rules ради прохождения PR без обоснования.
- Full suite запускается на deliverable перед release; targeted tests используются во время разработки.

## 6. Стандарты кода Rails

- Следовать версии и idioms существующего приложения; не вводить параллельные архитектурные стили.
- Контроллеры обрабатывают HTTP/authorization orchestration, сетевые RPC детали находятся в адаптере.
- Модели не делают долгие RPC calls; сетевые операции выполняются с timeouts в background boundaries.
- Service objects создаются для явных операций, а не для каждого простого действия.
- Фоновые jobs малы, идемпотентны и безопасны при повторном выполнении.
- Не логировать params целиком: allowlist безопасных полей и централизованная фильтрация.
- Миграции обратимо проверяются; для необратимых операций описан backup/rollback.
- Весь output из Metasploit рассматривается как untrusted и экранируется.
- Комментарии и документация обновляются при изменении поведения.

## 7. Окружения и конфигурация

| Окружение | Назначение | Данные |
|---|---|---|
| Development | Локальная разработка | Только lab/synthetic |
| Test | Автоматические проверки | Fixtures и disposable services |
| Staging | Release acceptance | Изолированный Metasploit и lab targets |
| Production | Реальная авторизованная работа | Отдельные secrets, network и policies |

- Production RPC не доступен публично; Rails и Metasploit разделены сетевыми правилами.
- Каждое окружение имеет отдельные токены и БД.
- Demo никогда не использует production database или реальные credentials.
- Конфигурация валидируется при запуске: отсутствие encryption key/TLS settings/queue config приводит к понятному отказу.
- Секреты передаются через secret manager или защищённые environment facilities, не через Git.

## 8. Наблюдаемость и recovery

Метрики и события:

- доступность и latency RPC по instance;
- queue depth, age и failed jobs;
- число runs по состояниям, особенно длительный `unknown`;
- ошибки синхронизации и расхождения версий;
- authentication/authorization failures и изменения политик;
- размер/время хранения results и queue/output growth.

Operational runbooks до v1.0:

1. Недоступен Metasploit RPC.
2. Застрявшие или неизвестные runs после рестарта.
3. Rotation/отзыв RPC token и encryption keys.
4. Backup/restore PostgreSQL с отдельной проверкой восстановления.
5. Обновление Rails/Ruby/Metasploit и rollback.
6. Ограничение доступа при подозрении на компрометацию.

Нельзя автоматически повторять state-changing module run только потому, что worker перезапустился.

## 9. Документация и релизы

До v0.1:

- установка и настройка lab;
- поддерживаемые версии Metasploit;
- threat model и security configuration;
- screenshots без чувствительных данных;
- известные ограничения.

До v1.0:

- production deployment/upgrade/backup guides;
- runbook format и approval semantics;
- API/RPC compatibility matrix;
- changelog по Keep a Changelog и SemVer для Megasploit Web;
- release checklist и безопасная demo.

Статусы contribution публикуются точно: `research`, `draft`, `PR opened`, `in review`, `merged`, `closed`. Не использовать формулировку «добавлено в Metasploit» для открытого PR.

## 10. Портфолио

Для каждого завершённого вклада сохранять:

- ссылку на upstream PR и merge commit, если он есть;
- краткое описание проблемы и пользы;
- лабораторную воспроизводимость и качество check;
- собственную роль и роль исходных researchers/PoC authors;
- основные технические решения и то, что изменилось после review;
- использованные AI tools по правилам upstream.

Для Web UI портфолио показывает живой workflow, архитектуру, security decisions и test evidence. Красивые screenshots без работающего вертикального сценария не считаются завершением.
