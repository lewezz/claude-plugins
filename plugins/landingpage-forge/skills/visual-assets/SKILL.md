---
name: visual-assets
description: Make and prepare imagery for a landing page when there is little or no source material — authored SVG, type as image, CSS and canvas textures, procedural 3D, generated assets, plus fonts, image, video and sequence pipelines. Use it when a page needs a hero visual, illustration, texture, icons, product render, og image or favicon, and when optimizing media.
---

# Visual assets

First list what the user has (logo, photos, product shots, video, 3D). Real material beats anything invented: ask for it if the concept depends on it. Never pass an invented image off as the real product, place or people.

## With no material, in this order
1. **Type as the image.** Enormous, cropped, layered, cut as a mask, a variable axis moving. Always available, always sharp.
2. **Authored SVG.** Good for diagrams, objects with clear geometry, line drawings, patterns, maps. Draw with intention: few shapes, consistent stroke and corners, real proportions, layers with ids so they can move. SVG faces, hands and realistic scenes look cheap: choose another idea. Build complex or repeated geometry with a short script in the Astro frontmatter.
3. **Procedural canvas or shader.** Materials: ink, sand, cloth, water, light, contour lines, halftone (`webgl`).
4. **Procedural 3D.** Lathe, extrude, tube and instanced geometry with one good material and good lighting. A simple form lit well beats a complex one lit badly.
5. **Image generation**, only if this session has a tool for it. Fix a style line and reuse it so all images share one hand; look at each result at full size.

Whatever the source, unify it: same grain, duotone, crop logic or light direction.

## Texture and light in CSS
- Grain: a small tiled PNG or an SVG `feTurbulence` rasterized once to a data URI. A live full-screen filter costs frames.
- Halftone, stripes, paper: repeating gradients with `mask-image`; `mix-blend-mode` on small areas only.
- Depth: layered shadows with offset and a hue from the ground, not gray blur.

## Pipelines
- **Images:** `import { Image, Picture } from 'astro:assets'` with files in `src/`; give `widths` and `sizes`. The LCP image: `loading="eager"` and `fetchpriority="high"`; all others stay lazy. Always real `width` and `height`.
- **Fonts:** Astro `fonts` in `astro.config.mjs` plus `<Font cssVariable="..." preload />` from `astro:assets`: self-hosted, with metric-matched fallback. Local files: `fontProviders.local()`. At most two families; preload only the display face.
- **Video:** muted, `playsinline`, `poster`, `preload="none"` until near the viewport; H.264 MP4 plus AV1 or VP9 WebM; under about 2-3 MB for a loop. With ffmpeg: `ffmpeg -i in.mov -an -c:v libx264 -crf 26 -pix_fmt yuv420p -movflags +faststart out.mp4`.
- **Scrubbed by scroll:** prefer a WebP or AVIF frame sequence on a canvas (60-120 frames, half on mobile, loaded in passes: every 8th first). If you scrub a video instead, encode every frame as a keyframe: `-g 1`.
- **3D models:** GLB with Meshopt or Draco compression and KTX2 or WebP textures; under about 1.5 MB.
- **og:image:** 1200x630 PNG or JPG in `public/`. Shoot a designed frame: `lpf-shot --size 1200x630 --at 0 --name og`, then copy the frame from `out/og/`.
- **Favicon:** one simple shape from the concept as SVG, legible at 16 px.
