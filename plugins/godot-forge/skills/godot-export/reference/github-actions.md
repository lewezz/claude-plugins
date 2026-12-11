# GitHub Actions example (Linux runner)

Starting point, not a drop-in: **verify** action versions, the Godot download URLs and file names for your exact version (release assets on `github.com/godotengine/godot-builds`), and the templates folder for that version. Adjust `GODOT_VERSION`, `PROJECT` and preset names.

```yaml
name: build
on: [push, pull_request]

env:
  GODOT_VERSION: "4.4.1"          # must match the project's Godot.NET.Sdk version
  PROJECT: game                   # folder with project.godot

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - uses: actions/setup-dotnet@v4
        with:
          dotnet-version: "8.0.x"  # match TargetFramework

      - name: Cache Godot and templates
        uses: actions/cache@v4
        with:
          path: |
            ~/godot
            ~/.local/share/godot/export_templates
          key: godot-${{ env.GODOT_VERSION }}-mono

      - name: Install Godot .NET + export templates
        run: |
          set -euo pipefail
          V="$GODOT_VERSION"
          if [ ! -x ~/godot/godot ]; then
            mkdir -p ~/godot && cd ~/godot
            curl -fsSLO "https://github.com/godotengine/godot-builds/releases/download/${V}-stable/Godot_v${V}-stable_mono_linux_x86_64.zip"
            unzip -q "Godot_v${V}-stable_mono_linux_x86_64.zip"
            ln -sf "$PWD/Godot_v${V}-stable_mono_linux_x86_64/Godot_v${V}-stable_mono_linux.x86_64" godot
          fi
          T=~/.local/share/godot/export_templates/${V}.stable.mono
          if [ ! -d "$T" ]; then
            curl -fsSLO "https://github.com/godotengine/godot-builds/releases/download/${V}-stable/Godot_v${V}-stable_mono_export_templates.tpz"
            mkdir -p "$T" && unzip -q "Godot_v${V}-stable_mono_export_templates.tpz" -d /tmp/tpl && mv /tmp/tpl/templates/* "$T/"
          fi
          echo "GODOT_BIN=$HOME/godot/godot" >> "$GITHUB_ENV"

      - name: Install godot-forge tools
        run: |
          # The gft-* tools need their plugin folder (bin/ + scripts/ + assets/ + skills/game-design/templates/).
          # Clone the plugin repo (or vendor plugins/godot-forge/ under tools/) and put its bin/ on PATH.
          git clone --depth 1 https://github.com/<owner>/claude-plugins.git /tmp/claude-plugins
          echo "/tmp/claude-plugins/plugins/godot-forge/bin" >> "$GITHUB_PATH"

      - name: Import, build, test
        run: gft-import && gft-build && gft-test

      - name: Export
        run: |
          mkdir -p build/linux
          "$GODOT_BIN" --headless --path "$PROJECT" --export-release "Linux" "$PWD/build/linux/game.x86_64"
          test -f build/linux/game.x86_64

      - uses: actions/upload-artifact@v4
        with:
          name: linux-build
          path: build/linux
```

Notes:
- Scene tests (GdUnit4 `[RequireGodotRuntime]`) run headless on Linux runners; screenshots (`gft-run -s`) need `xvfb-run` (`sudo apt-get install -y xvfb`).
- Windows/macOS exports from Linux work for desktop targets in most versions; code signing and notarization need their own runners and secrets — add them only with user approval.
- Never add a step that publishes (store upload, release creation, tag push) without the user's explicit approval.
