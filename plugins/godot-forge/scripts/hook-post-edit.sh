#!/usr/bin/env bash
# Hook PostToolUse (Write|Edit|MultiEdit): lint + build tras editar .cs / .tscn / .tres.
# Si algo falla sale con código 2 para que Claude vea el error y lo corrija en el momento.
# En proyectos que no son Godot no hace nada.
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

OUT="$("$GF_HOME/bin/gf-check" "$FILE" 2>&1)"; C1=$?
C2=0
if [[ "$FILE" == *.cs && "${GF_AUTOBUILD:-1}" != "0" && $C1 -eq 0 && -n "$GODOT_CSPROJ" ]]; then
  OUT2="$("$GF_HOME/bin/gf-build" 2>&1)"; C2=$?
  [[ $C2 -ne 0 ]] && OUT="$OUT"$'\n'"$OUT2"
fi
if [[ $C1 -ne 0 || $C2 -ne 0 ]]; then
  {
    echo "[godot-forge] Problemas tras editar ${FILE#$GF_REPO/}:"
    echo "$OUT"
    echo "Corrígelos antes de seguir (carga la skill godot-csharp si dudas de la API de Godot 4)."
  } >&2
  exit 2
fi
# Avisos no bloqueantes: se muestran pero no se bloquea
if grep -q 'WARN' <<<"$OUT"; then echo "$OUT" >&2; fi
exit 0
