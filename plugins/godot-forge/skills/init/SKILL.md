---
name: init
description: Prepare the current Godot C# project for godot-forge (config, test bridge, test settings) and check the environment. Modifies project files, so it only runs when the user invokes it.
disable-model-invocation: true
---

# Initialize godot-forge in this project

Reply to the user in the user's language; write code, comments and repo docs in English unless the project's CLAUDE.md says otherwise.

1. Run `gft-init --check` and show the diagnostics. If Godot .NET, dotnet or the `.csproj` is missing, explain how to fix it (on Windows `GODOT_BIN` must point to the `*_console.exe`; the `.csproj` is created by opening the project in the editor → Project → Tools → C# → Create C# solution) and stop.
2. Run `gft-init`. Explain each change in one line (config, `GodotForgeBridge` autoload, `.runsettings`, .gitignore).
3. Run `gft-import`, `gft-build` and `gft-run --no-build -f 60`. If something fails, diagnose: do not continue until the game starts.
4. Read `project.godot` (name, main scene, input actions, autoloads, layers) and walk the project structure briefly. Add (or update) a `## Godot project` section in the repo root `CLAUDE.md`: Godot and SDK version, project path, main scene, conventions observed (namespaces, folders, names), autoloads, input actions, and "Build games with /godot-forge:game, features with /godot-forge:feature; verify with gft-check/gft-build/gft-run/gft-test". Max ~25 lines; do not duplicate what it already says.

End with a 3-line summary: what is ready, what is missing, and how to start (`/godot-forge:game <brief>` for a new game, `/godot-forge:feature <description>` for an existing one).
