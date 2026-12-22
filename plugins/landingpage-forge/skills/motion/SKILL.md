---
name: motion
description: Motion design and implementation for landing pages with GSAP (ScrollTrigger, SplitText), Lenis and native CSS — motion character, easing and timing, scroll choreography, pinned and horizontal scenes, text reveals, pointer responses, and the pitfalls that break them. Use it ALWAYS before writing or reviewing animation, scroll effects, parallax, page intros, hover effects or smooth scroll.
---

# Motion

Code for each pattern: [references/recipes.md](references/recipes.md). Read the recipe before writing a pattern from memory.

## Decide before coding
- **Character.** Two adjectives from the concept, turned into one easing family and one set of durations. Heavy and precise: `power4.inOut`, 0.9-1.4 s. Quick and dry: `expo.out`, 0.4-0.7 s. Soft and organic: `sine.inOut`, long overlaps. Mechanical: `steps()`. Elastic and bounce only if the material is elastic.
- **Verb.** Each scene moves the way the idea behaves (unfolds, develops, tunes in), not "appears".
- **Reach past opacity and y.** Masks and `clip-path`, scale from a meaningful origin, variable font axes, 3D rotation with `perspective`, SVG path drawing and morphing, color of the whole ground, blur in small areas, crops moving inside fixed frames.
- **Cause.** Scrubbed: the visitor holds the control (transformations, travel). Triggered: a short event that plays once (headlines, arrivals). Pointer: replies. Time: ambient, slow and pausable.

## Timing
- Intro: first content at once, headline readable under 1 s, all done under about 2 s. Scroll and links work during it.
- Overlap steps (`"<0.1"`, `"-=0.4"`) instead of queuing them. Total stagger under about 0.6 s.
- Exits at about 60% of the entrance time. Feedback under 200 ms.
- Scrub tweens use `ease: 'none'` for travel; shape them with timeline positions. `scrub: true` with Lenis (already smooth); a number adds lag on top.
- Leave a hold at the end of a pinned scene (an empty tween of 10-15%) so the result can be read.

## The starter's helper
`src/lib/motion.ts` registers plugins, waits for fonts, starts Lenis on GSAP's ticker, and rebuilds everything when the breakpoint or motion preference changes:
```ts
import { motion } from '../lib/motion';
motion(({ gsap, SplitText, desktop }) => { /* full motion */ }, ({ gsap }) => { /* reduced: short fades or nothing */ });
```
Call it once per page: a second call starts a second Lenis. Split long pages into functions per section, called in page order inside it. Elements animated by the intro get `data-intro` so they do not flash before it.
In React use `useGSAP()` from `@gsap/react` with a `scope`; in other frameworks, `gsap.context()` and revert on unmount.

## Native CSS first when it is enough
Hover, focus, accordions, simple reveals and progress bars: transitions, `@starting-style`, `animation-timeline: view()` inside `@supports` with a static fallback, View Transitions for state and page changes. Do not animate one property of an element from both CSS transitions and GSAP: they fight. GSAP for sequences, pins, split text and anything interruptible.

## Pitfalls (each one has broken real pages)
1. **Order.** Create ScrollTriggers top to bottom. Anything that changes heights must run before the triggers below it; if order is impossible, set `refreshPriority` (higher first on the page).
2. **Late height changes.** Images without dimensions, fonts and accordions move every trigger. Reserve the space, or call `ScrollTrigger.refresh()` after the change.
3. **Pin with `position: sticky`** in a tall section. ScrollTrigger's `pin` adds spacers, depends on creation order and can score as layout shift (measured: CLS 2.0 on a horizontal scene, against 0.1 allowed). Animate children, never the pinned element or the trigger's own position.
4. **Pin and `transform` ancestors.** A `transform`, `filter` or `perspective` on a parent breaks `position: fixed`, and `overflow: hidden` on a parent breaks `position: sticky` (use `overflow: clip`). A canvas or `position: fixed` layer above can also swallow clicks: `pointer-events: none`.
5. **`from()` twice** on one element or property, or `from()` during another tween, records a wrong end value. Use `fromTo()` or `set()` plus `to()`, and `immediateRender: false` on later scrubbed `from`s.
6. **ScrollTrigger belongs on the timeline**, or on a single tween, never on a tween inside a timeline.
7. **Functions for sizes** (`end: () => '+=' + width()`) with `invalidateOnRefresh: true`, or a resize breaks the scene.
8. **`containerAnimation`** needs `ease: 'none'` on the container tween; no pin or snap inside it.
9. **SplitText** after fonts load, with `autoSplit: true` and the animation returned from `onSplit`. Set the start state with `gsap.set` and animate with `to()`: a staggered `from()` there shows the waiting lines for an instant. Masked lines cut descenders and accents: add `padding-block: 0.12em; margin-block: -0.12em` to the lines.
10. **Pointer followers** use `gsap.quickTo`, not a new tween per event, and only under `(hover: hover) and (pointer: fine)`.
11. **CSS `scroll-behavior: smooth`** fights Lenis and ScrollTrigger: leave it out.
12. **Nested scroll areas** need `data-lenis-prevent`. Stop Lenis (`getLenis()?.stop()`) while a dialog is open.
13. **Content hidden in CSS** waiting for JavaScript stays hidden when it fails. Set start states from the animation, or use `data-intro`.
