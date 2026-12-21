---
name: level-design
description: Level design for Godot 4 C# games — critical path, pacing, teaching through layout, blockout workflow, TileMapLayer authoring, spawn/pickup data in Resources, and reachability checks with gft-run input sequences. Use it when creating or changing a level, placing encounters or pickups, or checking a level can be completed.
---

# Level design in Godot 4 + C#

## 1. Start from the real mechanics
Before laying out anything, know the numbers: run speed, jump height and distance (single/double), dash length, enemy ranges. Get them from the tuning `.tres` or measure: `gft-run -i "wait:10,move_right+jump:40" -w "Player:global_position"`. Gaps and ledges are designed against these, with a margin (≤ 80% of max jump for normal play, 95–100% only for deliberate challenges).

## 2. Critical path and structure
- Write the critical path first: start → beats → goal, as a list in the level's spec or `docs/levels/<level>.md`.
- Section the level (intro, development, twist, climax, cool-down). Each section has one main idea.
- Optional paths branch from the critical path and return to it; reward them (pickups, secrets, shortcuts).
- Signposting: light, color, open space and pickups lead the eye toward the path.

## 3. Pacing and teaching
- **Introduce → test → combine → twist**: show a mechanic in a safe spot, test it with mild risk, combine it with a known one, then a surprising use.
- Alternate tension and rest; place checkpoints before hard sections, not after.
- Difficulty ramps across sections, with a dip after each peak.
- Encounters: start with one enemy type in the open; add terrain, then mixed types.

## 4. Blockout workflow
1. Blockout with simple tiles or CSG/primitives at real scale (no art).
2. Verify the critical path (section 6). Fix layout until it passes.
3. Human playtest for flow and difficulty (`[human]` items).
4. Only then do the art pass (`art-direction`, `godot-2d-art` / `godot-3d-art`); collisions must not change.

## 5. Authoring
**2D — TileMapLayer** (one node per layer: `Ground`, `Decor`, `Foreground`, `Hazards`):
```csharp
// Programmatic blockout (e.g. from a text map); prefer painting in the editor for final levels
for (int x = 0; x < width; x++)
    _ground.SetCell(new Vector2I(x, floorY), sourceId: 0, atlasCoords: new Vector2I(0, 0));
```
**3D**: CSG blockout (`CsgBox3D` with `UseCollision = true`), then replace with meshes.

**Spawns and pickups as data** when the project does so:
```csharp
[GlobalClass]
public partial class SpawnPoint : Resource
{
    [Export] public PackedScene Scene { get; set; }
    [Export] public Vector2 Position { get; set; }
    [Export] public int Wave { get; set; }
}
```
Or as `Marker2D`/`Marker3D` nodes in a `Spawns` group read by a spawner script. Pick one approach per project.

## 6. Reachability checks with gft-run
For each section, write an input sequence that a competent player would use, and assert on position:
```bash
gft-run res://levels/level_1.tscn -f 900 \
  -i "wait:10,move_right:120,move_right+jump:25,move_right:90,jump:20,move_right:200" \
  -w "Player:global_position;Player:velocity" -s -e 60
```
- Pass: the last `global_position` samples reach the section's end marker; no fall below the kill plane.
- Use `--fixed-fps` determinism (built into `gft-run`): the same sequence gives the same result, so these commands become regression tests in the level doc.
- Look at the screenshots to check the camera frames the path and nothing blocks the view.
- If a sequence needs frame-perfect input, the section is too hard for normal play: widen it.

## 7. Return format for a level
Level summary (sections, pacing, encounters, pickups), the critical path command(s) with results, screenshots, and open questions for a human playtest.
