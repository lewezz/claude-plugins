---
name: godot-scenes
description: How to create and edit Godot 4 scenes (.tscn) and resources (.tres) safely as text, and how to compose nodes. Use it before creating or modifying any .tscn/.tres, adding nodes, collisions, UI or levels, or adding assets that Godot must import.
---

# Godot 4 scenes without the editor

`.tscn` files are text, but fragile. Rules:

## 1. Preferences (safest first)

1. **Small scene + code**: create a minimal scene (root + structural children) and build repetitive parts in `_Ready()` from C# (e.g. spawning 20 enemies).
2. **Edit an existing .tscn**: localized changes (add a node, change a property). Respect the existing format.
3. **Write a new .tscn by hand**: fine for small scenes following the template below.
4. Never fully rewrite a large editor-made scene: you lose data (UIDs, metadata, import settings).

After touching any .tscn the hook runs `gft-check` (paths, IDs, root node). Then `gft-run res://path.tscn` to check it loads without errors.

## 2. Minimal valid template

```ini
[gd_scene load_steps=3 format=3]

[ext_resource type="Script" path="res://scripts/player/Player.cs" id="1_player"]

[sub_resource type="RectangleShape2D" id="RectangleShape2D_body"]
size = Vector2(16, 28)

[node name="Player" type="CharacterBody2D"]
script = ExtResource("1_player")
Speed = 220.0

[node name="Sprite2D" type="Sprite2D" parent="."]

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("RectangleShape2D_body")

[node name="Camera2D" type="Camera2D" parent="."]
position_smoothing_enabled = true
```

Format rules:
- Header `[gd_scene load_steps=N format=3]`. `load_steps` = ext_resource + sub_resource count + 1 (Godot fixes it if wrong; not critical).
- You may **omit `uid="uid://..."`**: Godot regenerates it. Never invent random-looking UIDs or copy UIDs from another scene.
- Order: `ext_resource` → `sub_resource` → `node`s. Exactly one node without `parent` (the root). Direct children: `parent="."`; grandchildren: `parent="Child"`; deeper: `parent="Child/Grandchild"`.
- IDs: unique strings within the file; references are `ExtResource("id")` and `SubResource("id")`.
- Node properties in the engine's **snake_case** (`position`, `collision_layer`); `[Export]` properties of your C# scripts use **their C# name** (`Speed`).
- Instance another scene: `[ext_resource type="PackedScene" path="res://enemies/Slime.tscn" id="2_slime"]` and `[node name="Slime" parent="." instance=ExtResource("2_slime")]`.
- Values: `Vector2(1, 2)`, `Color(1, 0, 0, 1)`, `NodePath("../Player")`, arrays `[1, 2]`.

## 3. Recommended composition

- **One scene per entity** (Player, Enemy, Bullet, Pickup, HUD), instanced in levels.
- **Components as reusable child nodes** (`HealthComponent`, `HitboxComponent`, `Hurtbox`) with their own C# script and signals, instead of deep inheritance.
- Level root: `Node2D` / `Node3D` with children `World`, `Entities`, `UI` (`CanvasLayer`).
- Collisions: name and document layers in `project.godot` (`layer_names/2d_physics/layer_1="world"`, etc.) and refer to them by name in the spec.
- UI: `CanvasLayer` → `Control` with anchors/containers (`MarginContainer`, `VBoxContainer`); avoid absolute positions. Details: `godot-ui` skill.

## 4. Data resources (.tres)

```ini
[gd_resource type="Resource" script_class="EnemyStats" load_steps=2 format=3]

[ext_resource type="Script" path="res://data/EnemyStats.cs" id="1_stats"]

[resource]
script = ExtResource("1_stats")
MaxHealth = 30
Speed = 80.0
```
The C# class must have `[GlobalClass]` and derive from `Resource`.

## 5. Files you must NOT edit by hand

`.godot/` (cache), `*.import` (except import settings you change on purpose), `*.uid` (Godot 4.4+ manages them), `export_presets.cfg` unless the task is about exporting. After adding or changing an asset (image, sound, model, font), run **`gft-import`**: it imports headless and reports files that failed. Do this before `gft-run` or scene tests that use the asset.
