# Модули Megasploit

Это **основной источник исходников собственных Metasploit-модулей**. Здесь хранятся файлы, которых ещё нет в официальном `metasploit-framework`. Runtime и лаборатории используют их прямо из Git — без копий и автоматической синхронизации.

## Текущие модули

- [Breeze / CVE-2026-3844](exploits/unix/webapp/wp_breeze_gravatar_upload.rb)
- [FUXA / CVE-2026-25893](exploits/linux/http/fuxa_heartbeat_auth_bypass_rce.rb)

Документация находится рядом в `documentation/modules/`, лаборатории — в `labs/`, evidence — в `research/evidence/`.

## Добавить модуль

1. Сохраните `.rb` по стандартному пути Metasploit:

   ```text
   modules/exploits/<platform>/<protocol>/<module>.rb
   modules/auxiliary/<category>/<protocol>/<module>.rb
   modules/post/<platform>/<category>/<module>.rb
   ```

2. Добавьте документацию в `documentation/modules/` и лабораторию в `labs/<name>/`.
3. Укажите полное имя модуля в `lab.yml`.
4. Выполните `cd web && bin/setup`: Rails увидит `modules/`, а setup создаст symlink в `MSF_CFGROOT_CONFIG` для `msfconsole`.
5. Запустите привычный launcher и выполните `reload_all`.

`MEGASPLOIT_MODULES_ROOT` по умолчанию указывает на эту директорию. Если `MSF_CFGROOT_CONFIG/modules` уже существует как обычная директория, setup её не перезаписывает.

## Публикация в Rapid7

Topic branch в fork используется только для PR. Перед обновлением PR проверьте diff между этой tracked library и branch в `metasploit-framework`, затем выполните привычные quality gates и lab checks. Обновление upstream не изменяет файлы здесь.

Не сохраняйте здесь sessions, logs, compiled payloads или exploit artifacts — только исходники и документацию модулей.
