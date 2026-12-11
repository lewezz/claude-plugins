---
name: bug
description: Reproduce, fix and lock in with a test a bug in a Godot C# game. Use it when the user reports broken behavior (crash, wrong movement, missing node, error in the log). Do NOT use it for build errors right after your own edit (fix those directly) or for feature requests (use feature).
argument-hint: "<bug description>"
---

# Fix a bug

Bug: $ARGUMENTS

Reply to the user in the user's language; write code, comments and repo docs in English unless the project's CLAUDE.md says otherwise.

1. **Reproduce** (`godot-qa`): find the involved code and reproduce with `gft-run` (input + watch) or a failing test. If it does not reproduce, ask the user for exact steps/scene and stop.
2. **Red test**: leave a test (or a documented `gft-run` command if there is no test framework) that shows the failure.
3. **Fix** (`gameplay-dev`): root cause, not symptom. Explain the cause in one sentence.
4. **Green**: the step-2 test/command passes; `gft-check`, `gft-build`, `gft-test` clean.
5. **Review** (`godot-reviewer`) if the change touches more than one file or something shared.
6. Record in `docs/backlog.md` (type `bug`, status `done`) and summarize: cause, fix, how it was verified. Never commit unless the user asks.
