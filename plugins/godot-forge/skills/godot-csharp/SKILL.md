---
name: godot-csharp
description: Reglas y trampas de Godot 4 con C# (.NET). Úsala SIEMPRE antes de escribir o modificar código C# de un proyecto Godot — scripts de nodos, señales, [Export], ciclo de vida, input, física, recursos — y al revisar código o corregir errores de compilación de Godot.
---

# Godot 4 + C#: reglas obligatorias

Estás en **Godot 4 (.NET)**. Gran parte del código de Godot que conoces es de Godot 3 o de GDScript: no lo traduzcas de memoria, comprueba esta guía. Ante la duda sobre una API, busca en el propio proyecto (`grep`) o en la documentación de la versión fijada en `.godot-forge/config.env` / el `.csproj` (`Godot.NET.Sdk/x.y.z`).

## 1. Estructura de un script

```csharp
using Godot;

namespace MiJuego.Player;            // opcional, pero coherente en todo el proyecto

public partial class Player : CharacterBody2D   // SIEMPRE partial; el nombre = nombre del archivo (Player.cs)
{
    [Signal] public delegate void HealthChangedEventHandler(int current, int max); // termina en EventHandler

    [Export] public float Speed { get; set; } = 200f;
    [Export] public PackedScene BulletScene { get; set; }
    [Export] private Node2D _muzzle;     // también vale en campos privados

    private AnimatedSprite2D _sprite;

    public override void _Ready()
    {
        _sprite = GetNode<AnimatedSprite2D>("AnimatedSprite2D"); // cachear referencias en _Ready
    }

    public override void _PhysicsProcess(double delta)            // delta es double
    {
        var dir = Input.GetVector("move_left", "move_right", "move_up", "move_down");
        Velocity = dir * Speed;
        MoveAndSlide();                                            // sin argumentos
    }
}
```

- **`partial` siempre** en clases que heredan de un tipo de Godot (los source generators lo necesitan).
- **Clase = archivo**: `Player.cs` → `class Player`. Si no coinciden, el nodo pierde el script.
- Tras añadir/renombrar un `[Export]` o una `[Signal]` hay que **compilar** (`gf-build`) para que el editor y las escenas lo vean.
- Los vectores usan `X`, `Y`, `Z` en mayúscula. `Vector2.Zero`, `Vector2.Right`, etc.
- `float` para la mayoría de propiedades de Godot (`Position`, `Rotation`), pero `delta` llega como `double`: convierte con `(float)delta`.

## 2. Señales

```csharp
// Declarar
[Signal] public delegate void DiedEventHandler();
// Emitir
EmitSignal(SignalName.Died);
// Conectar (preferido: evento C# generado)
enemy.Died += OnEnemyDied;
button.Pressed += OnStartPressed;
// Desconectar cuando el emisor vive más que el receptor
public override void _ExitTree() => enemy.Died -= OnEnemyDied;
// Alternativa con Callable
timer.Connect(Timer.SignalName.Timeout, Callable.From(OnTimeout));
```
- Las lambdas conectadas con `+=` **no se desconectan solas**: guarda el delegado o usa métodos.
- Las señales de una `[Signal]` sólo aceptan parámetros compatibles con Variant (tipos primitivos, structs de Godot, `GodotObject`, `Godot.Collections.*`).

## 3. Tabla Godot 3 → Godot 4 (errores más frecuentes)

