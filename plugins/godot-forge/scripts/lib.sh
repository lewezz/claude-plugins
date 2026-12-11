# shellcheck shell=bash
# godot-forge — shared functions. Load with: source "$GF_HOME/scripts/lib.sh"
# Resolves paths of the current project regardless of where the plugin is installed.

set -o pipefail

gf_die()  { echo "[godot-forge] ERROR: $*" >&2; exit 1; }
gf_info() { echo "[godot-forge] $*" >&2; }

# Repo root: CLAUDE_PROJECT_DIR, else git, else the current directory.
# Physical paths (pwd -P) everywhere, so symlinks (macOS /var → /private/var) do not break relative output.
gf_repo_root() {
  if [[ -n "${CLAUDE_PROJECT_DIR:-}" && -d "${CLAUDE_PROJECT_DIR}" ]]; then
    (cd "$CLAUDE_PROJECT_DIR" && pwd -P); return
  fi
  git rev-parse --show-toplevel 2>/dev/null || pwd -P
}

# Find project.godot: first upwards from $PWD, then downwards (depth 3).
gf_find_project_dir() {
  local d; d="$(pwd -P)"
  while [[ "$d" != "/" && -n "$d" ]]; do
    [[ -f "$d/project.godot" ]] && { echo "$d"; return 0; }
    d="$(dirname "$d")"
  done
  local root; root="$(gf_repo_root)"
  local found
  found="$(find "$root" -maxdepth 3 -name project.godot \
            -not -path '*/.godot/*' -not -path '*/addons/*' -not -path '*/node_modules/*' 2>/dev/null | head -n1)"
  [[ -n "$found" ]] && { dirname "$found"; return 0; }
  return 1
}

# Find the Godot .NET executable.
gf_find_godot() {
  local c
  for c in "${GODOT_BIN:-}" "${GODOT:-}" godot-mono godot4-mono godot-dotnet godot godot4; do
    [[ -z "$c" ]] && continue
    if [[ -x "$c" ]]; then echo "$c"; return 0; fi
    if command -v "$c" >/dev/null 2>&1; then command -v "$c"; return 0; fi
  done
  # macOS
  for c in /Applications/Godot_mono.app/Contents/MacOS/Godot /Applications/Godot.app/Contents/MacOS/Godot; do
    [[ -x "$c" ]] && { echo "$c"; return 0; }
  done
  return 1
}

# Load project config and fill defaults.
# Exports: GF_REPO, GF_CONFIG, GF_OUT, GODOT_PROJECT_DIR, GODOT_CSPROJ, GODOT_BIN, GF_TEST_FRAMEWORK
gf_load() {
  GF_REPO="$(gf_repo_root)"
  GF_CONFIG="$GF_REPO/.godot-forge/config.env"
  # shellcheck disable=SC1090
  [[ -f "$GF_CONFIG" ]] && source "$GF_CONFIG"

  if [[ -z "${GODOT_PROJECT_DIR:-}" ]]; then
    GODOT_PROJECT_DIR="$(gf_find_project_dir)" || GODOT_PROJECT_DIR=""
  elif [[ "$GODOT_PROJECT_DIR" != /* && ! "$GODOT_PROJECT_DIR" =~ ^[A-Za-z]: ]]; then
    GODOT_PROJECT_DIR="$GF_REPO/$GODOT_PROJECT_DIR"
  fi

  if [[ -z "${GODOT_CSPROJ:-}" && -n "$GODOT_PROJECT_DIR" ]]; then
    GODOT_CSPROJ="$(find "$GODOT_PROJECT_DIR" -maxdepth 1 -name '*.csproj' 2>/dev/null | head -n1)"
  elif [[ -n "${GODOT_CSPROJ:-}" && "$GODOT_CSPROJ" != /* && ! "$GODOT_CSPROJ" =~ ^[A-Za-z]: ]]; then
    GODOT_CSPROJ="$GF_REPO/$GODOT_CSPROJ"
  fi

  if [[ -z "${GODOT_BIN:-}" || ! -x "${GODOT_BIN}" ]]; then
    GODOT_BIN="$(gf_find_godot)" || GODOT_BIN=""
  fi

  GF_OUT="${GF_OUT:-$GF_REPO/.godot-forge/out}"
  GF_TEST_FRAMEWORK="${GF_TEST_FRAMEWORK:-auto}"
  export GF_REPO GF_CONFIG GF_OUT GODOT_PROJECT_DIR GODOT_CSPROJ GODOT_BIN GF_TEST_FRAMEWORK
}

gf_require_project() {
  [[ -n "$GODOT_PROJECT_DIR" && -f "$GODOT_PROJECT_DIR/project.godot" ]] \
    || gf_die "project.godot not found. Run gft-init or set GODOT_PROJECT_DIR in .godot-forge/config.env"
}
gf_require_godot() {
  [[ -n "$GODOT_BIN" ]] \
    || gf_die "Godot .NET not found. Set GODOT_BIN in .godot-forge/config.env (on Windows use the *_console.exe)"
}
gf_require_csproj() {
  [[ -n "$GODOT_CSPROJ" && -f "$GODOT_CSPROJ" ]] \
    || gf_die ".csproj not found. Open the project once in Godot (Project > Tools > C# > Create C# solution) or set GODOT_CSPROJ"
}

# Run with a time limit. Exit 124 on timeout (like coreutils timeout).
# Pure-bash fallback for older macOS without timeout/gtimeout.
gf_timeout() {
  local secs="$1"; shift
  if command -v timeout >/dev/null 2>&1; then timeout "$secs" "$@"; return; fi
  if command -v gtimeout >/dev/null 2>&1; then gtimeout "$secs" "$@"; return; fi
  local flag rc pid watcher
  flag="$(mktemp 2>/dev/null || mktemp -t gftmo)"; rm -f "$flag"
  "$@" & pid=$!
  ( sleep "$secs"; kill -0 "$pid" 2>/dev/null && { : >"$flag"; kill -TERM "$pid" 2>/dev/null; sleep 5; kill -KILL "$pid" 2>/dev/null; } ) 2>/dev/null &
  watcher=$!
  wait "$pid" 2>/dev/null; rc=$?
  kill "$watcher" 2>/dev/null; wait "$watcher" 2>/dev/null
  if [[ -f "$flag" ]]; then rm -f "$flag"; return 124; fi
  return "$rc"
}

gf_stamp() { date +%Y%m%d-%H%M%S; }

# Make absolute repo paths relative (stdin → stdout).
gf_rel() { sed "s|$GF_REPO/||g"; }

# Repo-relative form of one path, resolving symlinks in its directory.
gf_relpath() {
  local p="$1" d
  if [[ "$p" != "$GF_REPO/"* ]]; then
    d="$(cd "$(dirname "$p")" 2>/dev/null && pwd -P)" && p="$d/$(basename "$p")"
  fi
  echo "${p#$GF_REPO/}"
}
