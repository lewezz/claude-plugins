---
name: playtest
description: Automated playtest of a scene or the whole game — a fresh-eyes critic plays it with simulated input, shoots screenshot sheets, checks logs and returns issues ranked by player impact, recorded in a playtest note. Use it when the user asks to playtest, smoke-test, review or "try" a level or the game. Do NOT use it to verify one specific criterion (run gft-run directly) or to fix bugs (use bug).
argument-hint: "[res://scene.tscn] [what to test]"
---

# Automated playtest

Goal: $ARGUMENTS

Reply to the user in the user's language; write code, comments and repo docs in English unless the project's CLAUDE.md says otherwise.

1. Find how to reach what is being tested: the scene (argument or main scene), the input actions (`[input]` in `project.godot`), the debug launch args and the autoplay bot (README or `docs/design.md`).
2. Run the `playtest-critic` agent **in the foreground** with the goal, the brief or design path, and those launch details.
3. Write `docs/playtests/<date>-<scope>.md` with the critic's scores, ranked issues (with screenshot paths) and the commands used.
4. Summarize the top 5 issues in a few lines and offer to fix them (`/godot-forge:polish` for feel or looks, `/godot-forge:bug` for broken behavior, `/godot-forge:feature` for missing content).
