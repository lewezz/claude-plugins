---
name: feature
description: Full agent-team workflow to add a feature to a Godot C# game — spec, technical design, specialists, implementation, QA and review. Use it when the user asks for a new mechanic, system, enemy, screen or other multi-file feature. Do NOT use it to tweak a value, rename something or make a one-line change: do those directly.
argument-hint: "<feature description> [--auto]"
---

# Feature workflow

Request: $ARGUMENTS

Reply to the user in the user's language; write code, comments and repo docs in English unless the project's CLAUDE.md says otherwise.

You are the **orchestrator**. Do not implement yourself: delegate to this plugin's subagents and coordinate. Keep the user informed with a task list (one per phase).

With `--auto`, do not stop for approval after the spec (do stop for blocking questions). Otherwise stop after step 1.

## 0. Context
- If `.godot-forge/config.env` does not exist, tell the user to run `/godot-forge:init` first and stop.
- Read `docs/backlog.md` and check whether the feature already exists there or has a spec.

## 1. Spec → `game-designer`
Ask it to create or update `docs/specs/NNN-<slug>.md` from the template, linked in the backlog, including the **Specialists** field. Returns: path, 5-line summary, open questions.
- Blocking questions: ask the user and stop.
- Without `--auto`: show the summary and acceptance criteria and ask for approval.

## 2. Technical design → `godot-architect` (only if needed)
Needed if the feature creates a new system, touches more than 2 scenes, adds autoloads, changes saved data or the spec lacks the technical section. The architect fills "Technical design" and, if the decision matters beyond this feature, writes an ADR. Skip for small changes.

## 3. Specialists (only those the spec lists or clearly needs)
Run them after the architect and before or alongside implementation, passing the spec path:
| Need | Agent |
|---|---|
| Feel: responsiveness, camera, juice | `gamefeel-expert` |
| Comfort, options, accessibility | `qol-designer` |
| Screens, HUD, menus, navigation | `ui-designer` |
| Text, dialogue, quests | `narrative-designer` |
| 2D / 3D art integration | `2d-artist` / `3d-artist` |
| Sound | `audio-designer` |
| Level layout | `level-designer` |
| Shaders, VFX | `technical-artist` |
| Builds, export, CI | `release-engineer` |
Engine systems they need (e.g. a dialogue runner) go to `gameplay-dev` per the spec.

## 4. Implementation → `gameplay-dev`
Pass the spec path and specialist outputs. It must finish with clean `gft-check`, `gft-build` and `gft-run` and return: changed files, how it verified, doubts.

## 5. QA → `godot-qa`
Pass the spec path and the changed files. It writes/runs tests and verifies each acceptance criterion with evidence (`gft-run` report, screenshots, test output).
- If a criterion fails: back to step 4 (or the responsible specialist) with the literal QA report. **Max 3 rounds**; then stop and explain the blocker to the user.

## 6. Review → `godot-reviewer`
Reviews the diff (`git diff` if git; else the listed files). `BLOCKING` findings go back to step 4 (then QA again); `SUGGESTION`s are listed to the user.

## 7. Close
- Mark the spec and backlog line `done` (or `verifying` if `[human]` criteria remain).
- Summarize in a few lines: what was done, evidence (a command the user can run, e.g. `gft-run -s res://...`), `[human]` criteria to test by playing, pending suggestions.
- Never commit unless the user asks; suggest the message.
