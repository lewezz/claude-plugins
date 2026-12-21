# godot-forge

**Claude Code** plugin for building games in **Godot 4 with C#**: workflows that build whole games and features end to end, game-dev craft knowledge, a quality bar, fresh-eyes critics, verification tools and hooks. Install once; it works in any project by detecting the Godot project you are in.

## How it works

The main Claude session is the **lead developer and builds the game itself**: one author holding the whole game in context makes a more coherent game, faster, than a relay of agents re-reading the project. The plugin gives that author:
- **Craft knowledge** in skills: Godot 4 C# pitfalls, scenes, patterns, game feel, art direction without assets, UI, audio, levels, testing, performance, export.
- **A quality bar** (`quality-bar`) and screenshot-driven loops: contact sheets of key moments, critiqued against a checklist and fixed, at least twice.
- **Fresh eyes** as subagents: `playtest-critic` plays the build and ranks issues by player impact; `godot-reviewer` hunts real bugs. They run in the foreground, once or twice per job.
- **Tools** that make verification fast and reproducible: lint, build, unattended runs with simulated input, screenshot sheets, tests.

## What it includes

| Type | Items |
|---|---|
| **Workflows** | `/godot-forge:game` (new game from a brief), `/godot-forge:feature`, `/godot-forge:polish`, `/godot-forge:bug`, `/godot-forge:playtest`, `/godot-forge:qol-audit`, `/godot-forge:init` (manual only) |
| **Agents** | `playtest-critic` (plays, looks, ranks issues), `godot-reviewer` (bug-focused code review) |
| **Knowledge skills** | `quality-bar`, `art-direction`, `game-design`, `game-feel`, `godot-csharp`, `godot-scenes`, `godot-patterns`, `godot-verify`, `godot-testing`, `godot-ui`, `qol-ux`, `godot-audio`, `level-design`, `narrative`, `godot-2d-art`, `godot-3d-art`, `godot-shaders-vfx`, `godot-performance`, `godot-export` |
| **Tools** (on PATH) | `gft-init`, `gft-check`, `gft-build`, `gft-run`, `gft-test`, `gft-import` |
| **Hooks** | Session start: detects the Godot project. After editing `.cs`/`.tscn`/`.tres`: linter and build; blocks only on errors in the edited file |
| **In-game bridge** | `GodotForgeBridge` autoload (GDScript, inactive by default): simulated input, screenshots, contact sheets, scene-tree report |

Claude launches the workflows on its own when a request fits (except `init`); you can also invoke them by name.

## Requirements

- Claude Code with plugin support
- Godot 4 **.NET edition** and the .NET SDK
- Bash (on Windows, Git Bash, already required by Claude Code)
- Optional: `jq`; `xvfb-run` on Linux without a display for screenshots

## Install

```
/plugin marketplace add lewezz/claude-plugins
/plugin install godot-forge@forge-plugins
```
Or from a local folder: `/plugin marketplace add /path/to/claude-plugins`. Try without installing: `claude --plugin-dir /path/to/claude-plugins/plugins/godot-forge`. Check: `claude plugin validate /path/to/claude-plugins/plugins/godot-forge`.

## Using it in a project

```
cd my-game
claude
> /godot-forge:init
> /godot-forge:game A top-down roguelite where you are a lantern spirit... --auto
> /godot-forge:feature The player can double jump
> /godot-forge:polish the dash feels weak and the cave looks flat
> /godot-forge:bug The enemy walks through walls when turning
> /godot-forge:playtest
> /godot-forge:qol-audit
```

`/godot-forge:init` creates `.godot-forge/config.env`, the bridge autoload (`addons/godot_forge/`, active only with `--gf-*` args and in debug builds), a `.runsettings` for GdUnit4, and a `## Godot project` section in `CLAUDE.md`.

### Game flow (`/godot-forge:game`)
```
design one-pager  → docs/design.md: pillars, content sized for play time, art direction with numbers, done criteria
M1 playable core  → real scene structure, final camera framing, verified with runs and a screenshot sheet
M2 content        → all enemies/levels/upgrades, data in Resources, 15-40 focused tests
M3 shell + sound  → menus, HUD, pause, persisted options, gamepad navigation, audio on every event
M4 art + feel     → ≥2 screenshot-critique-fix loops (art-direction, quality-bar), juice
playtest-critic   → ranked issues from a fresh-eyes playthrough → fix P0/P1
prove it          → autoplay bot wins headless, idle run loses, tests, 0 warnings, clean long run
godot-reviewer    → blocking bugs fixed
close             → README, status, what a human should play-test
```
`feature` follows the same idea at feature size, and hands over to `game` when the project has no gameplay yet.

### Tools
```bash
gft-check                       # Godot 4 C# linter + .tscn validation
gft-build                       # dotnet build with condensed errors
gft-import                      # headless asset import, lists failed files
gft-run res://Level.tscn -f 300 -i "wait:30,move_right:90,jump:5" -w "Player:velocity"
gft-run -S 60 -f 600 res://game.tscn -- --game-wave=3   # contact sheet of a moment, using the game's debug args
gft-test                        # GdUnit4 / GoDotTest / custom command
gft-init --check                # environment diagnostics
```
`gft-run` uses `--fixed-fps`, so 1 frame = 1 physics tick and runs are reproducible. Results go to `.godot-forge/out/run-<date>/` (`log.txt`, `report.json`, `sheet.png`, screenshots).

## Configuration (`.godot-forge/config.env`)

| Variable | Default | |
|---|---|---|
| `GODOT_PROJECT_DIR` | auto-detected | folder with `project.godot` |
| `GODOT_CSPROJ` | auto-detected | |
| `GODOT_BIN` | searches `godot-mono`, `godot`… on PATH and `/Applications` | On Windows, the `*_console.exe` |
| `GF_TEST_FRAMEWORK` | `auto` | `gdunit4`, `godottest` or `custom` (with `GF_TEST_CMD`) |
| `GF_TEST_SETTINGS` | `.runsettings` if present | test settings passed to `dotnet test` |
| `GF_AUTOBUILD` | `1` | `0` disables the build after each edit (linter stays on) |
| `GF_FIXED_FPS` | project physics ticks (60) | frame rate `gft-run` passes to `--fixed-fps` |

## Headless use (`claude -p`, CI, scripts)

Workflows run subagents in the foreground, so print mode does not kill them. If you write your own orchestration with background agents, set `CLAUDE_CODE_PRINT_BG_WAIT_CEILING_MS=0`.

## Per-project customization

Game-specific knowledge lives in the game repo: `CLAUDE.md` (conventions, created by `init`), `docs/design.md`, and `.claude/skills/<name>/SKILL.md` for the game's own recipes ("how to add an enemy to this game").

## Continuous improvement

When Claude makes the same mistake twice, turn it into a rule: in `godot-csharp` if it is general Godot, in `gft-check` (`CS_RULES`) if a pattern can detect it, in `quality-bar` / `art-direction` if it is about the result, or in the project's `CLAUDE.md` if it is game-specific.

## Known limitations

- `gft-check` uses regex heuristics and may give false positives; `gft-build` has the final word.
- No screenshots in `--headless`: `-s`/`-S` open a window (xvfb on Linux without a display).
- The GdUnit4Net scene API changes between major versions; check the installed version.
- Claude.ai and Cowork do not install plugins with `bin/`. This plugin is for Claude Code.
