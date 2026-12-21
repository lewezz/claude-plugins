---
name: qol-audit
description: Read-only quality-of-life audit of the game (settings, input remapping, pause, saving, accessibility, menus and navigation) that produces a prioritized report. Use it when the user asks what is missing for comfort/accessibility, or before a release or demo. Do NOT use it to implement fixes (use feature for those) or for game-feel issues (use polish).
argument-hint: "[area]"
---

# QoL audit

Area: $ARGUMENTS (empty = whole game)

Reply to the user in the user's language; write code, comments and repo docs in English unless the project's CLAUDE.md says otherwise.

This workflow is **read-only** for game code and scenes; only the report (and, if the user accepts, the backlog) is written. Load `qol-ux`, `godot-ui` and `godot-verify`.

1. **Behavior**: audit with the `qol-ux` checklist — code, `project.godot` (input map, window and stretch settings), settings persistence, pause, saving, accessibility options, onboarding.
2. **Screens**: walk menus with `gft-run -S 30` and `ui_down`/`ui_accept`/`ui_cancel` input sequences; check focus paths, readability, scaling at another resolution (`--res`), HUD clutter. Look at every sheet with Read.
3. **Report** → `docs/audits/qol-YYYY-MM-DD.md`:
```
# QoL audit — YYYY-MM-DD (<area>)
| # | Issue | Impact (high/med/low) | Effort (S/M/L) | Fix |
|---|---|---|---|---|
```
Sort by impact, then effort; add the evidence (sheet and report paths) under the table.
4. **Close**: summarize the top 5 and offer to add them to `docs/backlog.md`. Implement nothing; suggest `/godot-forge:feature <item>`.
