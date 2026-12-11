---
name: godot-scenes
description: Cómo crear y editar escenas (.tscn) y recursos (.tres) de Godot 4 de forma segura desde texto, y cómo componer nodos. Úsala antes de crear o modificar cualquier .tscn/.tres, añadir nodos, colisiones, UI o niveles.
---

# Escenas de Godot 4 sin editor

Los `.tscn` son texto, pero frágiles. Reglas:

## 1. Preferencias (de más a menos segura)

1. **Escena pequeña + código**: crea una escena mínima (raíz + hijos estructurales) y genera el resto en `_Ready()` desde C# cuando sean cosas repetitivas (p. ej. instanciar 20 enemigos).
2. **Editar un .tscn existente**: cambios localizados (añadir un nodo, cambiar una propiedad). Respeta el formato existente.
3. **Escribir un .tscn nuevo a mano**: válido para escenas pequeñas siguiendo la plantilla de abajo.
4. Nunca reescribas por completo una escena grande hecha en el editor: perderás datos (UIDs, metadatos, ajustes de import).

Después de tocar cualquier .tscn: el hook ejecuta `gf-check` (rutas, IDs, nodo raíz). Luego `gf-run res://ruta.tscn` para comprobar que carga sin errores.

## 2. Plantilla mínima válida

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

Reglas del formato:
- Cabecera `[gd_scene load_steps=N format=3]`. `load_steps` = nº de ext_resource + sub_resource + 1 (si se equivoca, Godot lo corrige; no es crítico).
- Puedes **omitir `uid="uid://..."`**: Godot lo regenera. Nunca inventes UIDs con formato aleatorio ni copies UIDs de otra escena.
- Orden: `ext_resource` → `sub_resource` → `node`s. Un solo nodo sin `parent` (la raíz). Hijos directos: `parent="."`; nietos: `parent="Hijo"`; más abajo: `parent="Hijo/Nieto"`.
- IDs: cadenas únicas dentro del archivo; las referencias son `ExtResource("id")` y `SubResource("id")`.
- Propiedades de nodo en **snake_case** del motor (`position`, `collision_layer`); las propiedades `[Export]` de tus scripts C# con **su nombre C#** (`Speed`).
- Instanciar otra escena: `[ext_resource type="PackedScene" path="res://enemies/Slime.tscn" id="2_slime"]` y `[node name="Slime" parent="." instance=ExtResource("2_slime")]`.
- Valores: `Vector2(1, 2)`, `Color(1, 0, 0, 1)`, `NodePath("../Player")`, arrays `[1, 2]`.

## 3. Composición recomendada

- **Una escena por entidad** (Player, Enemy, Bullet, Pickup, HUD) e instánciala en los niveles.
- **Componentes como nodos hijos** reutilizables (`HealthComponent`, `HitboxComponent`, `Hurtbox`) con su script C# y señales, en vez de herencia profunda.
- Raíz del nivel: `Node2D` / `Node3D` con hijos `World`, `Entities`, `UI` (`CanvasLayer`).
- Colisiones: define y documenta las capas en `project.godot` (`layer_names/2d_physics/layer_1="world"`, etc.) y úsalas por nombre en la spec.
- UI: `CanvasLayer` → `Control` con anchors/containers (`MarginContainer`, `VBoxContainer`); evita posiciones absolutas.

## 4. Recursos de datos (.tres)

```ini
[gd_resource type="Resource" script_class="EnemyStats" load_steps=2 format=3]

[ext_resource type="Script" path="res://data/EnemyStats.cs" id="1_stats"]

[resource]
script = ExtResource("1_stats")
MaxHealth = 30
Speed = 80.0
```
La clase C# debe llevar `[GlobalClass]` y heredar de `Resource`.

## 5. Archivos que NO debes editar a mano

`.godot/` (caché), `*.import`, `*.uid` (Godot 4.4+ los gestiona), `export_presets.cfg` salvo que la tarea sea de exportación. Si un recurso nuevo (imagen, sonido) necesita importarse, ejecuta `"$GODOT_BIN" --headless --path <proyecto> --import` (o abre el editor una vez).
