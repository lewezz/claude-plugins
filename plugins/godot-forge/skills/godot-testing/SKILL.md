---
name: godot-testing
description: How to set up and write automated tests for a Godot 4 C# game (GdUnit4Net recommended, Chickensoft GoDotTest as alternative), what to test and how to make code testable. Use it when adding tests, when gft-test says no tests are configured, or when planning how a feature will be verified.
---

# Tests in Godot 4 + C#

## 1. What to test (game test pyramid)

1. **Pure logic in plain C#** (no nodes): damage formulas, inventory, economy, seeded procedural generation, state machines. → Fast unit tests. **Design for this**: move logic out of nodes into plain classes the node uses.
2. **Isolated scenes**: load `Player.tscn`, simulate input/frames, check state. → Scene tests (need the Godot runtime).
3. **Full flow**: `gft-run` with `--input` and `--watch` on a level (smoke test / automated playtest).

Every acceptance criterion in a spec must land in at least one of these three levels.

## 2. Set up GdUnit4Net (recommended)

1. Add the GdUnit4Net NuGet packages to the game's `.csproj` (or to a separate test project referencing it): `gdUnit4.test.adapter` first, then `gdUnit4.api` (optionally `gdUnit4.analyzers`), plus `Microsoft.NET.Test.Sdk`. Use `dotnet add package <name>` instead of writing version numbers from memory.
2. **Version mismatch**: the latest stable adapter may require a newer (even prerelease) `gdUnit4.api` than the latest stable one; restore then fails with `NU1605 Detected package downgrade`. Set `gdUnit4.api` to the exact version the error says the adapter needs.
3. Set `GF_TEST_FRAMEWORK="gdunit4"` in `.godot-forge/config.env`. `gft-init` creates a `.runsettings` with `GODOT_BIN`; `gft-test` uses it automatically, and plain `dotnet test --settings .runsettings` works too.
4. `gft-test` sets `DOTNET_ROLL_FORWARD=LatestMajor` (like Godot itself) so a `net8.0` test host runs when only a newer .NET runtime is installed.
5. Run `gft-test` and check it finds 1 sample test before writing more.
6. The GdUnit4Net scene API changes between major versions: if an API below does not exist, check the installed package's XML docs (`~/.nuget/packages/gdunit4.api/<version>/lib/*/gdUnit4Api.xml`).

Location: `tests/` inside the Godot project (so `res://` works in scene tests), mirroring the code's folder structure.

### Unit test
```csharp
using GdUnit4;
using static GdUnit4.Assertions;

namespace MyGame.Tests;

[TestSuite]
public class DamageCalculatorTest
{
    [TestCase]
    public void Critical_DoublesDamage()
        => AssertThat(DamageCalculator.Compute(baseDamage: 10, critical: true)).IsEqual(20);

    [TestCase(0, 0)]
    [TestCase(5, 5)]
    public void NonCritical_KeepsDamage(int input, int expected)
        => AssertThat(DamageCalculator.Compute(input, critical: false)).IsEqual(expected);
}
```

### Scene test (verified with gdUnit4.api 5.1 + Godot 4.7; check names in your version)
```csharp
[TestCase]
[RequireGodotRuntime]
public async Task Player_MovesRight_WhenActionHeld()
{
    var runner = ISceneRunner.Load("res://scenes/main.tscn");
    var player = runner.Scene().GetNode<Player>("Player");
    var start = player.Position.X;
    runner.SimulateActionPress("move_right");     // HOLD. SimulateActionPressed = tap (press + release)
    await runner.SimulateFrames(30, 16);          // 30 frames of 16 ms each
    runner.SimulateActionRelease("move_right");
    AssertThat(player.Position.X).IsGreater(start);
}
```
- `SimulateActionPress` holds an action; `SimulateActionPressed` is a single tap. Using the tap for movement is a common silent failure.
- Always pass the per-frame delta (`SimulateFrames(n, ms)`): without it, frames follow the wall clock and physics may not tick, so movement tests become flaky.

## 3. Alternative: Chickensoft GoDotTest
Runs tests inside the game (`--run-tests`). Use it if the project already uses the Chickensoft ecosystem. `GF_TEST_FRAMEWORK="godottest"`.

## 4. Rules for writing tests
- Name: `Subject_Condition_Result`.
- One behavior per test; no `Thread.Sleep`: simulated frames.
- Randomness with an injected fixed seed.
- A fixed bug = a test that reproduces it (fails before, passes after).
- Do not test the engine (that `MoveAndSlide` moves): test **your** rules.
- If something is hard to test, the logic is too coupled to nodes: propose the refactor.
