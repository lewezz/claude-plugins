---
name: webgl
description: WebGL for landing pages with Three.js — when it earns its weight, lazy loading, fragment shader backgrounds, particle morphs, image distortion, scroll-driven 3D, lighting that looks expensive, color management, and phone-safe performance. Use it before writing or reviewing any canvas, shader, particle, 3D or post-processing effect.
---

# WebGL

Tested code: [references/recipes.md](references/recipes.md).

## Does it earn its place?
Yes, when the idea needs material, light, volume, thousands of things or continuous deformation, and the visitor controls it. No, when it is a moving background with no relation to the subject, or when SVG, masks or type say it better. A shader over the whole page with text on top is usually wallpaper.

One WebGL idea per page. Design its still first: if a paused frame is not beautiful, motion will not help.

## Plumbing (starter: `src/lib/gl-stage.ts`)
`mountStage(host, create)` handles pixel ratio, resize, pausing off screen, reduced motion (one still frame), context loss and cleanup. Load it lazily; three.js is about 120-180 KB compressed:
```ts
const host = document.querySelector<HTMLElement>('.stage')!;
const start = async () => { const { mountInk } = await import('../lib/ink'); mountInk(host); };
'requestIdleCallback' in window ? requestIdleCallback(start, { timeout: 1200 }) : setTimeout(start, 200);
```
- `host` needs `position: relative` and a CSS background that stands on its own: it is the loading state and the fallback.
- Fade in: `.stage canvas { animation: gl-in 0.8s both }`.
- With reduced motion the scene renders at `t = 0` and on `redraw()`: make sure that state is a good frame.
- Scroll drives it through a plain object: `gsap.to(state, { progress: 1, scrollTrigger: { scrub: true, ... } })`, read in `render`.

## Making it look expensive
- **Light:** an environment does most of the work. `RoomEnvironment` through `PMREMGenerator` is free; add one strong key light and a colored rim. Flat ambient light looks like a tutorial.
- **Material:** `MeshPhysicalMaterial` with a roughness that varies; clearcoat, sheen, iridescence or transmission if the subject has it. Transmission renders the scene twice: one object, never on phones.
- **Color:** `ACESFilmicToneMapping` shifts brand colors; use `AgXToneMapping` or `NeutralToneMapping`, or none for flat graphics. Colors typed as sRGB hex are converted by `THREE.Color`. A `ShaderMaterial` writing to the screen must end with `#include <colorspace_fragment>` to match CSS colors.
- **Shader surfaces:** build from the concept (contours, weave, caustics), with 2-3 palette colors, large slow shapes, a little grain against banding. Move the domain, not only the time.
- **Camera:** long lens (fov 25-35) for product, small eased moves. No free orbit controls on a landing page: they capture scroll.
- **Grounding:** contact shadow or reflection, or the object floats without meaning.
- **Post:** `EffectComposer`, `RenderPass`, effects, `OutputPass` last. One effect, weak. Bloom at strength 0.2-0.4 with a high threshold.

## Budget
- Pixel ratio at most 1.75, 1.25 for full-screen heavy shaders. At most 4-5 noise octaves (2-3 on phones).
- Under about 100 draw calls: use `InstancedMesh` for repetition. Under 200k triangles. Particles as one `Points`: 20-60k on desktop, 8-15k on phones, moved in the vertex shader.
- Allocate nothing in `render`. Reuse vectors.
- `THREE.Clock` is deprecated (r183): use the `t` and `dt` that `mountStage` passes, or `THREE.Timer`.
- Shader errors go to the console: `lpf-audit` and `lpf-shot` list them.
- `lpf-shot` uses the real GPU when Chrome is installed. If audit reports software GL, do not judge speed.

Lighter option for a single full-screen shader: OGL or raw WebGL2, about 10-15 KB instead of three.js.
