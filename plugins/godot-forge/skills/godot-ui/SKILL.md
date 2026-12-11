---
name: godot-ui
description: Godot 4 UI with C# — Control nodes, containers, anchors, Theme resources, typography, gamepad/keyboard focus navigation, responsive layout and stretch settings, HUD patterns, localization-ready text. Use it before building or changing any menu, HUD, dialog box or settings screen.
---

# UI in Godot 4 + C#

## 1. Layout: containers, not coordinates
- Root of a screen: `Control` with **Full Rect** anchors (`SetAnchorsPreset(Control.LayoutPreset.FullRect)`), inside a `CanvasLayer` for in-game UI.
- Structure with containers: `MarginContainer` (outer padding) → `VBoxContainer`/`HBoxContainer`/`GridContainer` → widgets. `CenterContainer` to center a panel; `PanelContainer` for a styled box; `ScrollContainer` for long lists.
- Size with `SizeFlagsHorizontal/Vertical` (`Fill`, `Expand`) and `CustomMinimumSize`; never set `Position` on children of containers (they override it).
- Spacing via theme constants (`separation`, `margin_*`), not empty spacer nodes everywhere.

## 2. Stretch and resolution (project.godot)
```ini
[display]
window/size/viewport_width=1280
window/size/viewport_height=720
window/stretch/mode="canvas_items"   ; UI and 2D scale smoothly; "viewport" for pixel art
window/stretch/aspect="expand"       ; extra space shows more instead of black bars
```
Pixel art: `mode="viewport"` with integer scaling (`window/stretch/scale_mode="integer"`, verify availability in the installed version). Test 16:9, 16:10 and a narrow window with screenshots.

## 3. Theme
- One project Theme (`res://ui/theme.tres`) set in `gui/theme/custom` or on the root Control; it cascades to children.
- Define fonts and sizes there (`default_font`, `default_font_size`), StyleBoxes for `Button` states (normal, hover, pressed, focus, disabled), and **type variations** (`HeaderLabel` based on `Label`) instead of per-node overrides.
- The **focus** StyleBox must be clearly visible: it is the gamepad cursor.

## 4. Focus navigation (keyboard/gamepad)
```csharp
public override void _Ready()
{
    _startButton.GrabFocus();                       // every screen sets initial focus
    _startButton.Pressed += OnStart;
    VisibilityChanged += () => { if (Visible) _startButton.GrabFocus(); };
}

public override void _UnhandledInput(InputEvent e)
{
    if (e.IsActionPressed("ui_cancel")) { Back(); GetViewport().SetInputAsHandled(); }
}
```
- Containers give automatic neighbors; set `FocusNeighborTop/Bottom/Left/Right` (NodePath) only where the automatic choice is wrong.
- Non-interactive controls: `FocusMode = FocusModeEnum.None`; `MouseFilter = Ignore` on decorative overlays so they do not eat clicks.
- Navigation uses the built-in `ui_up/down/left/right/accept/cancel` actions; make sure gamepad events are bound to them in the Input Map.
- Test: `gft-run -s -e 5 -i "wait:10,ui_down:1,wait:4,ui_down:1,wait:4,ui_accept:1,wait:10"` and check the focused button in each screenshot.

## 5. HUD patterns
- HUD listens to signals (or the event bus) and updates on change; never polls game state in `_Process`.
- Bind once in `_Ready`, unbind in `_ExitTree`.
- Animate changes (tween the value of a `ProgressBar`, pop a label) — small, quick, consistent.
- Keep critical info in safe margins (5% from edges) and readable at the lowest supported resolution.

## 6. Text and localization
- Never hardcode user-facing strings in C#: use keys and `Tr("MENU_START")`, or set the key as the `Text` of a Label/Button (controls auto-translate by default; verify `AutoTranslateMode` in the installed version).
- Leave ~30% extra width for translations; enable `AutowrapMode` on multi-line labels; `TextOverrunBehavior` with ellipsis on fixed-width ones.
- Fonts must cover all target scripts (glyph coverage) — add fallbacks in the Theme font.

## 7. Transitions
Fade/slide screens with a tween on `Modulate:a` or `Position` of the screen root, ~0.15–0.25 s. Disable input during the transition (`MouseFilter = Stop` on a blocker, or `SetProcessInput(false)`). Respect a reduced-motion setting if `qol-ux` defines one.

## 8. Pitfalls
- A `Control` above the game with `MouseFilter = Stop` blocks all clicks below it.
- `Visible = false` keeps a node processing; free or disable screens that are not needed.
- Changing `Text` every frame allocates strings; update only on change.
