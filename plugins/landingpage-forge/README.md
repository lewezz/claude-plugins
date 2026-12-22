# landingpage-forge

Claude Code plugin for landing pages people remember: a real concept, choreographed motion, WebGL when it earns its place, and proof that the result works on phones, with reduced motion and without JavaScript.

## Install

```
/plugin marketplace add lewezz/claude-plugins
/plugin install landingpage-forge@forge-plugins
```
Needs Node 22+ and Google Chrome (or Edge, or `npx playwright-core install chromium`).

## Use

```
/landingpage-forge:landing A landing for <product>, for <audience>; the visitor should <action>
/landingpage-forge:elevate the hero looks generic
```
Add `--auto` to skip the approval stop after the concept. Both also start from a plain request.

`landing` goes: concept and copy → static page → signature moment → choreography → screenshot loops → ship checks → fresh-eyes critic → code review.

## What is inside

| | |
|---|---|
| Workflows | `landing`, `elevate` |
| Skills | `wow-bar`, `concept`, `landing-copy`, `motion`, `webgl`, `visual-assets`, `landing-verify`, `landing-ship` |
| Agents | `landing-critic` (creative director and first-time visitor), `landing-reviewer` (code). Read-only |
| Starter | Astro, GSAP, Lenis, Three.js: `src/lib/motion.ts`, `src/lib/gl-stage.ts` |

## Tools

| Tool | Does |
|---|---|
| `lpf-init [dir]` | New folder: copies and installs the starter. Existing project: only enables the plugin |
| `lpf-check [files]` | Static lint: leftover markers, hidden content, missing alt, reduced motion, clichés |
| `lpf-build` | Production build with condensed errors |
| `lpf-shot` | Contact sheet down the scroll; `--film MS` for a motion strip; `--mobile`, `--reduced`, `--nojs`, `--do "hover:.buy"` |
| `lpf-audit` | Console errors, text that never appears, overflow, accessibility, CLS, weight, scroll fps |

`lpf-shot` and `lpf-audit` serve `dist/` themselves; use `--url` for a dev server or a live site. On first use they install `playwright-core` and `axe-core` in `~/.cache/landingpage-forge` (change it with `LPF_TOOLS`). `LPF_BROWSER` sets the browser executable. Output goes to `.landingpage-forge/out/`.

The hooks do nothing in projects without a `.landingpage-forge/` folder.

Credits: [NOTICE.md](NOTICE.md).
