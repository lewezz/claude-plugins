---
name: feature
description: Add a feature to a Godot C# game end to end — short plan, implementation by you with the right knowledge skills, verification with gft tools and screenshots, a playtest critique for player-facing work and one code review. Use it when the user asks for a new mechanic, system, enemy, screen or other multi-file feature. Do NOT use it to tweak a value or make a one-line change (do those directly); for a whole new game it hands over to the game workflow.
argument-hint: "<feature description> [--auto]"
---

# Feature workflow

Request: $ARGUMENTS

Reply to the user in the user's language; write code, comments and repo docs in English unless the project's CLAUDE.md says otherwise.

## 0. Route
- If the request describes a whole game or vertical slice, or the project has no gameplay yet (no scenes beyond boilerplate), **invoke the `godot-forge:game` skill with the same request (keep `--auto`) and follow it instead of this workflow.**
- If `.godot-forge/config.env` or the `GodotForgeBridge` autoload is missing, run `gft-init`.

**You implement the feature yourself**: one author with full context is faster and more coherent than a relay of agents. Subagents are only for fresh eyes (`playtest-critic`, `godot-reviewer`). Run them in the foreground and wait for the result; headless sessions kill background agents. With `--auto`, or when no human can answer, do not stop for approval: decide, note the decision and continue.

## 1. Context and plan
- Read `CLAUDE.md`, `docs/design.md` (if present) and the code the feature touches. Do not explore beyond that.
- Write the done criteria (checkable, with how you will verify each). If the feature touches more than 3 systems, save them as `docs/specs/NNN-<slug>.md` (≤ 30 lines, template in the `game-design` skill); otherwise keep them in your task list. Without `--auto`, show the plan and ask before implementing.

## 2. Implement, loading the knowledge you need
| The feature involves | Load |
|---|---|
| Any C# or scenes | `godot-csharp`, `godot-scenes`, `godot-patterns` |
| Movement, combat, camera, juice | `game-feel` |
| HUD, menus, focus navigation | `godot-ui`, `qol-ux` |
| Visuals, placeholder art, mood | `art-direction`, `godot-2d-art` / `godot-3d-art`, `godot-shaders-vfx` |
| Sound and music | `godot-audio` |
| Levels, encounters | `level-design` |
| Text, dialogue, quests | `narrative` |
| Performance-sensitive work | `godot-performance` |
| Export, CI | `godot-export` |
Write the related files of a step together, then build once. Tuning goes into Resources; rules go into plain C# classes you can test; each entity gets its own scene.

## 3. Verify (`godot-verify`)
- `gft-build`, then a headless `gft-run` with simulated input for each behavior criterion. Write tests for new rules (`godot-testing`) and run `gft-test`.
- For anything visible: `gft-run -S ...` sheets, read with Read, checked against the `art-direction` checklist and `quality-bar`. Fix the problems and shoot again.

## 4. Fresh eyes (player-facing features of notable size)
Run `playtest-critic` (foreground) with the request, the criteria and how to reach the feature (scene, debug args, input). Fix P0 and P1 issues.

## 5. Review
Run `godot-reviewer` once (foreground) on the diff. Fix BLOCKING items, then re-run `gft-build`, `gft-test` and the key `gft-run`.

## 6. Close
Mark the spec or backlog line `done` (or `verifying` if a human must still judge feel). Summarize: what was done, the evidence (commands the user can run), what to test by playing, and pending suggestions. Never commit unless the user asks; suggest a message. If a gft tool, hook or skill instruction was wrong, missing or cost you a detour, append one line to `.godot-forge/friction.log` (`date | tool or skill | what happened | workaround`) and mention it.
