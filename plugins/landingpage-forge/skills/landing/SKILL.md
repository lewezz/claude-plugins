---
name: landing
description: Build a jaw-dropping, heavily animated landing page from a brief, end to end — a concept nobody else would have, real copy, static design first, signature moment, scroll choreography, WebGL when it earns it, then screenshot, filmstrip and audit loops with a fresh-eyes critic. Use it when the user asks for a landing page, launch page, product or portfolio one-pager, or a "crazy", "award-level" or "Awwwards" site. Do NOT use it to push an existing page further (use elevate) or for web apps, dashboards and docs.
argument-hint: "<brief> [--auto]"
---

# Landing workflow

Brief: $ARGUMENTS

Reply to the user in the user's language. Write the page's copy in the language of its audience, and code and comments in English unless the project's CLAUDE.md says otherwise.

**You design and build the page yourself.** Subagents are only for fresh eyes: `landing-critic` and `landing-reviewer`. Run them in the foreground and wait for the result.

The goal: a visitor stops, scrolls to the end, understands the offer, and shows it to someone. Spectacle that hides the offer fails; a clear page nobody remembers fails too.

With `--auto`, or when no human can answer, decide, note the decision in `docs/concept.md` and continue. Without it, stop once: after the concept (step 1).

## Rhythm
- One document, `docs/concept.md`, at most 80 lines. No other process files.
- Write a whole section (markup, style, motion) before looking at it. Then look with `lpf-shot` and fix what one look shows in one batch.
- Load each skill when you reach its step. Do not re-read files you just wrote.

## 0. Setup
- New folder: `lpf-init .` (Astro, GSAP, Lenis, Three.js). Existing project: `lpf-init .` only enables the tools; keep its stack and conventions.
- Load `concept`, `landing-copy`, `wow-bar` and `landing-verify`.
- If the brief does not say what is sold, to whom, or what the visitor should do, ask once (with `--auto`, assume and note it).

## 1. Concept → `docs/concept.md`
Use [templates/concept.md](templates/concept.md) and follow the `concept` skill: explore several worlds, discard the predictable ones, commit to one. Write the real copy with `landing-copy` before any layout. Present to the user: the idea in one sentence, the first viewport, the signature moment, the palette and typefaces, and the main risk. Offer one clearly different alternative. Wait for the go-ahead.

## 2. Static page (it must already be good without motion)
All sections with the final copy, type, color, layout and imagery (`visual-assets`), at 1440 and 390 px. Replace every placeholder token in `global.css`. Then `lpf-build`, `lpf-shot`, `lpf-shot --mobile`. If the still sheet looks like a template, go back to the concept: motion will not save it.

## 3. Signature moment
Build the one thing people will describe to others, at full ambition, before any other motion. Load `motion`, and `webgl` if it needs a shader or 3D. Check it as a filmstrip (`lpf-shot --film`), not as a single frame. Give this step the largest share of the effort.

## 4. Choreography
Intro, scroll scenes, transitions between sections, and responses to pointer and touch, following the motion score in the concept. Every section gets its own behavior or deliberate stillness; the same reveal repeated down the page is the failure to avoid. On mobile, design the motion again for touch instead of shrinking it.

## 5. Quality loops (at least two)
1. `lpf-build`, then in parallel `lpf-shot`, `lpf-shot --mobile`, and `--film` strips of the intro and the signature moment. Look at every sheet with Read.
2. Score against `wow-bar`; write down the 5-10 worst concrete problems.
3. Fix them and shoot again.

## 6. Ship checks
Load `landing-ship`. `lpf-check` and `lpf-audit` with 0 errors, and each warning fixed or explained. Look at `lpf-shot --reduced`: it must be a complete, good-looking page.

## 7. Fresh eyes → `landing-critic`, then `landing-reviewer`
Give the critic the brief, `docs/concept.md` and how to trigger each moment. Fix every P0 and P1; run it once more only if the fixes were large. Then run the reviewer once and fix the BLOCKING items. Re-run step 6.

## 8. Close
Short summary: the idea, how to run it, the evidence (audit result, sheets), what is illustrative and must be replaced with real material (images, quotes, figures, links, domain), and what only a human can judge (a real phone, the taste call). Never commit or deploy unless the user asks.

If a tool or skill instruction was wrong, missing or cost a detour, append one line to `.landingpage-forge/friction.log` (`date | tool or skill | what happened | workaround`) and mention it.
