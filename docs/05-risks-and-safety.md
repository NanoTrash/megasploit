# Риски, безопасность и ответственное исследование

## 1. Базовые правила

- Тестировать только собственные системы, изолированную лабораторию или цели с конкретным документированным разрешением.
- Наличие модуля в Metasploit или функции в Web UI само по себе не даёт разрешения на запуск.
- Первые кандидаты — публично раскрытые уязвимости с доступной vulnerable/patched средой.
- Новая уязвимость не публикуется через PR, issue, article или demo до согласованного disclosure.
- Не помещать реальные credentials, публичные IP, hostnames, tokens, loot и hashes credentials в Git или портфолио.
- Не запускать непроверенный PoC на основной системе; использовать snapshots и минимально необходимые сетевые права.

Руководство Rapid7: [security и disclosure](https://www.rapid7.com/security/), а также disclosure-пункт [Acceptance Guidelines](https://docs.metasploit.com/docs/development/maintainers/process/guidelines-for-accepting-modules-and-enhancements.html). Конкретные сроки и порядок согласовываются с vendor/Rapid7 до публикации.

## 2. Реестр рисков

| Риск | Вероятность / влияние | Снижение и контроль |
|---|---|---|
| Неавторизованная цель | Средняя / критическое | Lab-only по умолчанию, письменный scope, server-side allowlist и audit |
| Публикация нераскрытой уязвимости | Низкая / критическое | Только disclosed CVE для первых работ; отдельный coordinated disclosure gate |
| Дублирующий или низкоценный PR | Высокая / среднее | Поиск modules/issues/PR до кода; issue assignment; candidate scoring |
| Невоспроизводимый PoC | Высокая / высокое | Vulnerable/patched lab, versions и setup; отказ от кандидата при отсутствии evidence |
| Ложный `check` | Средняя / высокое | Точная версия/протокол, reason strings, negative controls; не доказывать уязвимость через DoS |
| Повреждение lab target | Средняя / среднее | Snapshots, ограниченная сеть, notes о stability/side effects, не начинать с разрушающих модулей |
| Слабый AI-generated код | Средняя / высокое | Ручной разбор, реальные прогоны, lint/specs, disclosure роли AI; никаких выдуманных результатов |
| Затянутый upstream review | Средняя / среднее | Малый PR, полные evidence, ответы за 2–3 рабочих дня; параллельный Web track |
| Компрометация RPC token | Средняя / критическое | TLS, encryption/secret store, redaction, rotation, private network и минимальные права |
| Произвольный RPC/console через UI | Низкая / критическое | Allowlisted server methods, никакого generic proxy/shell, authorization tests |
| Обход target scope | Средняя / критическое | Строгий parser IPv4/IPv6/CIDR/DNS, повторная проверка перед dispatch, negative tests |
| XSS/инъекция через module output | Средняя / высокое | По умолчанию escape, CSP, никакого необработанного HTML, лимит размера output |
| Повторный запуск после timeout/restart | Средняя / критическое | Idempotency, persisted uuid/job_id, reconciliation и состояние `unknown` |
| Исчерпание ресурсов | Средняя / высокое | Timeouts, output limits, concurrency/rate limits, acknowledgement после durable save |
| RPC version drift | Средняя / высокое | Compatibility matrix, contract + реальные integration tests, adapter isolation |
| Scope creep | Высокая / среднее | Вертикальные релизы, отложенные ADR для terminal/SSO/multi-tenancy |
| Нарушение лицензии/атрибуции | Низкая / высокое | Источники, роли авторов, совместимые лицензии, отсутствие opaque binary blobs |
| Название/имитация аффилиации | Низкая / среднее | Проверка naming до релиза, явное заявление об отсутствии аффилиации с Rapid7 |
| Утечка через demo/logs | Средняя / высокое | Sanitized evidence, synthetic accounts, pre-publication review и secret scanning |

Реестр пересматривается на каждом milestone. Для новых high/critical рисков нужен владелец, срок и проверяемая мера.

## 3. Безопасная лаборатория

Минимальная конфигурация:

- отдельная host-only/internal network без маршрута к production;
- vulnerable и patched targets с точными версиями;
- snapshots до эксплуатации и после чистой настройки;
- отдельные synthetic credentials, не используемые elsewhere;
- ограничение исходящих соединений там, где они не нужны;
- журнал версий, команд и результатов с sanitization перед публикацией;
- физическое/сетевое отключение стенда после работы, если он не нужен постоянно.

При исследовании DoS или нестабильного поведения не использовать такой сценарий как первый модуль. Не доказывать уязвимость разрушением сервиса, если доступен менее опасный метод.

## 4. Responsible disclosure workflow

Если обнаружена новая уязвимость:

1. Не публиковать PoC, технические детали и эксплуатирующий модуль.
2. Зафиксировать минимально необходимые доказательства и защитить материалы.
3. Определить vendor/security contact и использовать официальный канал.
4. При необходимости обратиться к Rapid7 по их disclosure policy; для нового CVE upstream указывает контакт `cve@rapid7.com` с номером PR, когда это применимо.
5. Согласовать сроки, affected versions, credit и безопасный момент публикации.
6. Только после разрешения/истечения согласованного процесса подготовить публичный модуль и документацию.

При исследовании уязвимости самого Metasploit использовать канал Rapid7 security, а не публичную issue.

## 5. Threat boundaries Web UI

Доверенные зоны не смешиваются:

```text
Пользователь / браузер — недоверенный ввод
        ↓
Rails web — authentication, authorization, validation
        ↓
Workers — отдельная привилегированная зона выполнения
        ↓
Metasploit RPC — мощный security-sensitive API
        ↓
Цели — только разрешённая лаборатория/scope
```

Дополнительно:

- Metasploit output и module metadata не считаются доверенными.
- PostgreSQL не защищает plaintext token при утечке дампа; ключи шифрования хранятся отдельно.
- Browser не получает RPC token и не обращается к Metasploit напрямую.
- Jobs не принимают произвольные class/method names из params.
- Approval и confirmation не заменяют серверную авторизацию.
- Audit полезен только если неизменяем обычным оператором и не содержит секреты.

## 6. Реагирование на инцидент

При подозрении на неавторизованный запуск или утечку:

1. Остановить новые dispatch/scheduler и при необходимости изолировать instance от target network.
2. Не удалять audit/logs; сохранить минимально необходимые forensic данные без дальнейшего распространения секретов.
3. Отозвать и заменить скомпрометированные токены/credentials.
4. Определить affected scopes, users, runs и версии приложения.
5. Уведомить владельцев затронутых систем по установленному процессу.
6. Восстановить известную конфигурацию, проверить controls и только затем возобновить работу.
7. Оформить postmortem и добавить regression/security checks.

Автоматический retry после инцидента запрещён до анализа состояния.

## 7. Pre-publication gate

Перед публичным PR, релизом, статьёй или видео:

- [ ] Все цели были авторизованы, disclosure завершён.
- [ ] Нет реальных IP/hostnames/credentials/tokens/loot и чувствительных paths.
- [ ] Console scenarios и тестовые результаты действительно получены, а не сгенерированы.
- [ ] Источники и авторы указаны, лицензии совместимы.
- [ ] Использование AI раскрыто там, где этого требует upstream.
- [ ] Статус PR/merge/release сформулирован точно.
- [ ] Demo показывает lab и не предлагает массового или неавторизованного применения.
