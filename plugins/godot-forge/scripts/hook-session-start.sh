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
P="$(command -v gft-run 2>/dev/null)"
if [[ -z "$P" || ! "$P" -ef "$GF_HOME/bin/gft-run" ]]; then
  echo "WARNING: gft-run on PATH is ${P:-missing}, not this plugin's (another godot-forge version?). Run the tools as: export PATH=\"$GF_HOME/bin:\$PATH\"; gft-..."
fi
echo "Tools on PATH: gft-check (lint), gft-build, gft-run (run, simulate input, -S screenshot sheets), gft-test, gft-import, gft-init."
echo "New game from a brief: godot-forge:game workflow. Feature: godot-forge:feature. Design doc: docs/design.md. Load godot-csharp before writing Godot C#."
exit 0
