---
name: polish
description: Game-feel polish pass on a mechanic or scene — measure the baseline, propose prioritized feel improvements with tunables, implement, re-measure, then QA and review. Use it when the user says a mechanic feels stiff, floaty, unresponsive or "needs juice". Do NOT use it for new mechanics (use feature) or broken behavior (use bug).
argument-hint: "<mechanic or scene> [focus] [--auto]"
---

# Polish workflow

Target: $ARGUMENTS

Reply to the user in the user's language; write code, comments and repo docs in English unless the project's CLAUDE.md says otherwise.

You are the **orchestrator**: delegate, do not implement. Keep a task list (one per step). If `.godot-forge/config.env` does not exist, tell the user to run `/godot-forge:init` and stop.

## 1. Baseline → `gamefeel-expert`
Measure the current state: `gft-run` with an input sequence that exercises the mechanic, `--watch` on the relevant properties (position, velocity, camera offset, state) and screenshots (`-s -e N`). Returns: commands used, measured numbers (e.g. frames from input to motion, jump apex height and time, stop distance), observations.

## 2. Proposal → `gamefeel-expert`
A prioritized list (max ~8) of feel improvements. For each: what, why (which problem in the baseline), tunables with starting values in a `.tres`, effort, and whether it needs sound (`audio-designer`) or VFX/shaders (`technical-artist`).
- Without `--auto`: show the list and ask which items to apply. Stop until the user answers.

## 3. Implement
- `gamefeel-expert` implements the approved items (all tunables in `.tres`).
- In parallel, if approved items need them: `audio-designer` (feedback sounds) and `technical-artist` (flashes, particles, screen effects). Pass them the item list and the event/signal names.

## 4. Re-measure → `gamefeel-expert`
Same commands as the baseline. Returns a before/after table per metric, with screenshot paths.

## 5. Regression → `godot-qa`
Run existing tests and the mechanic's acceptance criteria; verify nothing else broke (`gft-test`, `gft-run` on affected scenes). Failures go back to step 3 (max 3 rounds).

## 6. Review → `godot-reviewer`
Review the diff. `BLOCKING` back to step 3.

## 7. Close
Summarize: changes, before/after numbers, where each tunable lives, and a **human feel-test checklist** (what to play and what to notice, e.g. "jump 10 times in a row next to a wall: no missed inputs"). Never commit unless the user asks.
