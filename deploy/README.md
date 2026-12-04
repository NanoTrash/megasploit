# Быстрый деплой Megasploit

## Требования

Установлены Ruby с Bundler, Podman или Docker, Docker Compose и Metasploit. Недостающие Ruby-зависимости Web UI скрипт установит сам.

## Запуск

```bash
cd /home/lolkek/git/megasploit
./deploy/megasploit
```

Скрипт подготовит PostgreSQL и базы, создаст первого администратора, настроит Metasploit JSON-RPC и запустит Web UI. Пароль администратора будет показан один раз — сохраните его. При повторном запуске существующие пользователи, данные и RPC-токен сохраняются.

Открыть:

- Dashboard: http://127.0.0.1:3000/dashboard
- Вход: http://127.0.0.1:3000/session/new

Для rootless Podman скрипт автоматически запускает API-сокет, необходимый Compose-лабораториям.

## Ручная консоль Metasploit

Используйте wrapper, чтобы собственные модули Megasploit загружались автоматически. По умолчанию он использует development checkout `../metasploit-framework` и локальный Ruby 3.4.13; системный Metasploit остаётся fallback.

```bash
cd /home/lolkek/git/megasploit
./deploy/msfconsole
```

Внутри консоли:

```text
reload_all
use exploit/linux/http/fuxa_heartbeat_auth_bypass_rce
```

Не используйте для этих модулей обычный `msfconsole` без `MSF_CFGROOT_CONFIG`.

## Управление

```bash
./deploy/megasploit status       # состояние комплекса
./deploy/megasploit restart      # перезапуск Web UI и RPC
./deploy/megasploit stop         # остановка Web UI и RPC; PostgreSQL остаётся запущенным
./deploy/megasploit logs web     # логи Web UI
./deploy/megasploit logs rpc     # логи Metasploit RPC
./deploy/megasploit --help       # справка и переменные окружения
```

Если Metasploit не найден автоматически:

```bash
METASPLOIT_ROOT=/path/to/metasploit-framework ./deploy/megasploit
```

Runtime-файлы и логи находятся в `.work/easy-deploy/`. Скрипт не выполняет reset базы и не удаляет volumes лабораторий.
