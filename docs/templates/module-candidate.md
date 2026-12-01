# Карточка кандидата на модуль Metasploit

> Копировать в research note для каждого кандидата. Не переносить сюда секреты и реальные цели.

## Идентификация

- **Внутренний ID:** `<MSF-CANDIDATE-NNN>`
- **Статус:** `idea / screening / assigned / lab / implementation / local-verification / PR / review / merged / closed / archived`
- **Дата создания и обновления:** `<YYYY-MM-DD>`
- **Продукт и компонент:** `<...>`
- **CVE / advisory:** `<...>`
- **Тип уязвимости:** `<...>`
- **Affected versions:** `<...>`
- **Fixed versions / branches:** `<...>`
- **Предполагаемый тип модуля:** `exploit / auxiliary / post`
- **Предполагаемый путь:** `<modules/...>`

## Источники и атрибуция

- **Vendor advisory:** `<URL>`
- **Первооткрыватель:** `<name + source>`
- **Публичный PoC:** `<URL, author, date>`
- **Лицензия PoC / разрешение на использование:** `<...>`
- **Другие технические источники:** `<...>`
- **Роль автора будущего модуля:** `<research / implementation / testing>`

## Duplicate search

Указать не только вывод, но и проверенные ссылки/запросы.

- **Дата поиска:** `<YYYY-MM-DD>`
- **Поиск по upstream modules/docs:** `<queries + result + links>`
- **Open/closed issues:** `<links + result>`
- **Open/closed PR:** `<links + result>`
- **`suggestion-module` issue:** `<URL or none>`
- **Назначена ли issue на автора:** `<yes/no/not applicable + evidence>`
- **Похожие modules/mixins/libraries:** `<paths>`
- **Риск дублирования:** `<low/medium/high + explanation>`

## Обязательные фильтры

- [ ] Уязвимость публично раскрыта; disclosure не нарушается.
- [ ] Уязвимое ПО легально доступно и воспроизводимо.
- [ ] Исправленная версия или другой negative control доступен.
- [ ] Нет существующего модуля и активного дублирующего PR.
- [ ] Полезный результат соответствует acceptance guidelines.
- [ ] Можно исследовать без неприемлемого воздействия на внешние системы.
- [ ] Источники, атрибуция и лицензии понятны.

Если хотя бы один пункт не выполнен, объяснить блокер и не начинать полноценную реализацию.

## Оценка

| Критерий | Балл 0–2 | Доказательство |
|---|---:|---|
| Воспроизводимость |  |  |
| Польза сообществу |  |  |
| Уникальность |  |  |
| Надёжность |  |  |
| Безопасный check |  |  |
| Доступность evidence |  |  |
| Атрибуция/лицензия |  |  |
| **Итого** | **/14** |  |

**Решение:** `принять / запасной / отклонить / заблокирован`

**Причина:** `<...>`

## Лаборатория

- **Host / isolation:** `<...>`
- **Vulnerable image/version/config:** `<...>`
- **Patched image/version/config:** `<...>`
- **Synthetic accounts:** `<references only, no passwords>`
- **Snapshot names:** `<...>`
- **Setup instructions:** `<link to reproducible sanitized notes>`
- **Ограничения среды:** `<...>`

## Предварительный дизайн модуля

- **Цель и ожидаемый результат:** `<...>`
- **Framework superclass/mixins:** `<...>`
- **Переиспользуемые helpers:** `<...>`
- **Нужен ли reusable library code:** `<yes/no + rationale>`
- **Метод check и его доказательство:** `<...>`
- **Targets, которые реально будут проверены:** `<...>`
- **Stability / SideEffects / Reliability:** `<expected, verify in testing>`
- **Cleanup и повторный запуск:** `<...>`
- **Известные ограничения:** `<...>`

## Матрица проверки

| Сценарий | Ожидаемый результат | Фактический результат / evidence |
|---|---|---|
| Vulnerable version |  |  |
| Patched version |  |  |
| Wrong service/application |  |  |
| Unreachable target |  |  |
| Invalid options/input |  |  |
| Repeat/cleanup, если применимо |  |  |
| Additional tested target |  |  |

## PR и портфолио

- **Topic branch:** `<...>`
- **Upstream PR:** `<URL>`
- **AI tools и роль:** `<...>`
- **Review summary:** `<...>`
- **Merge commit / closed reason:** `<URL + actual status>`
- **Что улучшить в следующем вкладе:** `<...>`
