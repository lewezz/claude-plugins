# Changelog

Semantic versioning. Bump `version` in `.claude-plugin/plugin.json` on each release and tag `godot-forge-vX.Y.Z`.

## 0.2.0 — 2026-12-19
- **English everywhere**: skills, agents, templates, tool output, hook feedback, bridge messages, docs. Agents and workflows reply to the user in the user's language and write code/docs in English unless the project's CLAUDE.md says otherwise.
- **Tools renamed** `gf-*` → `gft-*` (`gft-init`, `gft-check`, `gft-build`, `gft-run`, `gft-test`). Env vars (`GF_*`, `GODOT_*`), bridge args (`--gf-*`), `GodotForgeBridge` and `.godot-forge/` are unchanged.
- **New tool `gft-import`**: headless asset (re)import; reports import errors and assets left with `valid=false` (Godot exits 0 even when imports fail). Falls back to `--editor --quit` on Godot versions without `--import`.
- **Naming**: plugin display name is `godot-forge`.
- **10 specialist agents**: `gamefeel-expert`, `qol-designer`, `ui-designer`, `narrative-designer`, `2d-artist`, `3d-artist`, `audio-designer`, `level-designer`, `technical-artist`, `release-engineer`.
- **11 knowledge skills**: `game-feel`, `qol-ux`, `godot-ui`, `narrative`, `godot-2d-art`, `godot-3d-art`, `godot-shaders-vfx`, `godot-audio`, `level-design`, `godot-performance`, `godot-export`.
- **Workflows**: `feature`, `bug` and `playtest` are now model-invocable (descriptions say when to use them and when not); new `polish` and `qol-audit` workflows; `feature` involves specialists after the architect step; specs gain a "Specialists" field. `init` stays manual.
- **Fixes from the first real test (Godot 4.7.2 .NET, macOS)**:
  - `gft-check` without arguments checked nothing on macOS (bash 3.2 has no `mapfile`).
  - `gft-run` passes `--fixed-fps`: 1 frame = 1 physics tick, so simulated input is deterministic (headless runs used to skip physics ticks).
  - `gft-run` hides engine-internal stack frames from C# exceptions.
  - `gft-test` sets `DOTNET_ROLL_FORWARD=LatestMajor` (like Godot) and summarizes restore/runtime errors, falling back to the log tail.
  - `gf_timeout` has a pure-bash fallback when `timeout`/`gtimeout` are missing.
  - `godot-testing`: `SimulateActionPress` (hold) vs `SimulateActionPressed` (tap), `SimulateFrames(n, ms)`, and the GdUnit4 package version mismatch (NU1605).
- `tests/smoke.sh`: smoke test with a fake project and fake `godot`/`dotnet` binaries.

## 0.1.0 — 2026-12-11
- First version: 5 agents (game-designer, godot-architect, gameplay-dev, godot-qa, godot-reviewer).
- Workflows: init, feature, bug, playtest.
- Skills: godot-csharp, godot-scenes, godot-verify, godot-testing, godot-patterns, game-design.
- Tools with the old `gf-` prefix: init, check, build, run, test (renamed to `gft-*` in 0.2.0).
- Hooks: project detection at session start; lint + build after editing .cs/.tscn/.tres.
- GodotForgeBridge test bridge (simulated input, screenshots, scene tree report).
