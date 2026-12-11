---
name: game-feel
description: Game-feel ("juice") catalog for Godot 4 C# — tweens/easing, trauma camera shake, hitstop, coyote time, jump buffer, variable jump height, squash & stretch, hit flash — and how to measure feel with gft-run. Use it when a mechanic feels stiff, floaty or unresponsive, when adding feedback to hits/jumps/pickups, or during a polish pass.
---

# Game feel in Godot 4 + C#

Order of impact: **input forgiveness → movement curves → camera → feedback (flash, shake, hitstop, particles, sound)**. Fix the first before adding the last.

Every value below is a tunable in a `[GlobalClass]` Resource (`.tres`), never a literal in code:
```csharp
[GlobalClass]
public partial class FeelTuning : Resource
{
    [Export(PropertyHint.Range, "0,0.3,0.01")] public float CoyoteTime { get; set; } = 0.1f;
    [Export(PropertyHint.Range, "0,0.3,0.01")] public float JumpBuffer { get; set; } = 0.12f;
    [Export(PropertyHint.Range, "0,1,0.05")]  public float JumpCutFactor { get; set; } = 0.5f;
    [Export] public float ShakeMaxOffset { get; set; } = 8f;
    [Export] public float ShakeDecay { get; set; } = 1.5f;   // trauma per second
    [Export] public float HitstopSeconds { get; set; } = 0.06f;
}
```

## 1. Input forgiveness (platformer)
```csharp
private float _coyote, _buffer;

public override void _PhysicsProcess(double delta)
{
    float dt = (float)delta;
    _coyote = IsOnFloor() ? Tuning.CoyoteTime : Mathf.Max(0, _coyote - dt);
    _buffer = Input.IsActionJustPressed("jump") ? Tuning.JumpBuffer : Mathf.Max(0, _buffer - dt);

    var v = Velocity;
    if (!IsOnFloor()) v.Y += Gravity * dt;
    if (_buffer > 0 && _coyote > 0)              // buffered press + coyote window
    {
        v.Y = -JumpVelocity;
        _buffer = 0; _coyote = 0;
    }
    if (Input.IsActionJustReleased("jump") && v.Y < 0)
        v.Y *= Tuning.JumpCutFactor;             // variable jump height
    Velocity = v;
    MoveAndSlide();
}
```
- Faster fall than rise (gravity multiplier when `Velocity.Y > 0`) removes "floaty" jumps.
- Acceleration/deceleration curves instead of instant speed: `v.X = Mathf.MoveToward(v.X, target, accel * dt)`; separate values for ground, air and turning.
- Latency: read input in `_PhysicsProcess` of the same frame you move; avoid one-frame delays through signals or deferred calls.

## 2. Tweens and easing
```csharp
var t = CreateTween().SetTrans(Tween.TransitionType.Back).SetEase(Tween.EaseType.Out);
t.TweenProperty(_sprite, "scale", Vector2.One, 0.15);
t.Parallel().TweenProperty(_sprite, "modulate:a", 1.0f, 0.15);
```
- `Kill()` the previous tween before starting a new one on the same property (keep a field).
- Common picks: `Back/Out` for pop-in, `Quad/Out` for UI moves, `Elastic/Out` sparingly, `Sine/InOut` for idle loops (`SetLoops()`).

## 3. Squash & stretch
```csharp
private Tween _squash;
private void Squash(Vector2 amount)              // e.g. (1.25, 0.8) on landing, (0.8, 1.2) on jump
{
    _squash?.Kill();
    _sprite.Scale = amount;
    _squash = CreateTween().SetTrans(Tween.TransitionType.Elastic).SetEase(Tween.EaseType.Out);
    _squash.TweenProperty(_sprite, "scale", Vector2.One, 0.25);
}
```
Scale the **visual child**, never the body with the collision shape. Pivot at the feet (offset the sprite) so it squashes into the ground.

## 4. Trauma camera shake
```csharp
public partial class ShakeCamera : Camera2D
{
    [Export] public FeelTuning Tuning { get; set; }
    private readonly FastNoiseLite _noise = new() { Seed = 1, Frequency = 2f };
    private float _trauma, _time;

    public void AddTrauma(float amount) => _trauma = Mathf.Min(1f, _trauma + amount);

    public override void _Process(double delta)
    {
        _time += (float)delta * 60f;
        _trauma = Mathf.Max(0, _trauma - Tuning.ShakeDecay * (float)delta);
        float s = _trauma * _trauma;             // quadratic: small hits barely shake
        Offset = new Vector2(_noise.GetNoise1D(_time), _noise.GetNoise1D(_time + 1000f)) * Tuning.ShakeMaxOffset * s;
    }
}
```
Noise instead of random gives smooth shake. Keep an accessibility option to scale or disable shake (`qol-ux`).

Camera basics: `PositionSmoothingEnabled` with a speed tunable; look-ahead by offsetting toward `Velocity.X` with a lerp; drag margins for platformers (`DragHorizontalEnabled`).

## 5. Hitstop
```csharp
public async void Hitstop(float seconds)
{
    Engine.TimeScale = 0.05;
    // ignoreTimeScale: the timer runs in real time while the game is slowed (verify the parameter in the installed version)
    await ToSignal(GetTree().CreateTimer(seconds, processAlways: true, processInPhysics: false, ignoreTimeScale: true),
                   SceneTreeTimer.SignalName.Timeout);
    Engine.TimeScale = 1.0;
}
```
- Put it in one autoload so overlapping hits do not fight over `TimeScale` (keep the max remaining time).
- Under `gft-run` (`--fixed-fps`) real-time timers behave differently from game time; verify hitstop by watching `Engine.TimeScale` changes or with a human test.

## 6. Hit flash
Use a `canvas_item` shader with a `flash` uniform (see `godot-shaders-vfx`) and tween it:
```csharp
var mat = (ShaderMaterial)_sprite.Material;
mat.SetShaderParameter("flash", 1.0f);
CreateTween().TweenMethod(Callable.From<float>(v => mat.SetShaderParameter("flash", v)), 1.0f, 0.0f, 0.12);
```
Make the material `resource_local_to_scene` (or duplicate it) so every instance flashes on its own.

## 7. Feedback checklist (per player action)
| Event | Visual | Motion | Sound | Time |
|---|---|---|---|---|
| Jump | dust puff | stretch | jump sfx | — |
| Land | dust | squash | land sfx (by fall speed) | — |
| Hit dealt | flash target, particles | knockback, small shake | hit sfx | hitstop |
| Hit taken | flash player, screen tint | big shake | hurt sfx | longer hitstop |
| Pickup | pop + fade | tween to HUD | pickup sfx (pitch up in combos) | — |
Not every cell is needed; consistency matters more than quantity.

## 8. Measuring feel
- **Response**: frames from input to first velocity change: `gft-run -i "wait:10,move_right:30" -w "Player:velocity"` (samples every 10 frames; for frame precision add a temporary `GD.Print("[DBG] f=... v=...")`).
- **Jump**: apex height and time to apex: `-i "wait:10,jump:20,wait:60" -w "Player:global_position"`; compare against the spec's ranges.
- **Stop distance**: release after a run, measure distance until velocity is 0.
- **Visuals**: `-s -e 5` around the event and look at the frames.
Always record before/after with identical commands; feel itself is validated by a human (`[human]` checklist).
