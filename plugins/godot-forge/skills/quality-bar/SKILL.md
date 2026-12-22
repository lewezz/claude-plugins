---
name: quality-bar
description: The ship bar for a small Godot game — what "finished and good" means in content, readability, looks, feel, audio, UX and stability, with the common tells of a cheap prototype and how to check each from screenshots and runs. Use it when planning scope, at the end of every milestone, before declaring a game or feature done, and when critiquing a build.
---

# Quality bar

A player judges a game in the first 30 seconds by how it looks and responds, and keeps playing only if there is variety. Check every category; one weak category drags the whole game down.

## 1. Content and progression
- The target play time is filled with **variety**: something new every 1–2 minutes (enemy type, mechanic, upgrade, area, twist). Ten waves of one enemy are not content.
- Progression the player chooses: upgrades or unlocks with visible effect, at least 6 for a 10-minute game.
- A climax: boss, final wave, timed escape, or a level that combines the mechanics learned.
- Win and lose are both reachable and both feel like an ending (screen, stats, retry).
- Every explicit requirement of the brief is present. "Finished and bug-free" means small but complete, not a short list.

## 2. Readability (at 1280×720, from a screenshot)
- Player is found in under a second: high contrast with the ground, distinct color, outline or rim light. **Size: 2D side view ≥ 6% of screen height; top-down 3D ≥ 5% (the robot must not be a speck).**
- Enemies are distinguishable from each other by silhouette and color, not only size; threats use the warm or saturated accent.
- Interactables and pickups glow or bob; hazards look dangerous (spikes, red, pulsing).
- Attacks and dangers are telegraphed (wind-up, flash, ground marker) before they hit.
- HUD: numbers ≥ 20 px at 720p, in corners, never covering the action; key resources also shown in the world when possible.

## 3. Looks (see `art-direction`)
- A deliberate palette (5–7 colors) used consistently; background darker or desaturated, gameplay layer brightest.
- No empty voids: the background has layers (sky gradient, far shapes, mid props); the ground has variation (tones, noise, edges, decals).
- Lighting with intent: a key light plus accents; glow on emissive things; fog or vignette for depth.
- Motion everywhere: idle bob, ambient particles (dust, rain, embers), animated water or sky.
- The menu shows the game world, not a flat color.

## 4. Feel (see `game-feel`)
- Input → visible response within one frame; movement with acceleration and friction, not linear sliding.
- Every hit has hitstop or a flash plus particles plus a sound; big events get shake.
- Squash and stretch or tweened scale on jumps, spawns, pickups; UI elements tween in.
- Camera follows smoothly, leads in the movement or aim direction, and never cuts off the action.

## 5. Audio
- A sound on every player action and every game event (hit, pickup, damage, death, wave start, UI move and confirm), with pitch variation on repeated sounds.
- A music or ambience loop; separate Master / Music / SFX buses with sliders.

## 6. UX
- Menus fully usable with keyboard and gamepad (initial focus, neighbors, back with Esc/B).
- Pause anywhere in play; options persisted; restart from the end screen in one action.
- HUD and menus intact at other window sizes (`gft-run -S ... --res 1024x768`, `--res 2560x1080`): nothing clipped, overlapping or off screen.
- First 30 seconds teach the controls in the game (prompt, tutorial wave), not only in the README.

## 7. Stability (proven, not assumed)
- 0 build warnings, 0 errors or warnings in the log of a long run, no orphan-node growth.
- An autoplay bot reaches the win screen headless; an idle run reaches the lose state.
- Tests cover the rules; settings round-trip to disk.

## Tells of a cheap prototype (fix all of them)
Tiny player · flat single-color ground · empty black or solid background · default gray Godot UI · camera too far or too close · no hit feedback · silent actions · one enemy type · numbers-only progression · instant spawn/despawn without effect · text overlapping the action · menus that need a mouse · the game pausing itself in automated runs.

## How to check
1. `gft-run -S 60 -f 600 <scene> -- <debug args>` for each key moment (menu, start, busy, end); Read the sheet.
2. Score each category 1–5 and list concrete issues with the screenshot as evidence.
3. Fix the lowest category first. Repeat until every category is ≥ 4.
