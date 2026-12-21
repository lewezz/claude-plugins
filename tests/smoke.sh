#!/usr/bin/env bash
# godot-forge smoke test with a fake project and fake godot/dotnet binaries.
# Usage: bash tests/smoke.sh        (exit 0 if everything passes; prints FAIL: ... for each broken check)
# Needs no real Godot or dotnet. Runs on Linux, macOS (bash 3.2) and Git Bash.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN="$(cd "$HERE/../plugins/godot-forge" && pwd)"
TMP="$(mktemp -d 2>/dev/null || mktemp -d -t gfsmoke)"
trap 'rm -rf "$TMP"' EXIT
FAILS=0; PASSES=0

ok()   { PASSES=$((PASSES+1)); }
fail() { FAILS=$((FAILS+1)); echo "FAIL: $*"; }
# expect_code <expected> <actual> <description>
expect_code() { [[ "$1" == "$2" ]] && ok || fail "$3: exit $2 (expected $1)"; }
# expect_out <ERE> <text> <description>
expect_out()  { grep -qE -- "$1" <<<"$2" && ok || { fail "$3: /$1/ not found"; printf '%s\n' "$2" | sed 's/^/    | /' | head -n 20; }; }
expect_no()   { grep -qE -- "$1" <<<"$2" && { fail "$3: /$1/ found"; printf '%s\n' "$2" | sed 's/^/    | /' | head -n 20; } || ok; }

