---
name: bug
description: Reproduce, fix and lock in with a test a bug in a Godot C# game. Use it when the user reports broken behavior (crash, wrong movement, missing node, error in the log). Do NOT use it for build errors right after your own edit (fix those directly) or for feature requests (use feature).
argument-hint: "<bug description>"
---

# Fix a bug

Bug: $ARGUMENTS

Reply to the user in the user's language; write code, comments and repo docs in English unless the project's CLAUDE.md says otherwise.

You do this yourself (load `godot-csharp`, `godot-verify`, `godot-testing`).

1. **Reproduce**: find the code involved and reproduce the bug with `gft-run` (input + `--watch`, or `-S` for visual bugs) or a failing test. If it does not reproduce, ask the user for exact steps and the scene, and stop.
2. **Red test**: leave a test (or, without a test framework, a documented `gft-run` command) that shows the failure.
3. **Fix the root cause**, not the symptom, and explain the cause in one sentence. Check for the same mistake elsewhere (`Grep`).
4. **Green**: the red test passes; `gft-check`, `gft-build` and `gft-test` are clean.
5. **Review**: if the change touches more than one file or something shared, run `godot-reviewer` once in the foreground.
6. **Close**: record it in `docs/backlog.md` if the project has one (type `bug`, status `done`) and summarize the cause, the fix and how it was verified. Never commit unless the user asks.
