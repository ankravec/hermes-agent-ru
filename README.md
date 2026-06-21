# Hermes Agent Russian Localization

Неофициальная русификация Hermes Agent Desktop.

Этот репозиторий содержит community patch для добавления русского языка в desktop-интерфейс Hermes Agent: sidebar, composer, intro, настройки языка и верхнее macOS/Electron меню.

> Неофициальный проект. Hermes Agent принадлежит Nous Research. Этот репозиторий не связан с Nous Research и не является официальной поставкой Hermes.

![Hermes Agent на русском](screenshots/hermes-agent-ru.jpg)

## Что делает скрипт

- Находит локальный checkout Hermes Agent: по умолчанию `~/.hermes/hermes-agent`.
- Проверяет, не применена ли русификация уже.
- Накладывает patch `patches/hermes-russian-localization.patch`.
- Ставит `display.language: ru` в Hermes config-файлах.
- Запускает targeted i18n tests и typecheck.
- Собирает desktop через `npm run pack`.
- Перезапускает packaged `Hermes.app` на macOS.

Коммит в Hermes repo по умолчанию **не** создается. Если нужен коммит, запустите с `--commit`.

## Быстрый старт

```bash
git clone https://github.com/<your-github-login>/hermes-agent-ru.git
cd hermes-agent-ru
./install.sh
```

Если Hermes repo находится не в `~/.hermes/hermes-agent`:

```bash
./install.sh --repo /path/to/hermes-agent
```

Проверка без изменений:

```bash
./install.sh --dry-run
```

## Опции

```bash
./install.sh --help
```

Основные флаги:

- `--repo PATH` — путь к локальному Hermes Agent repo.
- `--dry-run` — проверить, что patch применим, без изменений.
- `--no-verify` — не запускать тесты/typecheck.
- `--no-pack` — не собирать desktop.
- `--no-restart` — не перезапускать Hermes.app.
- `--commit` — создать commit в Hermes repo после применения patch.

## Требования

- macOS для автоматического перезапуска packaged `Hermes.app`.
- Локальный Hermes Agent checkout, обычно `~/.hermes/hermes-agent`.
- Установленные зависимости desktop app (`node`, `npm`, `node_modules`) в Hermes repo.

На Linux/Windows patch может примениться к исходникам, но автоматический restart packaged macOS app не сработает. Используйте `--no-restart`.

## Совместимость

Patch подготовлен по локальной русификации Hermes Agent Desktop, проверенной около upstream commit `6092be413` и локальной сборки `v0.16.0`.

Если upstream поменяет i18n или desktop menu, `git apply -3` может попросить ручной merge. В таком случае смотрите:

```text
docs/update-guide.md
```

## Что входит в patch

- `apps/desktop/src/i18n/ru.ts`
- `apps/desktop/src/i18n/types.ts`
- `apps/desktop/src/i18n/languages.ts`
- `apps/desktop/src/i18n/catalog.ts`
- `apps/desktop/src/i18n/context.tsx`
- `apps/desktop/src/components/chat/intro.tsx`
- `apps/desktop/electron/main.cjs`
- tests для i18n language/context behavior

Patch намеренно не трогает `apps/desktop/src/components/chat/intro-copy.jsonl`, потому что этот файл не locale-aware.

## English

Unofficial Russian localization patch for Hermes Agent Desktop. Clone this repo and run `./install.sh`. This is a community project, not an official Nous Research distribution.

## License

The helper scripts and documentation in this repository are released under the MIT License.

Hermes Agent is MIT licensed by Nous Research. See `THIRD_PARTY_NOTICES.md`.
