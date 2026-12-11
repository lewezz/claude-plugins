---
name: godot-2d-art
description: 2D art integration in Godot 4 C# — texture import settings (pixel art), SpriteFrames, AnimationPlayer vs AnimatedSprite2D, TileSet terrains, TileMapLayer, Parallax2D, procedural placeholders from C#, naming conventions. Use it when adding or configuring sprites, animations, tilesets or backgrounds.
---

# 2D art in Godot 4 + C#

After adding or changing any image, run **`gft-import`** and fix the files it reports. Then `gft-run -s` and look at the screenshot.

## 1. Import settings
- Defaults for most 2D: compression `Lossless`, mipmaps off (`mipmaps/generate=false` in the `.import`).
- **Pixel art**:
  - Project: `rendering/textures/canvas_textures/default_texture_filter=0` (Nearest) — in Godot 4 filtering is a CanvasItem/project setting, not a texture import option. Override per node with `TextureFilter` only if mixing styles.
  - `rendering/2d/snap/snap_2d_transforms_to_pixel=true` (and `snap_2d_vertices_to_pixel`) to avoid shimmering; verify the result with screenshots.
  - Stretch mode `viewport` with integer scaling (see `godot-ui`).
- Edit import params in the `.import` file only on purpose, then `gft-import`. Never edit `.godot/imported/`.

## 2. Animation: which node
| Need | Use |
|---|---|
| Frame-by-frame loop (run, idle) | `AnimatedSprite2D` + `SpriteFrames` |
| Several properties together (frames + hitbox + sound + position) | `AnimationPlayer` driving a `Sprite2D` (`frame`/`region`) |
| Blending/state logic | `AnimationTree` with a state machine (only when needed) |

```csharp
_anim.Play("run");                      // AnimatedSprite2D
_anim.SpeedScale = speed / MaxSpeed;    // sync to movement
_anim.FlipH = Velocity.X < 0;
_anim.AnimationFinished += OnAnimationFinished;
```
Animation names are a contract with code: check the scripts before renaming. Sprite sheets: `Sprite2D` with `Hframes`/`Vframes` and `Frame`, or SpriteFrames built from an atlas.

## 3. Tiles
- `TileSet` resource: tile size, atlas sources, physics layers (collision polygons per tile), terrain sets for autotiling.
- Paint levels with **`TileMapLayer`** nodes (one per layer: ground, decoration, foreground). `TileMap` is deprecated.
```csharp
_ground.SetCell(new Vector2I(x, y), sourceId: 0, atlasCoords: new Vector2I(1, 0));
_ground.SetCellsTerrainConnect(cells, terrainSet: 0, terrain: 0);   // autotile a list of cells
```
- Collision comes from the TileSet physics layer; set the layer/mask names in `project.godot`.

## 4. Backgrounds and parallax
`Parallax2D` (Godot 4.3+; older projects use `ParallaxBackground` + `ParallaxLayer`): set `ScrollScale` (e.g. 0.2 far, 0.5 mid) and `RepeatSize` for infinite scrolling. Verify the node exists in the installed version.

## 5. Procedural placeholders
When no art exists, generate obvious placeholders instead of leaving nodes invisible:
```csharp
// Runtime placeholder texture (verify Image.CreateEmpty in the installed version; older 4.x used Image.Create)
var img = Image.CreateEmpty(16, 16, false, Image.Format.Rgba8);
img.Fill(new Color(1f, 0f, 1f));                      // magenta = "replace me"
_sprite.Texture = ImageTexture.CreateFromImage(img);
```
- Prefer real PNG placeholder files (`placeholder_player_16x16.png`) so scenes reference them and the artist replaces the file in place. A `ColorRect`/`Polygon2D` child is fine for blockouts.
- Placeholders have the final size and pivot so code and collisions do not change when art arrives.

## 6. Conventions
- Paths: `art/<entity>/<entity>_<anim>.png`, `art/tiles/<set>.png`, `art/ui/...`. Lowercase snake_case file names.
- Sizes: power-of-two not required; keep a consistent pixel density (e.g. 16 px per tile, characters 16×24).
- Pivot/origin at the feet for characters (`Offset` on the sprite); document it in art notes.
- Art notes for the human artist: palette, sizes, frame counts and timings, pivot, naming.
