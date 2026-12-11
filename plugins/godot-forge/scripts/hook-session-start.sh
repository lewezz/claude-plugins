#!/usr/bin/env bash
# Hook SessionStart: si el directorio es un proyecto Godot, da contexto breve a Claude.
GF_HOME="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "$GF_HOME/scripts/lib.sh"
gf_load 2>/dev/null
[[ -n "$GODOT_PROJECT_DIR" && -f "$GODOT_PROJECT_DIR/project.godot" ]] || exit 0
NAME="$(sed -nE 's/^config\/name="(.*)"/\1/p' "$GODOT_PROJECT_DIR/project.godot" | head -n1)"
echo "[godot-forge] Proyecto Godot detectado: ${NAME:-sin nombre} (${GODOT_PROJECT_DIR#$GF_REPO/})."
if [[ ! -f "$GF_CONFIG" ]] || ! grep -q godot_forge_bridge "$GODOT_PROJECT_DIR/project.godot"; then
  echo "No está inicializado para agentes: sugiere al usuario ejecutar /godot-forge:init."
fi
[[ -z "$GODOT_CSPROJ" ]] && echo "AVISO: no hay .csproj; este plugin está pensado para Godot con C#."
echo "Herramientas en PATH: gf-check (lint), gf-build, gf-run (ejecutar/capturar/simular input), gf-test, gf-init."
echo "Documentación del juego en docs/ (gdd.md, backlog.md, specs/, adr/). Antes de escribir C# de Godot carga la skill godot-csharp."
exit 0
