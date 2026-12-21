---
name: game-design
description: Lightweight game design for agent work — the one-page design doc, sizing content for play time, checkable done criteria, short feature specs and the backlog. Use it when defining or changing mechanics, turning a vague idea into implementable work, sizing scope, or tuning balance.
---

# Lightweight game design

Design documents exist to make decisions, not to be read. Keep them short; the game is the deliverable.

| File | Purpose |
|---|---|
| `docs/design.md` | One page: pitch, pillars, loop, content, art direction, feel, audio, milestones, done criteria, decisions. Template: `skills/game/templates/design.md` (in this plugin) |
| `docs/specs/NNN-name.md` | Only for features touching >3 systems: ≤ 30 lines. Template: [templates/feature-spec.md](templates/feature-spec.md) |
| `docs/backlog.md` | Optional prioritized list. Template: [templates/backlog.md](templates/backlog.md) |
| `docs/playtests/`, `docs/audits/` | Notes from the `playtest` and `qol-audit` workflows |

## Rules
1. **Read `docs/design.md` before proposing anything.** If a request contradicts the pillars, say so.
2. **Brief → criteria, nothing dropped.** Every explicit requirement of the user becomes a done criterion. Vague briefs get decisions written in "Decisions", not questions, when no human can answer.
3. **Checkable criteria.** Bad: "the jump feels good". Good: "holding jump 1 frame lifts the player 48–64 px; 15 frames, 96–128 px · verify: gft-run -i ... -w Player:position". Subjective items are `[human]`, with tunable starting values.
4. **Size content to play time, variety over count.** Rough guide for a 10-minute game: 3–4 enemy/obstacle types plus a twist or boss, 6–10 upgrades or unlocks, a new element every 1–2 minutes, a climax, win and lose endings. "Small but finished" means fewer systems done completely, not fewer kinds of content.
5. **Delight on purpose.** When the brief invites it ("surprise me"), add 2–4 small surprises: a reactive detail, a secret, a satisfying combo, a dramatic finale.
6. **Balance in Resources** (`.tres`), grouped (one `WaveTable`, one `PlayerTuning`); give starting values and tune with bots and playtests.
7. **Concrete names** in specs: input actions, scenes, signals, resources.

## Idea → design
1. One sentence: "the player is … and does … to feel …".
2. Three pillars that settle trade-offs.
3. Core loop and verbs; controls for keyboard/mouse and gamepad.
4. Content list sized by rule 4; delighters by rule 5.
5. Art direction with numbers (`art-direction`), feel targets (`game-feel`), audio plan.
6. Milestones: M1 playable core → M2 content → M3 shell + audio → M4 art + feel.
7. Done criteria (≤ 12) with how each is verified.
