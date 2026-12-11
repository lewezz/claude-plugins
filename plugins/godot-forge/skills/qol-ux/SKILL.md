---
name: qol-ux
description: Quality-of-life checklist and patterns for Godot 4 C# games — pause, input remapping, settings persistence with ConfigFile, accessibility, autosave, skip/hold-to-confirm, gamepad parity — plus an audit template and the QoL vs UI responsibility split. Use it when auditing comfort features, adding settings or accessibility options, or planning a demo/release.
---

# Quality of life (QoL)

**QoL decides WHAT exists and how it behaves** (options, defaults, persistence, rules). **UI decides HOW it looks and is navigated** (`godot-ui`). The QoL designer hands the UI designer a list of options with types, ranges and defaults.

## 1. Checklist by priority

**P0 — expected by every player**
- Pause at any time during gameplay (`ui_cancel`/Start), including on focus loss (optional setting).
- Settings persist between sessions; defaults are sane (volume < 100%, window mode follows the OS).
- Master/Music/SFX volume sliders.
- Full gamepad parity: everything reachable without a mouse; prompts match the last used device.
- No progress loss: save on checkpoints/level end; confirm before quitting with unsaved progress.

**P1 — strongly expected**
- Input remapping (keyboard and gamepad), with reset to defaults and conflict handling.
- Window mode, resolution/scale, VSync, frame cap.
- Skip or speed up cutscenes/dialogue (hold-to-skip to avoid accidents); text speed.
- Hold-to-confirm for destructive actions (delete save).
- Autosave with visible indicator.

**P2 — accessibility and polish**
- Screen shake / flash intensity sliders (0 = off); reduced motion.
- Subtitles and size; UI scale; high-contrast or colorblind-friendly palettes for key info.
- Toggle vs hold for sustained actions (sprint, aim).
- Difficulty or assist options (game speed, invincibility) if the design allows.
- Onboarding: teach controls in context; re-readable controls screen.

## 2. Settings model and persistence
```csharp
public partial class Settings : Node   // autoload "Settings"
{
    public static Settings Instance { get; private set; }
    private const string Path = "user://settings.cfg";
    private readonly ConfigFile _cfg = new();

    public float MasterVolume { get; set; } = 0.8f;
    public float ShakeScale { get; set; } = 1f;

    public override void _EnterTree() { Instance = this; Load(); Apply(); }

    public void Load()
    {
        if (_cfg.Load(Path) != Error.Ok) return;              // first run: keep defaults
        MasterVolume = (float)_cfg.GetValue("audio", "master", MasterVolume);
        ShakeScale = (float)_cfg.GetValue("accessibility", "shake_scale", ShakeScale);
    }

    public void Save()
    {
        _cfg.SetValue("audio", "master", MasterVolume);
        _cfg.SetValue("accessibility", "shake_scale", ShakeScale);
        _cfg.Save(Path);
    }

    public void Apply()
    {
        AudioServer.SetBusVolumeDb(AudioServer.GetBusIndex("Master"), Mathf.LinearToDb(MasterVolume));
    }
}
```
- Keep the model (values, load/save/apply) in plain C# where possible and unit-test it; the screen only reads and writes the model.
- Version the file (`[meta] version=1`) to migrate later.
- Window: `DisplayServer.WindowSetMode(DisplayServer.WindowMode.Fullscreen)`, `DisplayServer.WindowSetVsyncMode(DisplayServer.VSyncMode.Enabled)`, `Engine.MaxFps`.

## 3. Input remapping
```csharp
public static void Rebind(StringName action, InputEvent newEvent)
{
    InputMap.ActionEraseEvents(action);   // or erase only events of the same device type
    InputMap.ActionAddEvent(action, newEvent);
}
```
- Capture the next `InputEventKey`/`InputEventJoypadButton` in `_Input` while a "press a key" prompt is open; ignore `ui_cancel` to allow aborting.
- Persist per action: for keys store `PhysicalKeycode` (layout-independent); for gamepad `ButtonIndex` or axis + sign. Rebuild events on load.
- Detect conflicts (same event on two actions in the same context) and ask.
- Keep the defaults from `project.godot` to offer "reset".

## 4. Pause
```csharp
GetTree().Paused = true;                        // pauses nodes with ProcessMode = Inherit/Pausable
pauseMenu.ProcessMode = ProcessModeEnum.Always; // the menu keeps working
```
Pause on `NotificationApplicationFocusOut` if the setting is on. Never pause during save writes.

## 5. Autosave
Save on safe moments (checkpoint, level end, menu open), not on a blind timer during combat. Write to a temp file and rename to avoid corrupt saves. Show an indicator; never block input.

## 6. Audit template
```
| # | Issue | Impact (high/med/low) | Effort (S/M/L) | Owner agent | Fix |
|---|---|---|---|---|---|
| 1 | No pause during gameplay | high | S | qol-designer + ui-designer | Pause menu on ui_cancel, tree paused |
```
Impact = how many players hit it × how bad it is. Evidence: screenshot or report path per row.

## 7. Verifying QoL
- Logic (settings load/save/apply, remap, conflicts): unit tests.
- Pause: `gft-run -i "wait:30,ui_cancel:1,wait:60" -w "Player:global_position"` → position stops changing after the pause frame.
- Persistence: run twice; the second run reads the value written by the first (`user://` persists between runs of the same project).
