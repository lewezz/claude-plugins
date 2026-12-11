---
name: godot-export
description: Exporting Godot 4 C# games — export_presets.cfg, headless export (--export-release/--export-debug), export templates, .NET specifics, versioning, and a simple CI pipeline (build + gft-test + export). Use it when setting up builds, export presets, CI or release versioning.
---

# Export and release in Godot 4 + C#

**Never publish, upload, sign or notarize without explicit user approval.** Prepare commands and stop.

## 1. Prerequisites (check, do not guess)
- Godot .NET editor binary (`gft-init --check` shows the version).
- **Export templates for that exact version** (`<version>.mono`), installed via the editor (Editor → Manage Export Templates) or extracted to the templates folder (verify path for the installed version):
  - Linux: `~/.local/share/godot/export_templates/<version>.mono/`
  - macOS: `~/Library/Application Support/Godot/export_templates/<version>.mono/`
  - Windows: `%APPDATA%\Godot\export_templates\<version>.mono\`
- .NET SDK matching the project's `TargetFramework`.
- Platform-specific: Android SDK/JDK, Xcode for iOS/macOS signing, etc.

C# platform support differs from GDScript (web export with C# has historically been unsupported; mobile is supported on recent versions). **Verify in the installed version's docs before promising a platform.**

## 2. Presets
- `export_presets.cfg` in the project root, one `[preset.N]` per target with `name`, `platform`, `export_path`, filters, and `[preset.N.options]`. Create presets in the editor when possible; editing by hand is fine for small, known changes.
- Keep secrets out: signing passwords, keystores and identities come from environment variables or a local untracked file; document the variable names in the README.
- Exclude dev-only content with export filters (e.g. `tests/*`). The godot-forge bridge removes itself in release builds, so it can stay.

## 3. Headless export
```bash
"$GODOT_BIN" --headless --path <project> --export-release "Windows Desktop" ../build/windows/game.exe
"$GODOT_BIN" --headless --path <project> --export-debug   "Linux"           ../build/linux/game.x86_64
"$GODOT_BIN" --headless --path <project> --export-pack    "Linux"           ../build/game.pck
```
- The preset name must match `export_presets.cfg` exactly. The output folder must exist.
- For C# projects, export builds the assemblies itself; run `gft-build` first anyway to fail fast with readable errors.
- Run `gft-import` before exporting on a clean checkout (fresh CI has no `.godot/` import cache).
- Check the exit code **and** the log for `ERROR:` lines; verify the output files exist.

## 4. Versioning
- Single source: `application/config/version="1.2.0"` in `project.godot`. Read it at runtime with `ProjectSettings.GetSetting("application/config/version")` and show it in the main menu/crash reports.
- Platform version fields in presets (Windows file version, Android version code) are set from the same value by the build script.
- Tag releases `vX.Y.Z` only when the user approves.

## 5. Build script (portable bash)
```bash
#!/usr/bin/env bash
set -euo pipefail
VERSION="$(sed -nE 's/^config\/version="([^"]+)"/\1/p' game/project.godot)"
OUT="build/$VERSION"; mkdir -p "$OUT/linux" "$OUT/windows"
gft-import && gft-build && gft-test
"$GODOT_BIN" --headless --path game --export-release "Linux" "$PWD/$OUT/linux/game.x86_64"
"$GODOT_BIN" --headless --path game --export-release "Windows Desktop" "$PWD/$OUT/windows/game.exe"
ls -la "$OUT"/*
```
Smoke-test a desktop export: run it with `--headless --quit-after 120` and check the exit code and log.

## 6. CI
Pipeline: checkout → install .NET SDK → install Godot .NET + matching export templates (cache them) → `gft-import` → `gft-build` → `gft-test` → export → upload artifacts (internal CI artifacts only; publishing to stores is a separate, approved step).
Example for GitHub Actions: [reference/github-actions.md](reference/github-actions.md).
