---
name: init
description: Prepare the current Godot C# project for the godot-forge agents (config, test bridge, docs) and check the environment. Modifies project files, so it only runs when the user invokes it.
disable-model-invocation: true
---

# Initialize godot-forge in this project

Reply to the user in the user's language; write code, comments and repo docs in English unless the project's CLAUDE.md says otherwise.

1. Run `gft-init --check` and show the diagnostics. If Godot .NET, dotnet or the `.csproj` is missing, explain how to fix it (on Windows `GODOT_BIN` must point to the `*_console.exe`; the `.csproj` is created by opening the project in the editor → Project → Tools → C# → Create C# solution) and stop.
2. Run `gft-init`. Explain each change in one line (config, `GodotForgeBridge` autoload, docs, .gitignore).
3. Run `gft-import`, `gft-build` and `gft-run --no-build -f 60`. If something fails, diagnose: do not continue until the game starts.
4. Read `project.godot` (name, main scene, input actions, autoloads, layers) and walk the project structure. Then:
   - If `docs/gdd.md` is the empty template and the project has content, fill what can be deduced from the code (controls, entities, scenes), marking unconfirmed items `(deduced)`, and ask the user for the vision and pillars.
   - Add (or update) a `## Godot project` section in the repo root `CLAUDE.md` with: Godot and SDK version, project path, main scene, observed conventions (namespaces, folders, names), autoloads, input actions, and "Use the godot-forge agents and verify with gft-check/gft-build/gft-run/gft-test". Max ~30 lines. Do not duplicate what it already says.
5. If there are no tests, offer to set up GdUnit4 (`godot-testing` skill) as the next step.

End with a 3-5 line summary: what is ready, what is missing and the command to start (`/godot-forge:feature <description>`).
