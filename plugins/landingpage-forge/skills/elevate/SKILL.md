---
name: elevate
description: Take an existing landing page and make it spectacular — diagnose why it feels flat or generic with screenshots and filmstrips, pick one bold move that fits the brand, rebuild motion around it and prove it stays fast and accessible. Use it when the user says a page looks generic, boring, "AI-made" or static, wants more animation or a crazier hero, or asks to redo one section. Do NOT use it to create a page from nothing (use landing) or for a small copy or style fix (do it directly).
argument-hint: "[section or goal] [--auto]"
---

# Elevate workflow

Goal: $ARGUMENTS

Reply to the user in the user's language. You do the work yourself; `landing-critic` is only for fresh eyes, in the foreground.

1. **Baseline.** `lpf-init .` if `.landingpage-forge/` is missing. `lpf-build`, then `lpf-shot`, `lpf-shot --mobile`, a `--film` strip of the load, and `lpf-audit`. Look at every sheet. Keep them for comparison (`--name before-...`).
2. **Diagnose.** Load `wow-bar` and `concept`. Score the page and name the three things that make it forgettable. Often it is the concept, type or composition, not a lack of animation: say so if that is the case.
3. **Scope.** Unless the user asked for a redesign, the brand, copy, claims, links and form behavior stay. If only one section was named, touch only that one.
4. **Propose** one bold move plus 2-4 supporting changes, each tied to a diagnosis, with cost and risk. Wait for the go-ahead unless `--auto`.
5. **Build.** Load `motion`, and `webgl` or `visual-assets` as needed. Remove the old generic effects before adding new ones: adding on top makes noise.
6. **Prove.** Same shots as the baseline, compared side by side; `lpf-check`; `lpf-audit` no worse than before in any line. Then `landing-critic` once, with both sets of sheets. Fix P0 and P1.
7. **Close.** What changed and why, before and after sheets, audit numbers, and anything left. Never commit unless the user asks.
