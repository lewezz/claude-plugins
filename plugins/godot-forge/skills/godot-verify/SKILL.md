---
name: godot-verify
description: How to check that the game builds, starts, behaves and looks as expected using gft-check, gft-build, gft-run, gft-test and gft-import (unattended runs, simulated input, screenshot contact sheets, scene tree report, debug launch args, autoplay bots). Use it to verify any change, reproduce bugs or run automated playtests.
---

# Verifying a Godot game from the terminal

The tools are on PATH (provided by the plugin). If one says the project is not set up, run `gft-init`.

| Tool | What it does | When |
|---|---|---|
| `gft-check [files]` | Linter for Godot 4 C# pitfalls and .tscn validation (seconds) | After every edit (the hook already does it) |
| `gft-build` | `dotnet build` with condensed errors | After C# changes (the hook does it if `GF_AUTOBUILD=1`) |
| `gft-import` | Headless asset (re)import, lists files that failed | After adding/changing images, audio, models, fonts |
| `gft-run` | Runs the game/scene, simulates input, saves report and screenshots | To check behavior |
| `gft-test [filter]` | Runs tests (GdUnit4 / GoDotTest / custom) | Before closing a task |
| `gft-init --check` | Environment diagnostics | When Godot/dotnet is "not found" |

## gft-run in detail

```bash
gft-run                                   # main scene, 120 frames, headless
gft-run res://levels/Level1.tscn -f 300   # another scene, 5 s
gft-run -i "wait:20,move_right:60,jump:3,move_right:40" -w "Player:velocity;Player:Health"
gft-run -S 60 -f 600                      # contact sheet: one image, a thumbnail every second (max 12)
gft-run -S 45 -f 540 res://game.tscn -- --game-wave=5 --game-god   # reach a moment with the game's debug args
gft-run -s                                # single final screenshot (opens a window)
gft-run -S 30 --res 1920x1080             # another window size
```
**Prefer `-S` sheets for visual checks**: one Read shows how a whole sequence looks and moves. Use them at the end of every milestone and after every visual change.

Produces `.godot-forge/out/run-<date>/` with:
- `log.txt`: full Godot output (errors, C# exceptions, `GD.Print`).
- `report.json`: final scene tree (type, script, position, velocity, visibility), `--watch` samples every 10 frames, orphan nodes, object count.
- `sheet.png` (with `-S`): thumbnails in row-major order; the log line `[GF] sheet:` lists their frames. `shot.png` / `shot_0060.png`… with `-s`/`-e`. **Look at them with the Read tool** (it is multimodal): the only way to verify visuals.

The console output already summarizes problems. Exit codes: `0` ok, `1` crash/timeout, `2` errors in the log.

### Verifying a behavior
1. Turn the acceptance criterion into something observable: position, velocity, property, node appearing/disappearing, UI text.
2. Design the input sequence (`wait:N` lets N frames pass with no input; `a+b:N` holds two actions).
3. Use `--watch` with paths relative to the current scene (`Player`, `UI/HUD/ScoreLabel`) and properties **visible to Godot** (C# `[Export]` and public C# properties work; engine properties in snake_case: `velocity`, `text`, `global_position`).
4. Read `report.json` (with `jq` if available, or Read) and compare with the expectation. For visuals, take a screenshot and look at it.
5. To observe something not exposed, temporarily add `GD.Print("[DBG] ...")` and find it in `log.txt`; remove it afterwards.

### Limitations
- `--headless` has no rendering: no screenshots, but physics and logic work.
- `gft-run` launches Godot with `--fixed-fps` (the project's physics ticks, 60 by default): **1 frame = 1 physics tick**, 60 frames = exactly 1 s of game time, reproducible and not tied to the wall clock. No need for `-t` to speed up; use it only to change `Engine.time_scale` on purpose.
- The report's `fps` is meaningless under `--fixed-fps`; do not use it to measure performance (see `godot-performance`).
- If the main scene is a menu, run the level scene directly or pass the game's debug args after `--`.
- The bridge is only active in debug builds and with `--gf-*` arguments; it does not affect the normal game.

## Debug launch args and the autoplay bot
Make every moment of the game reachable from the command line, in debug builds only (`OS.IsDebugBuild()`), reading `OS.GetCmdlineUserArgs()`:
- `--game-start=play` (skip the menu), `--game-level=N` / `--game-wave=N`, `--game-seed=N`, `--game-god` (no damage), `--game-autowin`/`--game-autolose` to see the end screens.
- **Autoplay bot** `--game-autoplay`: a small controller that plays the real game through the same actions or methods the player uses (aim at the nearest threat, move along the critical path, buy upgrades) and quits with exit code 0 on win, 1 on loss or timeout. Run it headless as end-to-end proof: `godot --headless --path . --fixed-fps 60 -- --game-autoplay` (or `gft-run -f <frames> -- --game-autoplay` and read the log). Also run an idle variant to prove the lose state.
- **Focus**: windowed automated runs never have focus. If the game auto-pauses on focus loss, skip that when any `--gf-*` user arg is present, or sheets will show the pause menu.

## Tests

See the `godot-testing` skill. Rule: pure logic (damage, inventory, state machines) → unit test; in-scene behavior (player jumps, enemy chases) → `gft-run` with input + assertion on the report, or a GdUnit4 scene test.

## Verification report (return format)

```
VERIFICATION: <feature/bug>
- gft-check: OK | N errors
- gft-build: OK | FAILED (summary)
- gft-test: OK (N) | FAILED (which) | no tests
- gft-run: <exact command> → <what was observed> (report/screenshot path)
- Acceptance criteria: [✓] ... / [✗] ... (with evidence)
```