| ❌ Godot 3 / GDScript-ismo | ✅ Godot 4 C# |
|---|---|
| `KinematicBody2D`, `Spatial` | `CharacterBody2D`, `Node3D` |
| `MoveAndSlide(velocity, Vector2.Up)` | `Velocity = v; MoveAndSlide();` (`UpDirection` es propiedad) |
| `scene.Instance()` | `scene.Instantiate<T>()` |
| `GetTree().ChangeScene("...")` | `GetTree().ChangeSceneToFile("res://...")` |
| `Godot.Object`, `Reference` | `GodotObject`, `RefCounted` |
| `yield(GetTree().CreateTimer(1), "timeout")` | `await ToSignal(GetTree().CreateTimer(1.0), SceneTreeTimer.SignalName.Timeout);` |
| `Connect("pressed", this, nameof(OnX))` | `button.Pressed += OnX;` |
| `EmitSignal("died")` | `EmitSignal(SignalName.Died)` |
| `Engine.EditorHint` | `Engine.IsEditorHint()` |
| `Translation` (3D) | `Position` |
| `TileMap` | nodos `TileMapLayer` (uno por capa) |
| `OS.WindowSize` | `DisplayServer.WindowGetSize()` / `GetWindow().Size` |
| `rand_range` | `GD.RandRange(a, b)` o `Random.Shared` |
| `export(int) var x` | `[Export] public int X { get; set; }` |
| `onready var` | asignar en `_Ready()` |
| `Tween` como nodo | `var t = CreateTween(); t.TweenProperty(this, "position", target, 0.3);` |

`gf-check` detecta muchos de estos automáticamente.

## 4. Ciclo de vida y escena

- Orden: constructor → `_EnterTree` → `_Ready` (hijos antes que padres) → `_Process`/`_PhysicsProcess` → `_ExitTree`.
- **No uses el constructor** para tocar nodos: aún no están en el árbol. Usa `_Ready`.
- Física y movimiento en `_PhysicsProcess`; visuales/UI en `_Process`; input puntual en `_UnhandledInput(InputEvent e)`.
- `QueueFree()` en vez de `Free()`. Comprueba `IsInstanceValid(node)` si guardas referencias a nodos que pueden morir.
- Añadir nodos durante señales de física: `CallDeferred(Node.MethodName.AddChild, nodo)` o `Callable.From(() => AddChild(nodo)).CallDeferred()`.
- Rutas de nodos: prefiere `[Export]` de referencias o nombres únicos (`%Nombre` con "Access as Unique Name") antes que rutas largas `"../../X/Y"`.
- Autoloads: accede vía un singleton estático asignado en su `_Ready` (`public static GameState Instance { get; private set; }`) en lugar de `GetNode("/root/...")`.

## 5. Input

- Nunca teclas hardcodeadas: define acciones en *Project Settings → Input Map* (o en `project.godot` sección `[input]`) y usa `Input.IsActionPressed("jump")`, `Input.GetVector(...)`.
- Al crear una acción nueva, **añádela a project.godot** y documenta su nombre en la spec: los tests automáticos (`gf-run --input`) dependen de esos nombres.

## 6. Rendimiento y memoria (lo que el reviewer va a mirar)

- Nada de `GetNode`, LINQ, `new List<>()` o boxing en `_Process`/`_PhysicsProcess` por frame: cachea.
- `StringName`/`NodePath` constantes: usa `SignalName.X`, `MethodName.X`, `PropertyName.X` o `static readonly StringName`.
- Colecciones que van a Godot: `Godot.Collections.Array<T>` / `Dictionary<K,V>`; internas: colecciones de .NET.
- Objetos que se crean/destruyen mucho (balas, partículas): pooling.
- Las excepciones C# no tiradas dentro de callbacks de Godot no tumban el juego, sólo se registran: **lee el log** (`gf-run` lo resume).

## 7. Datos y recursos

- Datos de diseño (stats, oleadas, ítems) en clases `[GlobalClass] public partial class EnemyStats : Resource` con `[Export]`, guardadas como `.tres`. Así el diseñador las edita sin tocar código.
- Cargar: `GD.Load<PackedScene>("res://...")` o mejor `[Export] PackedScene`. `ResourceLoader.LoadThreadedRequest` para cargas grandes.
- `res://` = carpeta del proyecto; `user://` = datos del jugador (partidas guardadas).

## 8. Antes de dar una tarea por terminada

1. `gf-check` sin errores.
2. `gf-build` → `BUILD OK`.
3. `gf-run` sobre la escena afectada sin errores en el log (y con `--input`/`--watch` si hay comportamiento que verificar).
4. `gf-test` si el proyecto tiene tests.

Más detalle sobre escenas: skill `godot-scenes`. Sobre verificación: skill `godot-verify`.
