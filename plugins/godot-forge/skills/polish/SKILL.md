---
name: polish
description: Feel and looks polish pass on a mechanic, scene or the whole game — measure and screenshot the baseline, apply prioritized game-feel and art-direction improvements with tunables, re-measure, then a playtest critique and review. Use it when the user says something feels stiff, floaty, unresponsive, looks flat or "needs juice". Do NOT use it for new mechanics (use feature) or broken behavior (use bug).
argument-hint: "<mechanic, scene or 'game'> [focus] [--auto]"
---

# Polish workflow

Target: $ARGUMENTS

Reply to the user in the user's language; write code, comments and repo docs in English unless the project's CLAUDE.md says otherwise.

You do the work yourself; load `game-feel`, `art-direction`, `quality-bar` and `godot-verify` (plus `godot-audio` / `godot-shaders-vfx` when needed). Subagents run in the foreground only. If `.godot-forge/config.env` is missing, run `gft-init`. Keep a task list.

1. **Baseline**: a headless `gft-run` with input that exercises the target and `--watch` on the relevant properties (frames from input to motion, apex height and time, stop distance, camera offset), plus `gft-run -S` sheets of the target. Write down the numbers and what looks or feels weak (use the `art-direction` checklist).
2. **Plan** at most 10 improvements, highest player impact first. For each: the problem it fixes, the change, and its tunables (in a `.tres`). Cover feel (responsiveness, hitstop, shake, squash, easing), feedback (flash, particles, sound with pitch variance) and looks (contrast, framing, layers, light, motion). Without `--auto`, show the plan and ask which items to apply.
3. **Implement** the approved items. Every effect can be tuned and turned off.
4. **Re-measure** with the same commands. Build a before/after table, compare the sheets side by side, and iterate on anything that did not improve.
5. **Fresh eyes**: run `playtest-critic` (foreground) on the target; fix P0 and P1 issues. Then `gft-test` and `gft-run` on the affected scenes to catch regressions.
6. **Review**: run `godot-reviewer` once on the diff and fix BLOCKING items.
7. **Close**: changes, before/after numbers, where each tunable lives, and a short human feel-test checklist. Never commit unless the user asks.
