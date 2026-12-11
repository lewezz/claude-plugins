---
name: godot-patterns
description: Patrones de arquitectura para juegos Godot 4 en C# — organización de carpetas, autoloads, event bus, máquinas de estado, componentes, datos en Resources, guardado, pooling — y cuándo usar cada uno. Úsala al diseñar la estructura de una feature, escribir un ADR o revisar decisiones de arquitectura.
---

# Patrones para Godot 4 + C#

Principio: **lo más simple que aguante la feature**. No metas un patrón hasta que haya dos usos reales. Toda decisión no trivial se registra en `docs/adr/NNNN-titulo.md`.

## Estructura de carpetas (por feature, no por tipo)
```
<proyecto>/
  autoload/          GameState.cs, Events.cs, SaveSystem.cs
  common/            componentes reutilizables (HealthComponent, Hitbox...), utilidades
  data/              clases Resource ([GlobalClass]) y sus .tres
  features/
    player/          Player.tscn, Player.cs, PlayerStates/...
    enemies/slime/   Slime.tscn, Slime.cs
    ui/hud/          Hud.tscn, Hud.cs
  levels/            Level1.tscn ...
  tests/
```
Si el proyecto ya tiene otra estructura, **respétala** y no la reorganices sin ADR.

## Comunicación
- **Hacia abajo** (padre → hijo): llamada a método directa.
- **Hacia arriba** (hijo → padre): señal.
- **Entre sistemas lejanos**: event bus autoload.
```csharp
public partial class Events : Node   // autoload "Events"
{
    public static Events Bus { get; private set; }
    [Signal] public delegate void EnemyDiedEventHandler(Vector2 position, int score);
    [Signal] public delegate void PlayerHealthChangedEventHandler(int current, int max);
    public override void _EnterTree() => Bus = this;
}
// Emisor:   Events.Bus.EmitSignal(Events.SignalName.EnemyDied, GlobalPosition, 10);
// Oyente:   Events.Bus.EnemyDied += OnEnemyDied;  (y -= en _ExitTree)
```
No conviertas todo en eventos globales: si dos nodos son padre e hijo, usa señal directa.

## Estado global
Un autoload `GameState` con datos de sesión (puntuación, nivel actual, flags). Nada de lógica de gameplay dentro. Persistencia en `SaveSystem` (JSON a `user://save.json` con `FileAccess`, DTOs con versión).

## Máquinas de estado
- Pocos estados y sencillos → `enum` + `switch` en `_PhysicsProcess`.
- Muchos estados con lógica propia → clase base `State` (C# plano o nodo hijo) con `Enter/Exit/PhysicsUpdate/HandleInput` y un `StateMachine` que los cambia. Las transiciones se documentan en la spec como tabla.
- (Opcional) Chickensoft LogicBlocks si el equipo ya lo usa.

## Componentes
Comportamientos reutilizables como nodos hijo con `[Export]` y señales: `HealthComponent` (señales `Died`, `Damaged`), `HitboxComponent`/`HurtboxComponent` (`Area2D`), `VelocityComponent`. La entidad los orquesta; los componentes no se conocen entre sí.

## Datos de diseño
Stats, curvas, oleadas, loot: `Resource` con `[GlobalClass]` + `.tres` en `data/`. El código nunca tiene números mágicos de balance. El Game Designer edita los `.tres`.

## Escenas y carga
- Cambiar de nivel: `GetTree().ChangeSceneToFile` o un `SceneManager` autoload con pantalla de carga si los niveles son grandes.
- Spawns frecuentes: pool (`Queue<T>` de instancias desactivadas con `ProcessMode = Disabled` y `Visible = false`).

## Lógica testeable
Separa reglas en clases C# planas (`DamageCalculator`, `Inventory`, `WaveSchedule`) que los nodos usan. Los nodos quedan como "pegamento" fino entre motor y reglas.

## Plantilla de ADR
```markdown
# NNNN — Título
Fecha: AAAA-MM-DD · Estado: propuesta | aceptada | sustituida por NNNN
## Contexto
## Decisión
## Alternativas descartadas
## Consecuencias
```