# --- 0. syntax ---
for f in "$PLUGIN"/bin/* "$PLUGIN"/scripts/*.sh; do
  bash -n "$f" 2>/dev/null && ok || fail "bash -n $f"
done

# --- 1. fake binaries ---
FAKEBIN="$TMP/fakebin"; mkdir -p "$FAKEBIN"
cat >"$FAKEBIN/godot-mono" <<'EOF'
#!/usr/bin/env bash
if [[ " $* " == *" --version "* ]]; then echo "4.3.stable.mono.official.fake"; exit 0; fi
echo "Godot Engine v4.3.stable.mono.official.fake"
if [[ " $* " == *" --import "* ]]; then
  echo "[ DONE ] first_scan_filesystem"
  [[ -n "${FAKE_IMPORT_ERROR:-}" ]] && { echo "ERROR: Error importing 'res://broken.png'."; echo "   at: _reimport_file (editor_file_system.cpp:1)"; }
  exit 0
fi
echo "ARGS: $*"
report=""
for a in "$@"; do case "$a" in --gf-report=*) report="${a#--gf-report=}";; esac; done
echo "[GF] bridge active: {}"
[[ -n "$report" ]] && { echo '{"frames":10}' >"$report"; echo "[GF] report: $report"; }
[[ -n "${FAKE_GODOT_ERROR:-}" ]] && echo "ERROR: something failed in the scene"
echo "[GF] DONE frames=10"
exit 0
EOF
cat >"$FAKEBIN/dotnet" <<'EOF'
#!/usr/bin/env bash
case "$1" in
  --version) echo "8.0.100-fake"; exit 0 ;;
  build)
    if grep -rqs 'BREAK_BUILD' "$(dirname "$2")"; then
      echo "$(dirname "$2")/Player.cs(3,5): error CS1002: ; expected [$2]"
      echo "$(dirname "$2")/Player.cs(3,5): error CS1002: ; expected [$2]"
      exit 1
    fi
    echo "Build succeeded."; exit 0 ;;
esac
exit 0
EOF
chmod +x "$FAKEBIN"/*
export PATH="$FAKEBIN:$PLUGIN/bin:$PATH"
unset GODOT_BIN GODOT CLAUDE_PROJECT_DIR GODOT_PROJECT_DIR GODOT_CSPROJ GF_TEST_FRAMEWORK GF_TEST_CMD

# --- 2. fake project ---
REPO="$TMP/game-repo"; G="$REPO/game"
mkdir -p "$G/scenes"
( cd "$REPO" && git init -q . )
cat >"$G/project.godot" <<'EOF'
config_version=5

[application]

config/name="Fake Game"
run/main_scene="res://scenes/main.tscn"
EOF
cat >"$G/FakeGame.csproj" <<'EOF'
<Project Sdk="Godot.NET.Sdk/4.3.0">
  <PropertyGroup><TargetFramework>net8.0</TargetFramework></PropertyGroup>
</Project>
EOF
cat >"$G/Good.cs" <<'EOF'
using Godot;
public partial class Good : CharacterBody2D
{
    [Signal] public delegate void DiedEventHandler();
    public override void _PhysicsProcess(double delta)
    {
        Velocity = new Vector2(Velocity.X, 0);
        MoveAndSlide();
    }
}
EOF
cat >"$G/scenes/main.tscn" <<'EOF'
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://Good.cs" id="1_a"]

[node name="Main" type="Node2D"]
script = ExtResource("1_a")
EOF
export GODOT_BIN="$FAKEBIN/godot-mono"
cd "$REPO" || exit 1

# --- 3. gft-init ---
OUT="$(gft-init --check 2>&1)"; expect_code 0 $? "gft-init --check"
expect_out 'game/project.godot' "$OUT" "gft-init --check finds project.godot"
expect_out '^csproj: +game/FakeGame\.csproj' "$OUT" "gft-init --check shows a relative csproj path"
expect_out 'SDK=Godot.NET.Sdk/4.3.0' "$OUT" "gft-init --check reads the SDK"
[[ ! -d "$REPO/.godot-forge" ]] && ok || fail "gft-init --check must not create anything"

OUT="$(gft-init 2>&1)"; expect_code 0 $? "gft-init"
[[ -f "$REPO/.godot-forge/config.env" ]] && ok || fail "gft-init creates config.env"
[[ -f "$G/addons/godot_forge/godot_forge_bridge.gd" ]] && ok || fail "gft-init copies the bridge"
expect_out 'GodotForgeBridge=' "$(cat "$G/project.godot")" "gft-init registers the autoload"
[[ -f "$G/.runsettings" ]] && ok || fail "gft-init creates .runsettings"
expect_out '<GODOT_BIN>.*godot-mono</GODOT_BIN>' "$(cat "$G/.runsettings" 2>/dev/null)" ".runsettings carries GODOT_BIN"
expect_out '^\.godot-forge/out/$' "$(cat "$REPO/.gitignore")" "gft-init updates .gitignore"
gft-init >/dev/null 2>&1
[[ "$(grep -c godot_forge_bridge "$G/project.godot")" == 1 ]] && ok || fail "gft-init is idempotent (duplicate autoload)"
[[ "$(grep -c '^\[autoload\]' "$G/project.godot")" == 1 ]] && ok || fail "gft-init is idempotent (duplicate [autoload])"

# --- 4. gft-check ---
OUT="$(gft-check 2>&1)"; expect_code 0 $? "gft-check on a clean project"
expect_out '^CHECK OK' "$OUT" "clean gft-check prints CHECK OK"

cat >"$G/Player.cs" <<'EOF'
using Godot;
public class Player : KinematicBody2D
{
    [Signal] public delegate void Died();
    public override void _PhysicsProcess(float delta)
    {
        var p = Position.x;
        MoveAndSlide(velocity);
        var e = scene.Instance();
        GetTree().ChangeScene("res://x.tscn");
        EmitSignal("Died");
    }
}
EOF
cat >"$G/scenes/bad.tscn" <<'EOF'
[gd_scene load_steps=2 format=3]

[ext_resource type="Script" path="res://Missing.cs" id="1_x"]

[node name="A" type="Node2D"]
script = ExtResource("9_z")

[node name="B" type="Node2D"]
EOF
OUT="$(gft-check 2>&1)"; expect_code 1 $? "gft-check with errors"
expect_out '^CHECK: [0-9]+ errors' "$OUT" "gft-check verdict"
for code in GD3-API NO-PARTIAL SIGNAL-NAME SIGNAL-STR TSCN-MISSING TSCN-ID TSCN-ROOT; do
  expect_out "\[$code\]" "$OUT" "gft-check detects $code"
done
expect_out '^game/Player\.cs:2: ERROR' "$OUT" "gft-check uses repo-relative paths"
expect_no "$TMP" "$OUT" "gft-check prints no absolute paths"
expect_no 'Good\.cs' "$OUT" "gft-check has no false positives in Good.cs"

OUT="$(gft-check "$G/Good.cs" 2>&1)"; expect_code 0 $? "gft-check on one clean file"

# --- 5. gft-build ---
OUT="$(gft-build 2>&1)"; expect_code 0 $? "gft-build OK"
expect_out '^BUILD OK' "$OUT" "gft-build OK verdict"
echo '// BREAK_BUILD' >>"$G/Good.cs"
OUT="$(gft-build 2>&1)"; expect_code 1 $? "gft-build with an error"
expect_out '^BUILD FAILED \(1 errors' "$OUT" "gft-build deduplicates errors"
expect_out '^game/Player\.cs\(3,5\): error CS1002' "$OUT" "gft-build relative paths"
sed -i.bak '/BREAK_BUILD/d' "$G/Good.cs" && rm -f "$G/Good.cs.bak"

# --- 6. gft-run ---
OUT="$(gft-run --no-build -f 10 2>&1)"; expect_code 0 $? "gft-run --no-build"
expect_out '^RUN <main scene>' "$OUT" "gft-run verdict"
expect_out 'No errors or warnings' "$OUT" "gft-run reports no problems"
expect_out '^\[GF\] report: \.godot-forge/out/' "$OUT" "gft-run shows the report path, relative"
RUN_DIR="$(ls -d "$REPO"/.godot-forge/out/run-* 2>/dev/null | tail -n1)"
[[ -f "$RUN_DIR/report.json" && -f "$RUN_DIR/log.txt" ]] && ok || fail "gft-run writes report.json and log.txt"
expect_out "ARGS: .*--fixed-fps 60 " "$(cat "$RUN_DIR/log.txt" 2>/dev/null)" "gft-run passes --fixed-fps 60"
OUT="$(gft-run --no-build -f 10 -S 5 res://scenes/main.tscn -- --game-wave=3 --game-god 2>&1)"; expect_code 0 $? "gft-run --sheet with game args"
RUN_DIR2="$(ls -td "$REPO"/.godot-forge/out/run-* | head -n1)"
LOG2="$(cat "$RUN_DIR2/log.txt" 2>/dev/null)"
expect_out 'ARGS: .*--resolution 1280x720' "$LOG2" "gft-run -S opens a window at the default resolution"
expect_no 'ARGS: .*--headless' "$LOG2" "gft-run -S is not headless"
expect_out 'ARGS: .*--gf-sheet=.*sheet\.png --gf-sheet-every=5' "$LOG2" "gft-run -S passes the sheet args"
expect_out 'ARGS: .*--gf-sheet-every=5 --game-wave=3 --game-god' "$LOG2" "gft-run passes game args after --"
OUT="$(FAKE_GODOT_ERROR=1 gft-run --no-build res://scenes/main.tscn 2>&1)"; expect_code 2 $? "gft-run with ERROR in the log"
expect_out 'something failed' "$OUT" "gft-run shows log errors"
NRUNS="$(ls -d "$REPO"/.godot-forge/out/run-* | wc -l | tr -d ' ')"
[[ "$NRUNS" == 3 ]] && ok || fail "three quick gft-run calls get separate folders (found $NRUNS)"

# --- 7. gft-import ---
OUT="$(gft-import 2>&1)"; expect_code 0 $? "gft-import OK"
expect_out '^IMPORT OK \(0 warnings, mode --import\)' "$OUT" "gft-import verdict"
OUT="$(FAKE_IMPORT_ERROR=1 gft-import 2>&1)"; expect_code 1 $? "gft-import with an error"
expect_out '^IMPORT FAILED \(1 errors' "$OUT" "gft-import failure verdict"
expect_out "Error importing 'res://broken.png'" "$OUT" "gft-import lists the failed file"
printf '[remap]\n\nimporter="texture"\nvalid=false\n' >"$G/old.png.import"
OUT="$(gft-import 2>&1)"; expect_code 1 $? "gft-import with a stale valid=false import"
expect_out 'Invalid import \(valid=false\): res://old\.png' "$OUT" "gft-import reports valid=false assets"
rm -f "$G/old.png.import"

# --- 8. gft-test without a framework ---
OUT="$(gft-test 2>&1)"; expect_code 3 $? "gft-test without tests"
expect_out '^NO TESTS CONFIGURED' "$OUT" "gft-test verdict without tests"

# --- 9. hooks ---
H="$PLUGIN/scripts"
OUT="$(CLAUDE_PLUGIN_ROOT="$PLUGIN" bash "$H/hook-session-start.sh" </dev/null 2>&1)"; expect_code 0 $? "SessionStart in a project"
expect_out 'Fake Game' "$OUT" "SessionStart detects the name"
expect_out 'gft-import' "$OUT" "SessionStart lists the tools"
expect_no 'WARNING: gft-run on PATH' "$OUT" "SessionStart: no PATH warning when this plugin's tools are first"
OUT="$(PATH="$FAKEBIN:/usr/bin:/bin" CLAUDE_PLUGIN_ROOT="$PLUGIN" bash "$H/hook-session-start.sh" </dev/null 2>&1)"
expect_out 'WARNING: gft-run on PATH is missing' "$OUT" "SessionStart warns when the tools are not on PATH"

OUT="$(printf '{"tool_name":"Edit","tool_input":{"file_path":"%s"}}' "$G/Player.cs" \
       | CLAUDE_PLUGIN_ROOT="$PLUGIN" bash "$H/hook-post-edit.sh" 2>&1)"; expect_code 2 $? "PostToolUse with errors exits 2"
expect_out 'KinematicBody' "$OUT" "PostToolUse shows the linter error"
expect_out '^\[godot-forge\] Problems after editing game/Player\.cs' "$OUT" "PostToolUse feedback header"
rm -f "$G/Player.cs" "$G/scenes/bad.tscn"

OUT="$(printf '{"tool_name":"Edit","tool_input":{"file_path":"%s"}}' "$G/Good.cs" \
       | CLAUDE_PLUGIN_ROOT="$PLUGIN" bash "$H/hook-post-edit.sh" 2>&1)"; expect_code 0 $? "PostToolUse on a clean file"
OUT="$(printf '{"tool_name":"Write","tool_input":{"file_path":"%s"}}' "$REPO/README.md" \
       | CLAUDE_PLUGIN_ROOT="$PLUGIN" bash "$H/hook-post-edit.sh" 2>&1)"; expect_code 0 $? "PostToolUse ignores .md"

# Build errors: block only when they are in the edited file (the fake dotnet reports them in Player.cs)
printf 'public partial class Player\n{\n    // BREAK_BUILD\n}\n' >"$G/Player.cs"
OUT="$(printf '{"tool_name":"Write","tool_input":{"file_path":"%s"}}' "$G/Good.cs" \
       | CLAUDE_PLUGIN_ROOT="$PLUGIN" bash "$H/hook-post-edit.sh" 2>&1)"; expect_code 0 $? "PostToolUse does not block on errors in other files"
expect_out 'Build fails in other files' "$OUT" "PostToolUse reports errors in other files"
OUT="$(printf '{"tool_name":"Write","tool_input":{"file_path":"%s"}}' "$G/Player.cs" \
       | CLAUDE_PLUGIN_ROOT="$PLUGIN" bash "$H/hook-post-edit.sh" 2>&1)"; expect_code 2 $? "PostToolUse blocks on build errors in the edited file"
expect_out 'Player\.cs\(3,5\): error CS1002' "$OUT" "PostToolUse shows the build error"
rm -f "$G/Player.cs"

# Outside a Godot project: do nothing
NOGODOT="$TMP/other"; mkdir -p "$NOGODOT"; echo 'class A {}' >"$NOGODOT/A.cs"
OUT="$(cd "$NOGODOT" && CLAUDE_PLUGIN_ROOT="$PLUGIN" CLAUDE_PROJECT_DIR="$NOGODOT" bash "$H/hook-session-start.sh" </dev/null 2>&1)"
expect_code 0 $? "SessionStart outside Godot"; [[ -z "$OUT" ]] && ok || fail "SessionStart outside Godot must be silent: $OUT"
OUT="$(cd "$NOGODOT" && printf '{"tool_input":{"file_path":"%s"}}' "$NOGODOT/A.cs" \
       | CLAUDE_PLUGIN_ROOT="$PLUGIN" CLAUDE_PROJECT_DIR="$NOGODOT" bash "$H/hook-post-edit.sh" 2>&1)"
expect_code 0 $? "PostToolUse outside Godot"; [[ -z "$OUT" ]] && ok || fail "PostToolUse outside Godot must be silent: $OUT"

echo "== smoke: $PASSES OK, $FAILS failed =="
[[ $FAILS -eq 0 ]]
