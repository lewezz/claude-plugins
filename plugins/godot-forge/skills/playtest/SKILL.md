---
name: playtest
description: Automated playtest of a scene or the whole game — runs with simulated input, takes screenshots, analyzes log and report, and records observations. Use it when the user asks to playtest, smoke-test or "try" a level or the game. Do NOT use it to verify one specific acceptance criterion (run gft-run directly) or to fix bugs (use bug).
argument-hint: "[res://scene.tscn] [what to test]"
---

# Automated playtest

Goal: $ARGUMENTS

Reply to the user in the user's language; write code, comments and repo docs in English unless the project's CLAUDE.md says otherwise.

Delegate to `godot-qa` with these instructions (or do it yourself if trivial):

1. Determine the scene (argument, or the main scene in `project.godot`) and the available input actions (`[input]` in `project.godot`).
2. With a concrete goal, design 1-3 input sequences that exercise it. Otherwise a smoke tour: idle 60 frames, move in every direction, main action, combinations.
3. Run `gft-run <scene> -s -e 60 -f <frames> -i "<sequence>" -w "<relevant properties>"` for each sequence.
4. Look at the screenshots with Read and read `report.json` and the log problems. Look for: errors/exceptions, nodes falling out of the world, absurd velocities, empty or overflowing UI, invisible elements, growing orphan nodes.
5. Write `docs/playtests/<date>-<scene>.md`: commands used, observations with evidence (screenshot/report path), bugs found with repro steps, and feel items a human should validate.
6. Offer to add the bugs to the backlog (or add them if the user asked) and summarize in 5 lines.
