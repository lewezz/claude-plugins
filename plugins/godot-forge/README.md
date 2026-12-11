# godot-forge

**Claude Code** plugin with an agent team, skills, verification tools and hooks for building games in **Godot 4 with C#**. Install once; it works in any project by detecting the Godot project you are in.

## What it includes

| Type | Items |
|---|---|
| **Core agents** | `game-designer`, `godot-architect`, `gameplay-dev`, `godot-qa`, `godot-reviewer` |
| **Specialist agents** | `gamefeel-expert`, `qol-designer`, `ui-designer`, `narrative-designer`, `2d-artist`, `3d-artist`, `audio-designer`, `level-designer`, `technical-artist`, `release-engineer` |
| **Workflows** | `/godot-forge:init` (manual only), `/godot-forge:feature`, `/godot-forge:bug`, `/godot-forge:playtest`, `/godot-forge:polish`, `/godot-forge:qol-audit` |
| **Knowledge skills** | `godot-csharp`, `godot-scenes`, `godot-verify`, `godot-testing`, `godot-patterns`, `game-design`, `game-feel`, `qol-ux`, `godot-ui`, `narrative`, `godot-2d-art`, `godot-3d-art`, `godot-shaders-vfx`, `godot-audio`, `level-design`, `godot-performance`, `godot-export` |
| **Tools** (on PATH) | `gft-init`, `gft-check`, `gft-build`, `gft-run`, `gft-test`, `gft-import` |
| **Hooks** | Session start: detects the Godot project. After editing `.cs`/`.tscn`/`.tres`: linter and build, so Claude sees errors immediately |
| **In-game bridge** | `GodotForgeBridge` autoload (GDScript, inactive by default) to simulate input, take screenshots and dump the scene tree |

Claude launches `feature`, `bug`, `playtest`, `polish` and `qol-audit` on its own when a request fits; you can also invoke them by name. `init` changes project files, so it only runs when you invoke it.

## Requirements

- Claude Code with plugin support
- Godot 4 **.NET edition** and the .NET SDK
- Bash (on Windows, Git Bash, already required by Claude Code)
- Optional: `jq`; `xvfb-run` on Linux without a display for screenshots

## Install

From the `claude-plugins` GitHub repo:
```
/plugin marketplace add TU_USUARIO/claude-plugins
/plugin install godot-forge@forge-plugins
```
Or from a local folder:
```
/plugin marketplace add /path/to/claude-plugins
/plugin install godot-forge@forge-plugins
```
Try without installing: `claude --plugin-dir /path/to/claude-plugins/plugins/godot-forge`.

Check: `claude plugin validate /path/to/claude-plugins/plugins/godot-forge`.

## Using it in a project

```
cd my-game
claude
> /godot-forge:init
> /godot-forge:feature The player can double jump
> /godot-forge:bug The enemy walks through walls when turning
> /godot-forge:playtest res://levels/Level1.tscn check the goal is reachable
> /godot-forge:polish player jump feels floaty
> /godot-forge:qol-audit
```

`/godot-forge:init` creates:
- `.godot-forge/config.env`: paths, Godot executable, test framework and autobuild. Can be committed; `GODOT_BIN` is better as an environment variable.
- `addons/godot_forge/godot_forge_bridge.gd` and its autoload in `project.godot`. Only active with `--gf-*` arguments; frees itself in release builds.
- `docs/gdd.md`, `docs/backlog.md`, `docs/specs/`, `docs/adr/`, `docs/playtests/`.
- A `## Godot project` section in the repo's `CLAUDE.md`.

### Feature flow
```
game-designer   → spec with checkable criteria + specialists needed  (pauses for approval unless --auto)
godot-architect → technical design / ADR                             (only if needed)
specialists     → feel, QoL, UI, narrative, art, audio, level, VFX, release (as the spec requires)
gameplay-dev    → implements + gft-check/gft-build/gft-run
godot-qa        → tests + verification with evidence                 (≤3 rounds with dev on failure)
godot-reviewer  → diff review                                        (blocking items go back to dev)
close           → backlog updated + what you should test by playing
```

### Tools
```bash
gft-check                       # Godot 4 C# linter + .tscn validation
gft-build                       # dotnet build with condensed errors
gft-import                      # headless asset import, lists failed files
gft-run res://Level.tscn -f 300 -i "wait:30,move_right:90,jump:5" -w "Player:velocity" -s
gft-test                        # GdUnit4 / GoDotTest / custom command
gft-init --check                # environment diagnostics
```
`gft-run` runs with `--fixed-fps`, so 1 frame = 1 physics tick and runs are reproducible. Results go to `.godot-forge/out/run-<date>/` with `log.txt`, `report.json` and screenshots.

## Configuration (`.godot-forge/config.env`)

| Variable | Default | |
|---|---|---|
| `GODOT_PROJECT_DIR` | auto-detected | folder with `project.godot` |
| `GODOT_CSPROJ` | auto-detected | |
| `GODOT_BIN` | searches `godot-mono`, `godot`… on PATH and `/Applications` | On Windows, the `*_console.exe` |
| `GF_TEST_FRAMEWORK` | `auto` | `gdunit4`, `godottest` or `custom` (with `GF_TEST_CMD`) |
| `GF_AUTOBUILD` | `1` | `0` disables the build after each edit (linter stays on) |
| `GF_FIXED_FPS` | project physics ticks (60) | frame rate `gft-run` passes to `--fixed-fps` |

## Per-project customization

The plugin carries the generic parts. Game-specific knowledge lives in the game repo:
- `CLAUDE.md`: project conventions and facts (created by `init`).
- `docs/`: design and decisions.
- `.claude/skills/<name>/SKILL.md`: the game's own skills, e.g. "how to add an enemy to this game".

## Continuous improvement

When an agent makes the same mistake twice, turn it into a rule: in `godot-csharp` if it is general Godot, in `gft-check` (`CS_RULES` array) if a pattern can detect it, or in the project's `CLAUDE.md` if it is game-specific.

## Known limitations

- `gft-check` uses regex heuristics and may give false positives. `gft-build` has the final word.
- No screenshots in `--headless`: `-s` opens a window, or use xvfb on Linux.
- The GdUnit4Net scene API changes between major versions; check the installed version.
- Claude.ai and Cowork do not install plugins with `bin/`. This plugin is for Claude Code.
