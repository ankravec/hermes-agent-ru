#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO="${HERMES_REPO:-${HOME}/.hermes/hermes-agent}"
PATCH_FILE="${PATCH_FILE:-${SCRIPT_DIR}/../patches/hermes-russian-localization.patch}"

# Default is the normal post-update repair flow: patch, verify, pack, restart.
# Commit is opt-in because this is a public helper running in someone else's repo.
RUN_VERIFY=1
RUN_PACK=1
RUN_RESTART=1
RUN_COMMIT=0
DRY_RUN=0

usage() {
  cat <<'USAGE'
Usage: russify-hermes.sh [options]

Restores the local Russian Hermes Desktop localization after an upstream update.
With no options it runs the normal repair flow: patch, profile language fix,
verification, desktop pack, and Hermes restart.

Options:
  --repo PATH     Hermes repo path (default: ~/.hermes/hermes-agent)
  --no-verify     Skip targeted desktop i18n tests and typecheck
  --no-pack       Skip npm run pack in apps/desktop
  --no-restart    Do not quit/reopen the packaged Hermes.app
  --commit        Commit localization changes
  --dry-run       Check whether the bundled patch can apply, but do not modify files
  -h, --help      Show this help

Typical after update:
  ./install.sh
USAGE
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --repo)
      REPO="${2:?--repo requires a path}"
      shift 2
      ;;
    --no-verify)
      RUN_VERIFY=0
      shift
      ;;
    --no-pack)
      RUN_PACK=0
      shift
      ;;
    --no-restart)
      RUN_RESTART=0
      shift
      ;;
    --commit)
      RUN_COMMIT=1
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      RUN_VERIFY=0
      RUN_PACK=0
      RUN_RESTART=0
      RUN_COMMIT=0
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

log() {
  printf '\n==> %s\n' "$*"
}

die() {
  echo "ERROR: $*" >&2
  exit 1
}

require_file() {
  [[ -f "$1" ]] || die "Missing required file: $1"
}

require_file "${PATCH_FILE}"
[[ -d "${REPO}/.git" ]] || die "Not a git repo: ${REPO}"

cd "${REPO}"

already_localized() {
  [[ -f apps/desktop/src/i18n/ru.ts ]] \
    && grep -q "id: 'ru'" apps/desktop/src/i18n/languages.ts \
    && grep -q "import { ru }" apps/desktop/src/i18n/catalog.ts \
    && grep -q "^[[:space:]]*ru[[:space:]]*$" apps/desktop/src/i18n/catalog.ts \
    && grep -q "hermes.desktop.locale" apps/desktop/src/i18n/context.tsx \
    && grep -q "locale === 'ru'" apps/desktop/src/components/chat/intro.tsx \
    && grep -q "Файл" apps/desktop/electron/main.cjs
}

apply_source_patch() {
  if already_localized; then
    log "Russian source localization already present; skipping source patch"
    return 0
  fi

  log "Applying bundled Russian localization patch"
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    git apply --check -3 "${PATCH_FILE}"
    log "Dry-run patch check passed"
    return 0
  fi

  if git apply --check -3 "${PATCH_FILE}"; then
    git apply -3 --whitespace=nowarn "${PATCH_FILE}"
    return 0
  fi

  die "Could not apply localization patch. Upstream files likely changed; inspect docs/update-guide.md and resolve manually."
}

update_profile_configs() {
  if [[ "${DRY_RUN}" -eq 1 ]]; then
    log "Dry-run: skipping profile config edits"
    return 0
  fi

  log "Ensuring display.language=ru in Hermes configs"
  python3 - <<'PY'
from pathlib import Path
import os

home = Path(os.path.expanduser("~"))
paths = [home / ".hermes" / "config.yaml"]
profiles = home / ".hermes" / "profiles"
if profiles.exists():
    paths.extend(sorted(profiles.glob("*/config.yaml")))

def rewrite_display(text: str) -> str:
    lines = text.splitlines()
    out = []
    i = 0
    found = False
    while i < len(lines):
        line = lines[i]
        if line == "display:":
            found = True
            out.append(line)
            i += 1
            block = []
            while i < len(lines) and (lines[i].startswith("  ") or not lines[i].strip()):
                block.append(lines[i])
                i += 1
            kept = [
                item for item in block
                if not item.startswith("  language:")
            ]
            out.append("  language: ru")
            out.extend(kept)
            continue
        out.append(line)
        i += 1
    if not found:
        if out and out[-1].strip():
            out.append("")
        out.extend(["display:", "  language: ru"])
    return "\n".join(out) + "\n"

for path in paths:
    if not path.exists():
        continue
    before = path.read_text(encoding="utf-8")
    after = rewrite_display(before)
    if after != before:
        path.write_text(after, encoding="utf-8")
        print(f"updated {path}")
    else:
        print(f"ok {path}")
PY
}

run_checks() {
  log "Running syntax check for Electron main process"
  node --check apps/desktop/electron/main.cjs

  if [[ "${RUN_VERIFY}" -eq 1 ]]; then
    log "Running targeted desktop localization tests"
    (
      cd apps/desktop
      npm run test:ui -- \
        src/i18n/languages.test.ts \
        src/i18n/context.test.tsx \
        src/i18n/runtime.test.ts \
        src/components/language-switcher.test.tsx
      npm run typecheck
    )
  fi
}

pack_desktop() {
  if [[ "${RUN_PACK}" -eq 1 ]]; then
    log "Packing Hermes Desktop"
    (cd apps/desktop && npm run pack)
  fi
}

restart_desktop() {
  if [[ "${RUN_RESTART}" -eq 1 ]]; then
    log "Restarting packaged Hermes.app"
    osascript -e 'tell application "Hermes" to quit' >/dev/null 2>&1 || true
    sleep 2
    open "${REPO}/apps/desktop/release/mac-arm64/Hermes.app"
  fi
}

commit_changes() {
  if [[ "${RUN_COMMIT}" -ne 1 || "${DRY_RUN}" -eq 1 ]]; then
    return 0
  fi
  if git diff --quiet -- apps/desktop; then
    log "No desktop source changes to commit"
    return 0
  fi
  log "Committing Russian localization changes"
  git add \
    apps/desktop/electron/main.cjs \
    apps/desktop/src/components/chat/intro.tsx \
    apps/desktop/src/i18n/catalog.ts \
    apps/desktop/src/i18n/context.test.tsx \
    apps/desktop/src/i18n/context.tsx \
    apps/desktop/src/i18n/languages.test.ts \
    apps/desktop/src/i18n/languages.ts \
    apps/desktop/src/i18n/ru.ts \
    apps/desktop/src/i18n/types.ts
  git commit -m "Restore Russian desktop locale after update"
}

apply_source_patch
update_profile_configs
run_checks
pack_desktop
restart_desktop
commit_changes

log "Done"
git status --short
