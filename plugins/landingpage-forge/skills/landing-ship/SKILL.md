---
name: landing-ship
description: Production quality for animated landing pages — loading strategy and performance budgets, accessibility of motion, responsive and touch behavior, no-JS and reduced-motion versions, SEO and social metadata, and the final checklist. Use it before calling a page done, when lpf-audit reports errors, or when a page is slow, janky, broken on mobile or inaccessible.
---

# Ship an animated page

## Load in this order
1. HTML with all the content, critical CSS, the display font. The headline is real text and paints without waiting for JavaScript.
2. Motion code (GSAP, Lenis): about 50-60 KB compressed. Fine at load.
3. WebGL and heavy media: `import()` after the first paint or near the viewport, over a CSS background that already looks right. Fade the canvas in; never swap abruptly.

Budgets (compressed): JS at load under 150 KB, 350 KB at most; first viewport under 1 MB; whole page under 3 MB. Targets in the field: LCP under 2.5 s, INP under 200 ms, CLS under 0.1. No preloader unless the experience cannot start without the asset; then make it part of the concept and keep it under 2 s.

## Frame budget
- Animate `transform`, `opacity`, and `clip-path` or `mask` on limited areas. Blur, `backdrop-filter`, large blend modes and SVG filters repaint: keep them small or static.
- `will-change` only on what is moving now. One canvas per page if possible, and never more than two live at once.
- Long pages: `content-visibility: auto` changes heights and breaks ScrollTrigger positions. Do not use it above or inside triggered sections.

## Motion people can live with
- `prefers-reduced-motion`: no pinning, parallax, autoplay, or smooth scroll. Short fades, static compositions of each scene, and the WebGL scene as one well-chosen frame. It is a designed version, not a broken one.
- Anything that moves by itself for more than 5 seconds needs a visible pause control (WCAG 2.2.2), including marquees and looping video. No flashes above three per second. No sound without a click.
- Split text keeps its accessible name (SplitText sets `aria-label` by default). Decorative canvas and SVG: `aria-hidden="true"`. If a scene explains something, say it in text too.
- Everything works by keyboard: visible focus, order that matches the page, focus never trapped in or lost behind a pinned scene. In a horizontal scene, focusing an off-screen link must scroll to it: test with Tab.

## Mobile
- Design at 390 px, check 320 px. Use `svh` for full-height scenes. Respect `env(safe-area-inset-*)` with `viewport-fit=cover`.
- Hover effects under `@media (hover: hover)`; give touch its own response. Targets 44 px (24 px is the legal floor).
- Shorter pins, fewer particles, lower pixel ratio. Native scroll feels best on touch: leave Lenis `syncTouch` off.
- Do not hijack scroll direction or speed. Horizontal scenes on mobile become swipeable rows (`overflow-x: auto` with snap).

## Head and links
Title, description, canonical, `site` set in `astro.config.mjs`, absolute `og:image` at 1200x630, favicon, `lang`. One `h1`, headings in order. JSON-LD only for facts that are on the page. A 404 page (`src/pages/404.astro`) in the same world. Every link and form goes somewhere real or is listed for the user.

## Final list
- [ ] `lpf-check`, `lpf-build`, `lpf-audit` clean; each remaining warning explained
- [ ] Scroll fast to the end and back; reload in the middle; resize across 800 px; switch tabs
- [ ] Sheets seen: desktop, mobile, reduced, no-JS, 844x390
- [ ] Tab through the whole page
- [ ] No illustrative content left unlisted
