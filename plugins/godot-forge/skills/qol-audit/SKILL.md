---
name: qol-audit
description: Read-only quality-of-life audit of the game (settings, input remapping, pause, saving, accessibility, menus and navigation) that produces a prioritized report. Use it when the user asks what is missing for comfort/accessibility, or before a release or demo. Do NOT use it to implement fixes (use feature for those) or for game-feel issues (use polish).
argument-hint: "[area]"
---

# QoL audit

Area: $ARGUMENTS (empty = whole game)

Reply to the user in the user's language; write code, comments and repo docs in English unless the project's CLAUDE.md says otherwise.

You are the **orchestrator**. This workflow is **read-only** for game code and scenes: nobody edits them. Only the report (and, if the user accepts, the backlog) is written.

## 1. Behavior audit → `qol-designer`
Audit with the `qol-ux` checklist: code, `project.godot` (input map, window/stretch settings), settings persistence, pause, saving, accessibility options, onboarding. Use `gft-run` with screenshots to see menus (`-s -e 30`, input sequences through `ui_*` actions). Returns: findings table.

## 2. Screens audit → `ui-designer`
Review screens and navigation: keyboard/gamepad focus paths (run `gft-run` with `ui_down`/`ui_accept` sequences and screenshots), readability, scaling at other resolutions, HUD clutter. Returns: findings table.

## 3. Report
Merge both into `docs/audits/qol-YYYY-MM-DD.md`:
```
# QoL audit — YYYY-MM-DD (<area>)
| # | Issue | Impact (high/med/low) | Effort (S/M/L) | Owner agent | Fix |
|---|---|---|---|---|---|
```
Sort by impact, then effort. Add evidence (screenshot/report paths) under the table.

## 4. Close
Summarize the top 5 items and **offer** to add them to `docs/backlog.md`. Do not implement anything; suggest `/godot-forge:feature <item>` for the chosen ones.
