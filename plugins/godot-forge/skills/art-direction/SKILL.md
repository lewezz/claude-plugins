---
name: art-direction
description: Make procedural or placeholder art look intentional in Godot 4 C# — palette, shape language, readability, camera framing math, layered 2D backgrounds, drawn characters, generated tiles, 2D lighting, low-poly 3D from primitives, WorldEnvironment mood (tonemap, glow, fog), weather and UI styling — plus a screenshot critique checklist. Use it when a game has no art assets, when screenshots look flat, empty or "programmer art", and in every art/polish pass.
---

# Art direction without art assets

Most "programmer art" looks cheap because of four fixable things: no palette, no contrast hierarchy, empty space and bad framing. Fix those before adding detail. Always judge from a screenshot sheet (`gft-run -S 60 -f 360 ...`), never from code.

## 1. Decide first (write it in docs/design.md)
- **Palette of 5–7 colors** in one `Palette` static class, used everywhere: background (darkest, desaturated), ground (mid value), player (brightest, unique hue), enemies (saturated warm/threat hue), accent for pickups/UI, one highlight. Night scenes: blue-violet background, warm light accents.
- **Value hierarchy**: background < ground < props < characters < effects/UI. Squint at the screenshot: the player must still pop.
- **Shape language**: friendly = round, chunky; threat = spiky, angular; mechanical = boxy with bevels. Every entity type gets a distinct silhouette.

## 2. Camera framing (most common failure)
- Player size on screen: 2D side view ≥ 6% of screen height; top-down/three-quarter 3D 5–10%.
- 3D math: visible height at distance `d` = `2 · d · tan(fov/2)`. Player `h` meters tall covers `h / (2·d·tan(fov/2))` of the screen. With `h = 1`, `Fov = 50`, 8% → `d ≈ 13.4`. Compute it; do not guess.
- Top-down action: pitch 50–60° down, slight lead toward movement/aim, smoothing. Keep the whole play area or the next threat in view; zoom out only as far as readability allows.
- 2D: `Camera2D` with `PositionSmoothingEnabled`, look-ahead, and `Zoom` chosen so tiles are ≥ 24 px on a 720p screen.

## 3. 2D recipes
**Drawn characters** (`_Draw` in the entity script, redraw with `QueueRedraw()` when the state changes): dark outline first (same shape, 2 px bigger), then the body, then 1–2 highlight shapes and eyes. Animate by transforming the node (bob, squash), not by redrawing every frame.
```csharp
public override void _Draw()
{
    DrawCircle(Vector2.Zero, 13f, Palette.Outline);           // outline
    DrawCircle(Vector2.Zero, 11f, Palette.Player);            // body
    DrawCircle(new Vector2(-3, -4), 4f, Palette.PlayerLight); // highlight
    DrawCircle(new Vector2(4, -2), 2f, Palette.Outline);      // eye
}
```
**Layered background**: sky gradient (`GradientTexture2D` on a full-screen `TextureRect`, or `DrawPolygon` with per-vertex colors), a moon or sun with 2–3 translucent halo circles, 2–3 silhouette layers (`DrawColoredPolygon` hills/mountains/trees) in `Parallax2D` nodes with `ScrollScale` 0.1 / 0.3 / 0.6, and ambient particles (stars, fireflies, embers, dust).

**Generated tiles**: build the atlas once with `Image.CreateEmpty` + `SetPixel`: base color, noise variation (`FastNoiseLite.GetNoise2D`) of ±6% value, a 2–3 px lighter top edge (grass, moss, snow), a darker bottom rim, and a few speckles. `ImageTexture.CreateFromImage` → TileSet atlas. Add decoration tiles (grass tufts, rocks, flowers) on a separate `TileMapLayer`.

**Light**: `CanvasModulate` with a dark tint plus `PointLight2D` (texture: radial `GradientTexture2D`, `Fill = GradientTexture2D.FillEnum.Radial`) on lanterns, pickups and the player. Use `Energy` and `Color` per light; keep it cheap (few lights, no shadows unless needed).

