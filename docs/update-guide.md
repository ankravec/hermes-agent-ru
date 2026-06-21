# Update guide

Use this guide when Hermes Agent updates and the Russian localization disappears or stops applying cleanly.

## Normal recovery

From this repository:

```bash
./install.sh
```

Or with an explicit Hermes checkout path:

```bash
./install.sh --repo /path/to/hermes-agent
```

The script checks whether Russian localization is already present, applies `patches/hermes-russian-localization.patch` when needed, sets `display.language: ru`, runs verification, packs the desktop app, and restarts Hermes on macOS.

## Check without changing files

```bash
./install.sh --dry-run
```

## If the patch conflicts

Run:

```bash
cd /path/to/hermes-agent
git status --short
git apply --check -3 /path/to/hermes-agent-ru/patches/hermes-russian-localization.patch
```

If the check fails after an upstream refactor, port the localization manually.

Main files:

```text
apps/desktop/src/i18n/ru.ts
apps/desktop/src/i18n/types.ts
apps/desktop/src/i18n/languages.ts
apps/desktop/src/i18n/catalog.ts
apps/desktop/src/i18n/context.tsx
apps/desktop/src/components/chat/intro.tsx
apps/desktop/electron/main.cjs
```

Tests:

```text
apps/desktop/src/i18n/languages.test.ts
apps/desktop/src/i18n/context.test.tsx
```

Important details:

- `types.ts`: `Locale` must include `'ru'`.
- `languages.ts`: `LOCALE_OPTIONS` must include `ru`; aliases should include `ru`, `ru-ru`, and `ru_ru`.
- `catalog.ts`: import `ru` and include it in `TRANSLATIONS`.
- `context.tsx`: locale persistence uses `localStorage` key `hermes.desktop.locale`.
- `intro.tsx`: Russian intro copy should be selected only when `locale === 'ru'`.
- `electron/main.cjs`: desktop menu labels can be translated for the packaged desktop app.

Do not put Russian copy into:

```text
apps/desktop/src/components/chat/intro-copy.jsonl
```

That file is not locale-aware, so Russian text there can appear in non-Russian UI.

## Verification

```bash
cd /path/to/hermes-agent/apps/desktop
npm run test:ui -- src/i18n/languages.test.ts src/i18n/context.test.tsx src/i18n/runtime.test.ts src/components/language-switcher.test.tsx
npm run typecheck
node --check electron/main.cjs
npm run pack
```

## Expected UI

After restart:

- macOS/Electron menu: `Файл`, `Правка`, `Вид`, `Окно`, `Справка`.
- Sidebar: `Новая сессия`, `Навыки и инструменты`, `Сообщения`, `Артефакты`.
- Search placeholder: `Поиск сессий...`.
- Sections: `ЗАКРЕПЛЕННЫЕ`, `СЕССИИ`.
- Composer and intro text are Russian.
