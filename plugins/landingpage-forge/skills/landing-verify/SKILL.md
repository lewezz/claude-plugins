---
name: landing-verify
description: How to see and check a landing page with the lpf tools — scroll contact sheets, motion filmstrips, mobile, reduced-motion and no-JS views, build, lint and the runtime audit (errors, hidden content, overflow, accessibility, CLS, weight, scroll fps). Use it to verify any visual or motion change, reproduce a bug, or before saying a page is done.
---

# Verify a landing page

`lpf-build` first: `lpf-shot` and `lpf-audit` read the built `dist/`. While iterating with a dev server, pass `--url http://localhost:4321` instead.

| To see | Command |
|---|---|
| The whole page down the scroll | `lpf-shot` (9 frames), `lpf-shot --mobile --steps 12` |
| One scroll scene in detail | `lpf-shot --at 0.22,0.25,0.28,0.31 --name scene2` |
| The intro | `lpf-shot --film 2000 --steps 12 --name intro` |
| A scroll scene in motion | `lpf-shot --film 2500 --do "glide:0.2-0.4" --name scene2-film` |
| Hover, click, pointer | `lpf-shot --film 900 --do "hover:.buy" --name hover`; `--do "move:0.2,0.5; move:0.8,0.5"` |
| Something further down the page | `--film 900 --setup "scroll:0.6" --do "click:#open"` |
| Reduced motion, no JavaScript | `lpf-shot --reduced`, `lpf-shot --nojs` |
| Other sizes | `--size 1920x1080`, `--size 1024x768`, `--size 844x390` (phone on its side) |

Then **look at the sheet with Read**; a command that prints OK proves only that it ran. For type, edges and texture open single frames in `.landingpage-forge/out/<name>/`. Different shots can run in parallel: give each a `--name`.

## Reading a filmstrip
- First frame: is anything already there, or is the page blank? How long until the headline is readable (target under 1 s)?
- Spacing between frames shows the easing: big change early and small change late means ease-out. Equal steps look mechanical.
- Look for jumps, two things fighting, empty frames in the middle, text passing over text.
- Frames are screen captures: judge order and shape from them, and smoothness from the fps line of `lpf-audit`.

## Checks
- `lpf-check [files]`: static lint; also runs after each edit. A WARN starting with `TELL-` is a taste alarm: change it, or keep it because the concept asks for it.
- `lpf-build`: type check and production build.
- `lpf-audit`: exit 1 on any ERROR. Notes:
  - `HIDDEN`: text never seen during a full scroll. Usually a trigger that never fires, or a start state with no way out. False alarm when the text needs a click (tabs, carousels): check it by hand.
  - `FPS`: relative to what this machine can reach on an empty page. If it reports a cap of 30, repeat with the charger plugged in before trusting it.
  - `A11Y contrast not measurable`: axe cannot see text over canvas or images. Check those in a frame, at their worst moment.
  - Vitals are from localhost: compare them between runs, do not quote them as field data.

If something looks wrong only in captures, check whether it depends on scroll speed or time before changing the design.
