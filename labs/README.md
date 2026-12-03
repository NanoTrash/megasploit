# Лаборатории Megasploit

Исходные определения лабораторий и текстовые evidence хранятся здесь в Git. Volumes, базы, logs, Docker images, vendor source archives и production secrets не сохраняются.

## Быстрый старт

1. Выполните `git clone` или `git pull`.
2. Откройте **Labs → Labs from this repository → Load definitions**.
3. Откройте лабораторию и нажмите **Prepare lab**.
4. Дождитесь **READY FOR VERIFICATION**, затем скопируйте команды из её quick-инструкции.

Load definitions добавляет и обновляет `lab.yml` без запуска контейнеров, дубликатов и удаления targets или scope links.

## Добавить свою лабораторию

1. Создайте `labs/<short-name>/`.
2. Добавьте Compose files и `lab.yml` по примеру [lab.yml.example](lab.yml.example).
3. Укажите `compose_service` у vulnerable target для callback check.
4. Нажмите **Load definitions** в UI.

Обязательные поля: `name`, `project_name`, `compose_files`, `targets`. Остальные — `description`, `services`, `exploit_stop_services`, `verification`. Рабочие примеры: [Breeze](breeze-cve-2026-3844/lab.yml) и [FUXA](fuxa-cve-2026-25893/lab.yml).

## Статусы и cleanup

- **PREPARING LAB** — идут проверки, показан прогресс N/4.
- **READY FOR VERIFICATION** — targets и callbacks готовы.
- **PREPARATION FAILED** — ошибка указана на панели.
- **PREPARE REQUIRED** — containers могут работать, но последний start/reset ещё не проверен. Это не stopped.
- **Reset & clean** — пересоздаёт и оставляет lab запущенной.
- **Reset & Stop** — пересоздаёт clean volumes и останавливает всё.
- **Stop** — только останавливает, данные сохраняются.

Уход со страницы не отменяет background operation.

## Evidence

`evidence/*.txt` содержит реальные или явно обозначенные sanitized console excerpts. Старые ports и ошибки настройки сохранены как история; актуальные команды находятся в UI. Screenshots находятся в `research/evidence/`.
