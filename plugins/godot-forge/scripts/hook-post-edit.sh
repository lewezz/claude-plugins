#!/usr/bin/env bash
# PostToolUse hook (Write|Edit|MultiEdit): lint + build after editing .cs / .tscn / .tres.
# On failure exits 2 so Claude sees the error and fixes it right away.
# Does nothing outside Godot projects.
GF_HOME="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
INPUT="$(cat)"
FILE="$(printf '%s' "$INPUT" | tr -d '\n' | sed -nE 's/.*"file_path"[[:space:]]*:[[:space:]]*"([^"]*)".*/\1/p' | sed 's/\\\\/\//g')"
case "$FILE" in
  *.cs|*.tscn|*.tres) ;;
  *) exit 0 ;;
esac
source "$GF_HOME/scripts/lib.sh"
gf_load
[[ -n "$GODOT_PROJECT_DIR" && -f "$GODOT_PROJECT_DIR/project.godot" ]] || exit 0
[[ -f "$FILE" ]] || exit 0

OUT="$("$GF_HOME/bin/gft-check" "$FILE" 2>&1)"; C1=$?
C2=0
if [[ "$FILE" == *.cs && "${GF_AUTOBUILD:-1}" != "0" && $C1 -eq 0 && -n "$GODOT_CSPROJ" ]]; then
  OUT2="$("$GF_HOME/bin/gft-build" 2>&1)"; C2=$?
  [[ $C2 -ne 0 ]] && OUT="$OUT"$'\n'"$OUT2"
fi
if [[ $C1 -ne 0 || $C2 -ne 0 ]]; then
  {
    echo "[godot-forge] Problems after editing $(gf_relpath "$FILE"):"
    echo "$OUT"
    echo "Fix them before continuing (load the godot-csharp skill if unsure about the Godot 4 API)."
  } >&2
  exit 2
fi
# Non-blocking warnings: shown, not blocking
if grep -q 'WARN' <<<"$OUT"; then echo "$OUT" >&2; fi
exit 0
