---
name: godot-patterns
description: Architecture patterns for Godot 4 C# games — folder layout, autoloads, event bus, state machines, components, data in Resources, saving, pooling — and when to use each. Use it when designing a game's or feature's structure or reviewing architecture decisions.
---

# Patterns for Godot 4 + C#

Principle: **the simplest thing that holds the feature**. Do not add a pattern until there are two real uses. Record a non-trivial decision as one line under "Decisions" in `docs/design.md` (what and why).

## Folder layout (by feature, not by type)
```
<project>/
  autoload/          GameState.cs, Events.cs, SaveSystem.cs
  common/            reusable components (HealthComponent, Hitbox...), utilities
  data/              Resource classes ([GlobalClass]) and their .tres
  features/
    player/          Player.tscn, Player.cs, PlayerStates/...
    enemies/slime/   Slime.tscn, Slime.cs
    ui/hud/          Hud.tscn, Hud.cs
  levels/            Level1.tscn ...
  tests/
```
If the project already has another layout, **respect it** and do not reorganize without a recorded decision.

## Communication
- **Down** (parent → child): direct method call.
- **Up** (child → parent): signal.
- **Between distant systems**: event bus autoload.
```csharp
public partial class Events : Node   // autoload "Events"
{
    public static Events Bus { get; private set; }
    [Signal] public delegate void EnemyDiedEventHandler(Vector2 position, int score);
    [Signal] public delegate void PlayerHealthChangedEventHandler(int current, int max);
    public override void _EnterTree() => Bus = this;
}
// Emitter:  Events.Bus.EmitSignal(Events.SignalName.EnemyDied, GlobalPosition, 10);
// Listener: Events.Bus.EnemyDied += OnEnemyDied;  (and -= in _ExitTree)
```
Do not turn everything into global events: parent and child use a direct signal.

## Global state
One `GameState` autoload with session data (score, current level, flags). No gameplay logic inside. Persistence in `SaveSystem` (JSON to `user://save.json` with `FileAccess`, versioned DTOs).

## State machines
- Few, simple states → `enum` + `switch` in `_PhysicsProcess`.
- Many states with their own logic → base `State` class (plain C# or child node) with `Enter/Exit/PhysicsUpdate/HandleInput` and a `StateMachine` that switches them. Document transitions in the spec as a table.
- (Optional) Chickensoft LogicBlocks if the team already uses it.

## Components
Reusable behaviors as child nodes with `[Export]` and signals: `HealthComponent` (signals `Died`, `Damaged`), `HitboxComponent`/`HurtboxComponent` (`Area2D`), `VelocityComponent`. The entity orchestrates them; components do not know each other.

## Design data
Stats, curves, waves, loot: `Resource` with `[GlobalClass]` + `.tres` in `data/`. Code never holds magic balance numbers; tuning happens in the `.tres`. Group related values (one `PlayerTuning`, one `WaveTable`) rather than one file per number.

## Scenes and loading
- Changing level: `GetTree().ChangeSceneToFile` or a `SceneManager` autoload with a loading screen for large levels.
- Frequent spawns: pool (`Queue<T>` of inactive instances with `ProcessMode = Disabled` and `Visible = false`).

## Testable logic
Split rules into plain C# classes (`DamageCalculator`, `Inventory`, `WaveSchedule`) used by nodes. Nodes stay as thin glue between engine and rules.
