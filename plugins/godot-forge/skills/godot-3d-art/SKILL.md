---
name: godot-3d-art
description: 3D art integration in Godot 4 C# — glTF pipeline and import options, materials (ORM, transparency cost), lights and shadows, WorldEnvironment, ReflectionProbe/LightmapGI basics, LOD, collision generation, CSG/primitive blockout. Use it when adding or configuring models, materials, lighting or 3D blockouts.
---

# 3D art in Godot 4 + C#

After adding or changing any model or texture, run **`gft-import`** and fix the files it reports. Then `gft-run -s` and look at the screenshot.

## 1. glTF pipeline
- Prefer **glTF 2.0** (`.glb` binary or `.gltf` + textures). Scale: 1 unit = 1 m; Y up; apply transforms in the DCC before export.
- Import options live in the `.glb.import` file (set in the editor's Advanced Import Settings). Common: root type, `meshes/generate_lods`, `meshes/create_shadow_meshes`, `animation/import`, external material/mesh extraction. Change on purpose, then `gft-import`.
- **Do not edit the imported scene's nodes directly**: create an inherited scene (or a wrapper scene that instances the `.glb`) and add scripts, collisions and extra nodes there.
- Collision by node name suffix in the source file (verify the list in the installed version): `-col` (trimesh + visual), `-colonly` (trimesh only), `-convcol` / `-convcolonly` (convex), `-rigid`, `-navmesh`, `-noimp` (skip).

## 2. Materials
- `StandardMaterial3D` for most; `ORMMaterial3D` (C# class `OrmMaterial3D`) when textures pack Occlusion/Roughness/Metallic in one map (common glTF export).
- Transparency is expensive and sorts badly: prefer **alpha scissor** (cutout) for foliage/fences; real alpha blend only for glass/effects. Avoid large overlapping transparent surfaces (overdraw).
- Share materials between meshes when possible (fewer state changes). Use `resource_local_to_scene` only when instances must differ.
- From C#: `var mat = (StandardMaterial3D)mesh.GetActiveMaterial(0); mat.AlbedoColor = ...` — duplicate the material first if only one instance should change.

## 3. Lights and shadows
- Start with one `DirectionalLight3D` (sun) with shadows on, plus `WorldEnvironment` ambient. Add `OmniLight3D`/`SpotLight3D` for local accents; keep shadow-casting local lights few.
- Tune `DirectionalShadowMaxDistance` to the camera's real needs; large values blur shadows.
- Static scenes: baked lighting (`LightmapGI`) needs a bake from the editor (verify whether headless baking works in the installed version) and UV2 on meshes (`meshes/light_baking` import option).

## 4. Environment
`WorldEnvironment` + `Environment` resource: background (sky or color), ambient light, tonemap (Filmic/ACES), glow (sparingly), SSAO, fog. `SDFGI`/`VoxelGI` give dynamic GI at a real cost — only with a reason, measured (`godot-performance`). For mood and stylized low-poly looks see `art-direction`. `ReflectionProbe` for local reflections in interiors.

## 5. LOD and visibility
- Automatic mesh LOD from import (`meshes/generate_lods`); tune `LodBias` on the instance if popping is visible.
- `VisibilityRangeBegin/End` on `GeometryInstance3D` for HLOD-style swaps and culling distant props.
- Many identical props: `MultiMeshInstance3D`.

## 6. Collision
- Static level geometry: import suffixes or `MeshInstance3D.CreateTrimeshCollision()` (concave, static only).
- Dynamic bodies: convex shapes (`CreateConvexCollision()`) or primitive shapes (box/capsule/sphere) — primitives are cheapest and most stable.
- Characters: `CapsuleShape3D` on a `CharacterBody3D`, independent of the visual mesh.

## 7. Blockout and placeholders
- CSG for fast level blockout: `CsgBox3D`, `CsgCylinder3D`, `CsgCombiner3D` with `UseCollision = true`. Convert to meshes (or replace with art) before shipping: CSG is slower at runtime.
- Placeholder characters/props: primitive meshes (`BoxMesh`, `CapsuleMesh`) at real size with a flat colored material named `placeholder_*`.

## 8. Conventions and art notes
- Paths: `art/models/<entity>/<entity>.glb`, textures next to the model. Lowercase snake_case.
- Art notes: scale reference (player height), poly and texture budgets, material slots expected by code, pivot location, animation names (a contract with code).
