# Лаборатории Megasploit

В этом каталоге хранятся исходные определения лабораторий и текстовые evidence. Это не архивы runtime-состояния: лаборатории можно версионировать, восстанавливать и использовать как основу будущего Export/Import.

## Состав

- `breeze-cve-2026-3844/` — WordPress/Breeze 2.4.4 vulnerable и 2.4.5 patched, MariaDB, seed script, MU helpers, original PoC/payload files и console evidence.
- `fuxa-cve-2026-25893/` — official FUXA 1.2.9/1.2.10 images, authentication-disabled negative control, settings, verification resource scripts и console evidence.

Зарегистрированные Megasploit labs используют эти tracked каталоги непосредственно. Исходные копии в `.work` сохранены как локальный backup и не входят в Git.

## Что не хранится в репозитории

- named volumes, базы и WordPress/FUXA appdata;
- container logs и runtime-артефакты после эксплуатации;
- Docker images и vendor source archives;
- зависимости, кеши и временные listeners;
- production credentials и секреты вне публичных lab-only examples.

`settings.js` и WordPress credentials относятся только к локальным лабораториям. Они не предназначены для реальных установок.

## Prepare и статусы

**Prepare lab** запускает containers, ждёт targets, проверяет listener ports и container-to-host callback. Крупная **Lab status** панель сразу под header показывает:

- **PREPARING LAB** — операция идёт, указан текущий шаг и прогресс N/4;
- **READY FOR VERIFICATION** — все targets и callbacks проверены, можно открывать `msfconsole`;
- **PREPARATION FAILED** — конкретная ошибка и повторный запуск;
- **CLEAN & STOPPED / LAB STOPPED** — лаборатория остановлена;
- **PREPARE REQUIRED** — containers могут работать, но последний start/reset ещё не прошёл health и callback checks. Это не означает stopped.

Уход со страницы или закрытие вкладки не отменяет background operation. При возвращении отображается сохранённый актуальный статус.

## Reset & clean против Reset & Stop

**Reset & clean** удаляет containers и named volumes, пересоздаёт лабораторию и оставляет vulnerable/patched работающими. Helper services, например Breeze `payload`, затем останавливаются, чтобы Metasploit мог занять callback-порты.

**Reset & Stop** выполняет ту же очистку, а затем останавливает весь Compose project. Все targets становятся недоступными, но при следующем Prepare будут использованы уже чистые volumes.

Обычный **Stop** не очищает данные: containers и volumes сохраняются для продолжения позже.

## Evidence

Текстовые `evidence/*.txt` содержат реальные console output или явно обозначенные sanitized excerpts. JWT и production secrets не включаются. Старые evidence могут использовать другие LPORT и содержать ошибки первичной настройки handler; это сохранённая история проверок, а не текущий preset. Актуальные команды всегда находятся на странице лаборатории в Megasploit UI.

Screenshot evidence находится в `research/evidence/`. В Metasploit PR topic branches такие файлы не копируются.

Export/Import как отдельный UI workflow пока не реализован и не начинается без подтверждения пользователя.
