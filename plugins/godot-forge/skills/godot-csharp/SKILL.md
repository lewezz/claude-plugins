---
name: godot-csharp
description: Rules and pitfalls of Godot 4 with C# (.NET). Use it ALWAYS before writing or modifying C# in a Godot project — node scripts, signals, [Export], lifecycle, input, physics, resources — and when reviewing code or fixing Godot build errors.
---

# Godot 4 + C#: mandatory rules

You are in **Godot 4 (.NET)**. Much of the Godot code you know is Godot 3 or GDScript: do not translate from memory, check this guide. When unsure about an API, search the project itself (`grep`) or the docs for the version pinned in the `.csproj` (`Godot.NET.Sdk/x.y.z`).

## 1. Script structure

```csharp
using Godot;

namespace MyGame.Player;            // optional, but consistent across the project

public partial class Player : CharacterBody2D   // ALWAYS partial; class name = file name (Player.cs)
{
    [Signal] public delegate void HealthChangedEventHandler(int current, int max); // ends in EventHandler

    [Export] public float Speed { get; set; } = 200f;
    [Export] public PackedScene BulletScene { get; set; }
    [Export] private Node2D _muzzle;     // private fields work too

    private AnimatedSprite2D _sprite;

    public override void _Ready()
    {
        _sprite = GetNode<AnimatedSprite2D>("AnimatedSprite2D"); // cache references in _Ready
    }

    public override void _PhysicsProcess(double delta)            // delta is double
    {
        var dir = Input.GetVector("move_left", "move_right", "move_up", "move_down");
        Velocity = dir * Speed;
        MoveAndSlide();                                            // no arguments
    }
}
```

- **Always `partial`** on classes deriving from a Godot type (source generators need it).
- **Class = file**: `Player.cs` → `class Player`. If they differ, the node loses its script.
- After adding/renaming an `[Export]` or a `[Signal]`, **build** (`gft-build`) so the editor and scenes see it.
- Vectors use uppercase `X`, `Y`, `Z`. `Vector2.Zero`, `Vector2.Right`, etc.
- Most Godot properties are `float` (`Position`, `Rotation`), but `delta` is `double`: convert with `(float)delta`.

## 2. Signals

```csharp
// Declare
[Signal] public delegate void DiedEventHandler();
// Emit
EmitSignal(SignalName.Died);
// Connect (preferred: generated C# event)
enemy.Died += OnEnemyDied;
button.Pressed += OnStartPressed;
// Disconnect when the emitter outlives the receiver
public override void _ExitTree() => enemy.Died -= OnEnemyDied;
// Alternative with Callable
timer.Connect(Timer.SignalName.Timeout, Callable.From(OnTimeout));
```
- Lambdas connected with `+=` **are not disconnected automatically**: keep the delegate or use methods.
- `[Signal]` parameters must be Variant-compatible (primitives, Godot structs, `GodotObject`, `Godot.Collections.*`).

## 3. Godot 3 → Godot 4 table (most frequent errors)

| ❌ Godot 3 / GDScript-ism | ✅ Godot 4 C# |
|---|---|
| `KinematicBody2D`, `Spatial` | `CharacterBody2D`, `Node3D` |
| `MoveAndSlide(velocity, Vector2.Up)` | `Velocity = v; MoveAndSlide();` (`UpDirection` is a property) |
| `scene.Instance()` | `scene.Instantiate<T>()` |
| `GetTree().ChangeScene("...")` | `GetTree().ChangeSceneToFile("res://...")` |
| `Godot.Object`, `Reference` | `GodotObject`, `RefCounted` |
| `yield(GetTree().CreateTimer(1), "timeout")` | `await ToSignal(GetTree().CreateTimer(1.0), SceneTreeTimer.SignalName.Timeout);` |
| `Connect("pressed", this, nameof(OnX))` | `button.Pressed += OnX;` |
| `EmitSignal("died")` | `EmitSignal(SignalName.Died)` |
| `Engine.EditorHint` | `Engine.IsEditorHint()` |
| `Translation` (3D) | `Position` |
| `TileMap` | `TileMapLayer` nodes (one per layer) |
| `OS.WindowSize` | `DisplayServer.WindowGetSize()` / `GetWindow().Size` |
| `rand_range` | `GD.RandRange(a, b)` or `Random.Shared` |
| `export(int) var x` | `[Export] public int X { get; set; }` |
| `onready var` | assign in `_Ready()` |
| `Tween` as a node | `var t = CreateTween(); t.TweenProperty(this, "position", target, 0.3);` |

`gft-check` detects many of these automatically.

## 4. Lifecycle and scene

- Order: constructor → `_EnterTree` → `_Ready` (children before parents) → `_Process`/`_PhysicsProcess` → `_ExitTree`.
- **Do not use the constructor** to touch nodes: they are not in the tree yet. Use `_Ready`.
- Physics and movement in `_PhysicsProcess`; visuals/UI in `_Process`; one-off input in `_UnhandledInput(InputEvent e)`.
- `QueueFree()` instead of `Free()`. Check `IsInstanceValid(node)` if you keep references to nodes that may die.
- Adding nodes during physics callbacks: `CallDeferred(Node.MethodName.AddChild, node)` or `Callable.From(() => AddChild(node)).CallDeferred()`.
- Node paths: prefer `[Export]` references or unique names (`%Name` with "Access as Unique Name") over long paths like `"../../X/Y"`.
- Autoloads: access via a static singleton set in its `_Ready` (`public static GameState Instance { get; private set; }`) instead of `GetNode("/root/...")`.

## 5. Input

- Never hardcode keys: define actions in *Project Settings → Input Map* (or the `[input]` section of `project.godot`) and use `Input.IsActionPressed("jump")`, `Input.GetVector(...)`.
- When creating a new action, **add it to project.godot** and write its name in the spec: automated tests (`gft-run --input`) depend on those names.

## 6. Performance and memory (what the reviewer checks)

- No `GetNode`, LINQ, `new List<>()` or boxing per frame in `_Process`/`_PhysicsProcess`: cache.
- Constant `StringName`/`NodePath`: use `SignalName.X`, `MethodName.X`, `PropertyName.X` or `static readonly StringName`.
- Collections passed to Godot: `Godot.Collections.Array<T>` / `Dictionary<K,V>`; internal ones: .NET collections.
- Objects created/destroyed often (bullets, particles): pooling.
- C# exceptions thrown inside Godot callbacks do not crash the game, they are only logged: **read the log** (`gft-run` summarizes it).

## 7. Data and resources

- Design data (stats, waves, items) in `[GlobalClass] public partial class EnemyStats : Resource` classes with `[Export]`, saved as `.tres`. Designers edit them without touching code.
- Load: `GD.Load<PackedScene>("res://...")` or better `[Export] PackedScene`. `ResourceLoader.LoadThreadedRequest` for large loads.
- `res://` = project folder; `user://` = player data (saves, settings).

## 8. Before declaring a task done

1. `gft-check` with no errors.
2. `gft-build` → `BUILD OK`.
3. `gft-run` on the affected scene with no errors in the log (with `--input`/`--watch` if there is behavior to verify).
4. `gft-test` if the project has tests.

Scenes: `godot-scenes` skill. Verification: `godot-verify` skill.
