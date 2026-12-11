---
name: godot-shaders-vfx
description: Godot 4 shaders and VFX with C# — shading language basics (canvas_item, spatial), uniforms set from C#, common effects (hit flash, dissolve, outline, screen effects), GPUParticles2D/3D, and performance notes. Use it when writing or editing a .gdshader, adding particles or post-processing, or adding visual feedback.
---

# Shaders and VFX in Godot 4 + C#

## 1. Shading language basics
- File `*.gdshader`, first line `shader_type canvas_item;` (2D/UI) or `shader_type spatial;` (3D) or `shader_type particles;`.
- Entry functions: `vertex()`, `fragment()`, `light()` (optional). 2D: read `TEXTURE` with `texture(TEXTURE, UV)`, write `COLOR`. 3D: write `ALBEDO`, `ROUGHNESS`, `METALLIC`, `EMISSION`, `ALPHA`.
- Uniforms with hints: `uniform float flash : hint_range(0.0, 1.0) = 0.0;`, `uniform vec4 tint : source_color;`, `uniform sampler2D noise;`.
- Shader compile errors appear in the log at runtime: after editing a shader run `gft-run` on a scene that uses it and read the problems.

## 2. Uniforms from C#
```csharp
var mat = (ShaderMaterial)_sprite.Material;
mat.SetShaderParameter("flash", 1.0f);
var v = (float)mat.GetShaderParameter("flash");
```
- Instances share the material: set `resource_local_to_scene = true` on it, or `_sprite.Material = (Material)mat.Duplicate();` in `_Ready`.
- 3D per-instance values without duplicating: `instance uniform` in the shader + `GeometryInstance3D.SetInstanceShaderParameter` (verify support for your renderer).

## 3. Common effects (canvas_item)
**Hit flash**
```glsl
shader_type canvas_item;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0);
void fragment() {
    vec4 c = texture(TEXTURE, UV);
    COLOR = vec4(mix(c.rgb, flash_color.rgb, flash), c.a);
}
```
**Dissolve**
```glsl
shader_type canvas_item;
uniform sampler2D noise;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 edge_color : source_color = vec4(1.0, 0.5, 0.0, 1.0);
void fragment() {
    vec4 c = texture(TEXTURE, UV);
    float n = texture(noise, UV).r;
    if (n < amount) discard;
    COLOR = (n < amount + 0.05) ? vec4(edge_color.rgb, c.a) : c;
}
```
Use a `NoiseTexture2D` with `FastNoiseLite` for `noise`.

**Outline (2D sprite)**: sample neighbors at `TEXTURE_PIXEL_SIZE * width` in 4–8 directions; if the pixel is transparent and a neighbor is opaque, output the outline color. Needs transparent padding around the sprite.

**Screen effects**: a `ColorRect` (full rect) on a top `CanvasLayer` with:
```glsl
shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;
void fragment() { COLOR = texture(screen_texture, SCREEN_UV); /* modify */ }
```
Reading the screen is costly; use one full-screen pass, not many. 3D post-processing: prefer `Environment` features (glow, tonemap, adjustments, fog) before custom passes.

## 4. Particles
- `GPUParticles2D/3D` with a `ParticleProcessMaterial` (direction, spread, velocity, gravity, scale/color curves). `CPUParticles*` only for compatibility targets.
- One-shot bursts (hits, dust): `OneShot = true`, `Explosiveness = 1`, call `Restart()` on trigger; keep one instance per emitter type and reuse it (or pool), don't instantiate per hit.
```csharp
_dust.GlobalPosition = GlobalPosition;
_dust.Restart();
```
- `Amount` and `Lifetime` drive cost; keep bursts small (8–32) and short. Set a `VisibilityRect`/`VisibilityAabb` that covers the effect so it is not culled early.
- Particle textures: small, with alpha; additive blend (`CanvasItemMaterial.BlendMode = Add`) for glows.

## 5. Performance notes
- Cost grows with **pixels covered × shader complexity**: full-screen and large transparent effects matter most; tiny sprites rarely do.
- Avoid branching on per-pixel data in heavy shaders; prefer `mix`/`step`.
- `discard` disables some optimizations in 3D (depth prepass); use alpha scissor materials where possible.
- Shader compilation can stutter the first time an effect appears: warm up by showing effects once during loading (off-screen or at alpha 0).
- Measure with `godot-performance` (before/after with identical `gft-run` commands).
