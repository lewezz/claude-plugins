---
name: game-design
description: Game design documentation for agent work — living GDD, feature specs with checkable acceptance criteria, backlog and playtest notes. Use it when defining or changing mechanics, writing a spec, prioritizing the backlog or turning a vague idea into implementable work.
---

# Agent-oriented game design

Documents live in the project's `docs/` (created by `gft-init`):

| File | Purpose |
|---|---|
| `docs/gdd.md` | Vision, pillars, core loop, mechanics, controls, aesthetics. Short and alive. Template: [templates/gdd.md](templates/gdd.md) |
| `docs/backlog.md` | Prioritized features/bugs with status. Template: [templates/backlog.md](templates/backlog.md) |
| `docs/specs/NNN-name.md` | One spec per feature. Template: [templates/feature-spec.md](templates/feature-spec.md) |
| `docs/playtests/YYYY-MM-DD.md` | Playtest observations (automated or human) |
| `docs/audits/qol-YYYY-MM-DD.md` | QoL audits (`qol-audit` workflow) |

## Rules
1. **Read the GDD before proposing anything.** If the request contradicts the pillars, say so and ask.
2. **Machine-checkable acceptance criteria.** Bad: "the jump feels good". Good: "Holding `jump` 1 frame from the ground lifts the player 48–64 px; holding it 15 frames, 96–128 px". Mark subjective items (game feel) `[human]` for the user to validate and give tunable starting values in a `.tres`.
3. **Concrete names**: input actions, node names, signals, data resources and affected scenes. Implementation and QA agents use them literally.
4. **Balance numbers in Resources**, never in code text. The spec gives starting values.
5. **Small scope**: if a spec has more than ~5 criteria or touches more than ~3 systems, split it.
6. Keep the backlog: add the line when creating a spec; mark it done with the date when closing.
7. Record only decisions already made in the GDD; doubts go to the spec's "Open questions".
8. **Specialists**: list in the spec the specialist agents the feature needs (feel, QoL, UI, narrative, art, audio, level, VFX, release) so the orchestrator involves them.

## Turning an idea into a spec
1. Rephrase the idea as one "the player can..." sentence.
2. Identify which GDD pillar it serves.
3. Define behavior as rules + edge cases.
4. Write acceptance criteria (automatable first).
5. List tunable data with starting values.
6. List the specialists needed.
7. List open questions: if one blocks, ask the user before implementation.
