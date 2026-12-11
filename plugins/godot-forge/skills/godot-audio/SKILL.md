---
name: godot-audio
description: Godot 4 audio with C# — buses and effects, AudioStreamPlayer/2D/3D, random pitch/volume, AudioStreamRandomizer, music crossfade, polyphony, loop import settings. Use it when adding sounds or music, wiring feedback sounds to events, or setting up volume settings.
---

# Audio in Godot 4 + C#

After adding or changing audio files, run **`gft-import`**. Headless runs have no audio output: verify wiring through the log (no errors) and temporary `[DBG]` prints or `--watch` on the player's `playing` property.

## 1. Buses
- Layout in `default_bus_layout.tres`: `Master` → `Music`, `SFX`, `UI`, (`Voice`). Every player sets `Bus`.
- Effects per bus: `AudioEffectLimiter` or `Compressor` on Master, `Reverb` on an ambience/SFX send, `LowPassFilter` for "muffled" states (pause menu, underwater) toggled at runtime.
```csharp
int music = AudioServer.GetBusIndex("Music");
AudioServer.SetBusVolumeDb(music, Mathf.LinearToDb(0.7f));   // settings slider 0..1
AudioServer.SetBusMute(music, false);
AudioServer.SetBusEffectEnabled(music, 0, true);           // effect index on that bus
```
Volume settings and persistence: `qol-ux`.

## 2. Players
| Node | Use |
|---|---|
| `AudioStreamPlayer` | Non-positional: music, UI, global stingers |
| `AudioStreamPlayer2D` | 2D positional (panning + attenuation): `MaxDistance`, `Attenuation` |
| `AudioStreamPlayer3D` | 3D positional: `UnitSize`, `MaxDistance`, `AttenuationModel`, Doppler |

```csharp
[Export] public AudioStreamPlayer2D HitSfx { get; set; }
private void OnHit() { HitSfx.PitchScale = (float)GD.RandRange(0.9, 1.1); HitSfx.Play(); }
```
- Sounds attached to nodes that die (enemy death sfx) are cut when the node is freed: play them from a persistent pool/autoload at the position, or reparent the player before freeing.

## 3. Variation and polyphony
- `AudioStreamRandomizer`: several streams + `RandomPitch` / `RandomVolumeOffsetDb`; assign it as the player's `Stream` (verify property names in the installed version).
- `MaxPolyphony` on a player lets it overlap itself (e.g. 4 for rapid gunfire) instead of cutting.
- Rate-limit very frequent sounds (pickups in a combo): ignore triggers closer than ~50 ms or raise pitch per step for a combo feel.

## 4. Music
- Crossfade with two `AudioStreamPlayer`s on the `Music` bus:
```csharp
private async void CrossfadeTo(AudioStream next, float seconds = 1.5f)
{
    (_current, _other) = (_other, _current);
    _current.Stream = next; _current.VolumeDb = -60f; _current.Play();
    var t = CreateTween().SetParallel();
    t.TweenProperty(_current, "volume_db", 0f, seconds);
    t.TweenProperty(_other, "volume_db", -60f, seconds);
    await ToSignal(t, Tween.SignalName.Finished);
    _other.Stop();
}
```
- Put the music manager in an autoload with `ProcessMode = Always` so it survives scene changes and pause.
- Interactive/layered music: `AudioStreamSynchronized` / `AudioStreamInteractive` (Godot 4.3+, verify in the installed version) or several synced players with volume per layer.

## 5. Import and loops
- OGG Vorbis for music and long ambience; WAV for short SFX (low latency). MP3 is supported too.
- Loops are an import setting: OGG/MP3 `loop` (+ `loop_offset`); WAV `edit/loop_mode` and loop points. Set in the `.import` file on purpose, then `gft-import`.
- Normalize levels in the source files; mix with bus volumes, not per-player extremes.

## 6. Feedback wiring
- Trigger sounds from existing signals/events (`Died`, `Jumped`, event bus), not by adding gameplay checks.
- Keep a table in the spec or `docs/`: event → sound file → bus → variation.
- Placeholder sounds are named `placeholder_*` and listed for replacement (length, mood, loop or not).
