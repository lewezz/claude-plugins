---
name: game
description: Build a complete, polished game or vertical slice in a Godot C# project from a brief, end to end — one-page design, playable core first, content, art direction, game feel, audio, menus, an autoplay bot and tests — with screenshot-driven quality loops and a fresh-eyes playtest critic. Use it when the user asks for a new game, a vertical slice or "make a game where...", or when the project has no gameplay yet. Do NOT use it to add a feature to an existing game (use feature) or to fix a bug (use bug).
argument-hint: "<game brief> [--auto]"
---

# Game workflow

Brief: $ARGUMENTS

Reply to the user in the user's language; write code, comments and repo docs in English unless the project's CLAUDE.md says otherwise.

**You are the lead developer and you build the game yourself.** One author holding the whole game in context is faster and makes a more coherent game than a relay of agents re-reading the project. Subagents are only for fresh eyes: `playtest-critic` and `godot-reviewer`. **Run them in the foreground and wait for their result** (never in the background: headless `claude -p` sessions kill background agents).

The goal is the player's experience. Spend effort on what the player sees, hears and feels; keep process documents tiny. A game that beats a plain session has the same amount of content or more, looks intentional, feels responsive, has sound on every action, and is proven to work.

With `--auto`, or when no human can answer, never stop for approval: decide, note the decision in `docs/design.md` and continue. Without `--auto`, show the design one-pager and ask for a go-ahead before step 2.

## Working rhythm (this is what keeps cost down)
- One design doc (`docs/design.md`, ≤ 80 lines). No GDD, no ADRs, no per-feature specs, no playtest reports unless asked.
- Write the related files of a step together, then build once. The post-edit hook only blocks on errors in the file you edited; errors in files you have not written yet are reported without blocking.
- Do not re-read files you just wrote, and do not explore the project after you know it. Read engine docs only when unsure of an API.
- `gft-run` headless for logic (fast); `gft-run -S` contact sheets at the end of each milestone and after every visual change, and look at them with Read.
- Keep a task list with one item per step below.

## 0. Setup
- If `.godot-forge/config.env` or the `GodotForgeBridge` autoload is missing, run `gft-init`.
- Load the skills `godot-csharp`, `godot-scenes`, `godot-patterns`, `godot-verify`, `quality-bar` and `art-direction` now. Load the others when you reach their step: `game-feel`, `godot-ui`, `qol-ux`, `godot-audio`, `godot-testing`, `level-design`, `godot-2d-art` / `godot-3d-art`, `godot-shaders-vfx`, `narrative`.

## 1. Design one-pager → `docs/design.md`
Use [templates/design.md](templates/design.md). In it:
- **Every explicit requirement in the brief becomes a done criterion.** Nothing gets dropped silently.
- **Content is sized for the target play time, with variety.** For about 10 minutes that means 3–4 enemy or obstacle types plus a twist or a boss, 6–10 upgrades or unlocks, and something new every 1–2 minutes. If the brief says "surprise me", add 2–4 delighters, small details that make players smile.
- **Art direction has numbers:** a palette of 5–7 hex colors, a shape language, the camera framing (how much of the screen height the player covers), the lighting mood and the UI style. See `art-direction`.
- **Plan milestones M1–M4 as below.** Done criteria: at most 12, each one checkable.

## 2. M1 — playable core (about the first quarter of the effort)
Player, core verb, one enemy or obstacle, win and lose, camera and HUD numbers, in the real scene structure. Shapes can be gray-box, but scale and camera framing must already be final.
- Architecture: one `.tscn` per entity with its script. Procedural meshes or `_Draw` inside an entity's script are fine; building the whole game from one script is not. Group tuning into a few `[GlobalClass]` Resources (`PlayerTuning`, `EnemyDefs`, `WaveTable`…). Use an event-bus autoload for cross-system signals and plain C# classes for the rules you will test.
- Debug-only launch args, e.g. `--game-start=play`, `--game-wave=N`, `--game-god`, so screenshots and tests reach any moment. If the game pauses on focus loss, skip that when any `--gf-*` arg is present: automated windowed runs never have focus.
- Verify: `gft-build`, a headless `gft-run` with input that exercises the verb, then `gft-run -S 60 -f 360` and look at the sheet. Is the core verb readable and satisfying? Fix it now: everything else builds on it.

## 3. M2 — content and progression
Every enemy, level, upgrade and wave from the design, with an escalation curve, all data-driven. Load `godot-testing` and write 15–40 focused tests for the rules (damage, economy, waves, upgrades, save data). These tests are the safety net for the later passes; they are not ceremony.

## 4. M3 — shell and sound
Main menu, HUD, pause, options persisted to disk, end screens with stats, full keyboard and gamepad focus navigation (`godot-ui`, `qol-ux`). Audio (`godot-audio`): buses, a sound on every player action and game event, music or ambience that loops, procedural if there are no assets.

## 5. M4 — art direction and feel (games are won here)
Load `art-direction` and `game-feel`. Then loop at least twice:
1. Shoot sheets of the menu, early game, a busy moment and the end screen (`gft-run -S`, using the debug args to reach each moment).
2. Critique them against the `art-direction` checklist and `quality-bar`, and write down 5–10 concrete issues: "player is 3% of screen height", "ground is one flat color", "hit has no flash", etc.
3. Fix them, shoot again and compare.
Then apply the feel list: hitstop, shake, squash, flashes, particles, easing and audio pitch variance, tuned through Resources.

## 6. Fresh eyes → `playtest-critic` (foreground)
Pass it the brief, the `docs/design.md` path, how to launch every moment (scenes, debug args, controls) and the autoplay command. It plays, looks and returns ranked issues. Fix every P0 and P1 you can. If the fixes were large, run it once more. P2 items: fix the cheap ones and list the rest in the summary; do not loop on taste.

## 7. Prove it
- **Autoplay bot**: a debug-only bot (for example `--game-autoplay`) that plays the real game to the win screen, plus an idle run that reaches the lose state. Run both headless; they must exit with the expected result and no errors.
- `gft-check`; `gft-build` with 0 warnings; `gft-test` all passing; `gft-run` of the main scene for 600 frames with no errors or warnings; a final contact sheet.
- Go through each done criterion with its evidence (command → result).

## 8. Review → `godot-reviewer` (foreground, once)
Review the whole project. Fix the BLOCKING items, then re-run the step 7 checks.

## 9. Close
`README.md`: how to run, controls, what is in the game, an architecture map, how to verify (commands), known limits. Update the status in `docs/design.md`. Then give the user a short summary: what was built, the evidence, and what needs a human (feel, difficulty, real gamepad). Never commit unless the user asks.

If a gft tool, hook or skill instruction was wrong, missing or cost you a detour, append one line per problem to `.godot-forge/friction.log` (`date | tool or skill | what happened | workaround`) and mention it in the summary: it is how the plugin gets fixed.
