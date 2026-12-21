---
name: godot-performance
description: Performance in Godot 4 C# games — profiler and monitors, Performance.GetMonitor, per-frame C# costs, pooling, physics settings, rendering costs, and reading report.json metrics from gft-run. Use it when the game stutters or runs slowly, before adding heavy effects, or to measure before/after a change.
---

# Performance in Godot 4 + C#

**Measure, change one thing, measure again** with identical commands. Never optimize from intuition alone.

## 1. What gft-run gives you
`gft-run` launches with `--fixed-fps`, so the game runs as fast as it can:
- `report.json` → `elapsed_ms / frames` = **average real time per frame**. Headless: logic + physics only. With `-s` (window): includes rendering, but may be capped by VSync (verify in your setup; compare like with like).
- `object_count`, `orphan_nodes` (growing orphans = leak: nodes removed from the tree but never freed).
- The report's `fps` field is not meaningful under `--fixed-fps`.
```bash
gft-run res://levels/level_1.tscn -f 600 --no-build      # baseline, headless
gft-run res://levels/level_1.tscn -f 600 --no-build -s   # with rendering
```

## 2. Monitors from code
For more detail, log monitors from a temporary debug node (remove after measuring):
```csharp
public override void _Process(double delta)
{
    if (Engine.GetProcessFrames() % 60 != 0) return;
    GD.Print($"[DBG] process={Performance.GetMonitor(Performance.Monitor.TimeProcess) * 1000:F2}ms " +
             $"physics={Performance.GetMonitor(Performance.Monitor.TimePhysicsProcess) * 1000:F2}ms " +
             $"objects={Performance.GetMonitor(Performance.Monitor.ObjectCount)} " +
             $"nodes={Performance.GetMonitor(Performance.Monitor.ObjectNodeCount)} " +
             $"draws={Performance.GetMonitor(Performance.Monitor.RenderTotalDrawCallsInFrame)}");
}
```
Custom metrics: `Performance.AddCustomMonitor("game/enemies", Callable.From(() => _enemies.Count))` (visible in the editor's Monitors tab). The editor profiler (Debugger → Profiler) shows per-function time; ask the user to capture it for hard cases.

## 3. Per-frame C# costs (most common)
- `GetNode`/`FindChild`/`GetTree().GetNodesInGroup` every frame → cache in `_Ready`.
- LINQ, `new List<>`, string formatting, boxing in `_Process`/`_PhysicsProcess` → GC spikes. Reuse buffers; build strings only on change.
- `StringName` from string literals each call → use `static readonly StringName` or generated `PropertyName`/`MethodName`/`SignalName`.
- Crossing to the engine has a cost: batch work, avoid calling Godot APIs in tight inner loops.
- Many nodes each running `_Process` → one manager iterating plain C# objects, or `SetProcess(false)` when idle.

## 4. Pooling
Bullets, particles, damage numbers: keep a pool of inactive instances.
```csharp
var b = _pool.Count > 0 ? _pool.Dequeue() : BulletScene.Instantiate<Bullet>();
b.ProcessMode = ProcessModeEnum.Inherit; b.Visible = true;
// on "death": b.ProcessMode = ProcessModeEnum.Disabled; b.Visible = false; _pool.Enqueue(b);
```

## 5. Physics
- `physics/common/physics_ticks_per_second` (default 60): raising it multiplies physics cost.
- Collision layers/masks: each body only checks what it must.
- Prefer primitive shapes over concave/polygon ones; avoid many `Area` overlaps checked every frame.
- Sleeping rigid bodies are cheap; avoid waking them needlessly.

## 6. Rendering
- 2D: draw calls rise with different textures/materials; use atlases and shared materials. Large transparent overdraw (fog, particles) costs fill rate.
- 3D: shadow-casting lights, real-time GI (SDFGI/VoxelGI), screen-space effects (SSAO, SSR), transparency and high particle counts are the usual suspects. Use LOD, visibility ranges, `MultiMeshInstance3D` for repeats.
- Renderer choice (Forward+, Mobile, Compatibility) changes costs and features; keep the project's choice unless a recorded decision says otherwise.

## 7. Report format
```
PERF: <scene/change>
| Metric | Before | After |
| ms/frame (headless) | | |
| ms/frame (rendered) | | |
| objects / orphans | | |
COMMANDS: <exact gft-run commands>
```