**Particles**: `CpuParticles2D` for ambience (`Preprocess` so it is full at start) and one-shot bursts on hits and pickups (`OneShot`, `Explosiveness` 0.8–1).

## 4. 3D recipes
**Low-poly from primitives**: compose meshes from `CylinderMesh`, `SphereMesh` (low `RadialSegments`/`Rings` for a faceted look), `PrismMesh`, `BoxMesh`, `TorusMesh` in the entity's `.tscn` or script. Characters: body + head + eyes/visor (emissive) + one accessory; readable from above. For terrain or rocks use `SurfaceTool` (`Begin(Mesh.PrimitiveType.Triangles)`, `SetColor`, `AddVertex`, `GenerateNormals`, `Commit`) with vertex colors and a material with `VertexColorUseAsAlbedo = true`; jitter vertices with noise.

**Materials**: `StandardMaterial3D` with flat albedo from the palette, `Roughness` 0.7–1 for matte low-poly; emissive accents (`EmissionEnabled`, `Emission`, `EmissionEnergyMultiplier` 2–6) on lamps, eyes, pickups, so glow catches them; `RimEnabled` to separate characters from dark ground. Optional `DiffuseMode = BaseMaterial3D.DiffuseModeEnum.Toon` for a stylized look.

**Mood (`WorldEnvironment`)**: `TonemapMode = Environment.ToneMapper.Agx` or `Aces`; `GlowEnabled` with `GlowHdrThreshold` ~1 so only emissives bloom; `FogEnabled` with low `FogDensity` (0.01–0.03) and `FogLightColor` matching the sky for depth; `SsaoEnabled` for contact shadows; ambient light dim and tinted (night: blue, 0.3–0.5 energy). `VolumetricFogEnabled` looks great with spot/omni lights but costs: measure.

**Lights**: one key `DirectionalLight3D` (moon cool / sun warm) with `ShadowEnabled`; warm `OmniLight3D`/`SpotLight3D` accents on points of interest; a light on or near the player so it is always readable.

**Weather and life**: rain/snow/dust with `CpuParticles3D` or `GpuParticles3D` (stretched quads, box emission above the camera area); animated water (shader with vertex waves + fresnel, see `godot-shaders-vfx`); swaying props; lightning = brief `DirectionalLight3D`/ambient energy spike + delayed thunder.

## 5. UI that matches the game
- A `Theme` (or `AddThemeStyleboxOverride`) with `StyleBoxFlat`: `BgColor` from the palette with alpha 0.75–0.9, `SetCornerRadiusAll(6–10)`, `SetBorderWidthAll(2)`, `BorderColor` accent, `ShadowSize` 4–8. Focused/hover state in the accent color, so focus is obvious for gamepad play.
- Type scale at 720p: title 56–72, headings 28–32, body 20–24, HUD numbers ≥ 22. `LabelSettings` with `OutlineSize` 4–8 or `ShadowSize` for legibility over the world.
- Menus over a live, slowly moving view of the game world, dimmed.
- Tween panels and buttons in (scale 0.9→1, alpha 0→1, 0.15–0.25 s, ease out).

## 6. Screenshot critique checklist
For each sheet answer with yes/no and a fix:
1. Can I find the player in under a second? Is it ≥ the size target?
2. Squint test: are there 3+ distinct value layers? Is the gameplay layer the brightest?
3. Is any area of the screen flat single color for more than ~25%? Add variation, layers or props.
4. Are enemies, pickups and hazards distinguishable by color and silhouette?
5. Is there motion (particles, bobbing, water, weather) in every frame?
6. Does lighting create a focal point (light pools, glow on emissives, vignette or fog edges)?
7. Is the HUD legible and out of the way? Is UI styled with the palette, not default gray?
8. Does the menu look like part of the same game?
Record the issues, fix the worst three, re-shoot, compare side by side.
