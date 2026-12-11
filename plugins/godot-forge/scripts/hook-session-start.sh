#!/usr/bin/env bash
# SessionStart hook: if the directory is a Godot project, give Claude brief context.
GF_HOME="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "$GF_HOME/scripts/lib.sh"
gf_load 2>/dev/null
[[ -n "$GODOT_PROJECT_DIR" && -f "$GODOT_PROJECT_DIR/project.godot" ]] || exit 0
NAME="$(sed -nE 's/^config\/name="(.*)"/\1/p' "$GODOT_PROJECT_DIR/project.godot" | head -n1)"
echo "[godot-forge] Godot project detected: ${NAME:-unnamed} (${GODOT_PROJECT_DIR#$GF_REPO/})."
if [[ ! -f "$GF_CONFIG" ]] || ! grep -q godot_forge_bridge "$GODOT_PROJECT_DIR/project.godot"; then
  echo "Not initialized for agents: suggest the user run /godot-forge:init."
fi
[[ -z "$GODOT_CSPROJ" ]] && echo "WARNING: no .csproj; this plugin targets Godot with C#."
echo "Tools on PATH: gft-check (lint), gft-build, gft-run (run/screenshot/simulate input), gft-test, gft-import, gft-init."
echo "Game docs in docs/ (gdd.md, backlog.md, specs/, adr/). Load the godot-csharp skill before writing Godot C#."
exit 0
