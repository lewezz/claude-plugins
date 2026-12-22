#!/usr/bin/env bash
# PostToolUse hook (Write|Edit|MultiEdit): lpf-check on the edited file.
# Exits 2 (Claude sees it and fixes it) only for ERRORs in that file; warnings do not block.
# Does nothing outside projects with a .landingpage-forge/ folder.
LPF_HOME="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
INPUT="$(cat)"
FILE="$(printf '%s' "$INPUT" | tr -d '\n' | sed -nE 's/.*"file_path"[[:space:]]*:[[:space:]]*"([^"]*)".*/\1/p' | sed 's/\\\\/\//g')"
case "$FILE" in
  *.astro|*.html|*.css|*.scss|*.js|*.mjs|*.ts|*.jsx|*.tsx|*.vue|*.svelte) ;;
  *) exit 0 ;;
esac
[[ -f "$FILE" ]] || exit 0
source "$LPF_HOME/scripts/lib.sh"
cd "$(dirname "$FILE")" 2>/dev/null || exit 0
lpf_load
[[ -d "$LPF_ROOT/.landingpage-forge" ]] || exit 0
command -v node >/dev/null 2>&1 || exit 0
case "$(pwd -P)/" in "$LPF_ROOT"/*) ;; *) exit 0 ;; esac
OUT="$(node "$LPF_HOME/scripts/check.mjs" "$(pwd -P)/$(basename "$FILE")" 2>&1)"
if [[ $? -ne 0 ]]; then
  { echo "[landingpage-forge] Problems in the edited file:"; echo "$OUT"; } >&2
  exit 2
fi
grep -q 'WARN' <<<"$OUT" && echo "$OUT" >&2
exit 0
