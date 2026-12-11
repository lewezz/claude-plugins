# NNN — <Feature title>

Status: draft | ready | in progress | done · Priority: P0/P1/P2 · Pillar: <from the GDD>

## Story
The player can <...> in order to <...>.

## Behavior
Rules, as a list. Include edge cases (in the air? on death? while paused?).

## Specialists
Agents this feature needs beyond the core team (delete what does not apply):
`gamefeel-expert` (feel) · `qol-designer` (comfort/options) · `ui-designer` (screens) · `narrative-designer` (text/dialogue) · `2d-artist` / `3d-artist` (art) · `audio-designer` (sound) · `level-designer` (levels) · `technical-artist` (shaders/VFX) · `release-engineer` (builds)

## Technical design (filled by the architect if needed)
- New/affected scenes: `res://...`
- Scripts/classes:
- Signals:
- Input actions:
- Data resources: `data/....tres` (fields and starting values below)
- Collision layers:

## Tunable data (starting values)
| Resource.Field | Value | Notes |
|---|---|---|

## Acceptance criteria
Automatable (each with how it is verified: unit test / scene test / gft-run):
- [ ] AC1 — <observable condition> · verify: `gft-run res://... -i "..." -w "..."` → <expected>
- [ ] AC2 —
Human validation:
- [ ] [human] <feel / aesthetics>

## Open questions
-

## Log
- YYYY-MM-DD: created
