# Changelog

Semantic versioning. Bump `version` in `.claude-plugin/plugin.json` on each release and tag `godot-forge-vX.Y.Z`.

## 0.3.1 — 2026-12-22
Ideas adopted after reviewing an external agent-config repo (dotagents): only what fits a game workflow.
- `playtest-critic`: coverage now includes every overlay open and two extra window sizes; every score cites a sheet (`?` when not captured); P0/P1 reserved for concrete player-facing failures; new `VERDICT: SHIP | FIX FIRST` line.
- `godot-reviewer`: try to disprove each blocking item before reporting it; new check for silent failures (`?.`, `GetNodeOrNull`, empty `catch` hiding miswired scenes) and hollow tests.
- `game` / `feature`: P2 critic items are not looped on; tool or skill problems are logged to `.godot-forge/friction.log` to feed plugin fixes.
- `quality-bar`: HUD and menus must survive 1024x768 and ultrawide.

## 0.3.0 — 2026-12-21
Re-run of round 2 with 0.3.0: 57 min / $12.81 (0.2.0: 247 min / $57.56; plain Claude: 52 min / $8.19), same content and looks as plain Claude, plus 46 tests and an autoplay bot that wins.

Redesign driven by a 2-round evaluation against plain Claude Code (2D platformer, 3D wave defense): the agent relay cost 2.3-4.7x the time and 2.8-7x the money of a plain session and still shipped less content and worse looks. The new model: the main session builds, the plugin supplies craft, a quality bar, fresh-eyes critics and tools.
- **BREAKING: agents reduced to 2.** Removed the 13 implementing agents (`game-designer`, `godot-architect`, `gameplay-dev`, `godot-qa`, `gamefeel-expert`, `qol-designer`, `ui-designer`, `narrative-designer`, `2d-artist`, `3d-artist`, `audio-designer`, `level-designer`, `technical-artist`, `release-engineer`); their knowledge stays in the skills. New `playtest-critic` (plays the build, reads screenshot sheets, ranks issues by player impact). `godot-reviewer` now focuses on bugs a player would hit, max 10 blocking items.
- **New `game` workflow**: builds a whole game from a brief — design one-pager, playable core first, content sized for play time, shell and audio, ≥2 screenshot-critique-fix art/feel loops, playtest critic, autoplay bot proof, review. `feature` hands over to it when the project has no gameplay yet.
- **New skills**: `quality-bar` (ship bar and the tells of a cheap prototype) and `art-direction` (palette, framing math, layered 2D, drawn characters, generated tiles, low-poly 3D, WorldEnvironment mood, UI styling, screenshot checklist).
- **Workflows rewritten** (`feature`, `polish`, `bug`, `playtest`, `qol-audit`): the main session implements; subagents only for critique and review, always in the foreground (headless `claude -p` killed background agents after 10 min).
- **Lighter docs**: `docs/design.md` one-pager replaces the GDD, ADRs and long specs; specs only for features touching >3 systems (≤30 lines).
- **gft-run**: `-S N` contact sheets (one image, up to 12 thumbnails), `--res WxH`, and `-- args` passed to the game (reach any moment with debug args). The bridge gains `--gf-sheet*`.
- **Hook**: build errors only block when they are in the edited file; errors in files not written yet are reported without blocking.
- **SessionStart** warns when the `gft-run` on PATH is not this plugin's (an older installed version shadowing it) and prints the PATH prefix to use.
- **gft-init** creates `.runsettings` (GODOT_BIN) instead of docs templates; `gft-test` uses it automatically, so plain `dotnet test` works too.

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
