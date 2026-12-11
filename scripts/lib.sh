# shellcheck shell=bash
# Godot Forge — funciones comunes. Se carga con: source "$GF_HOME/scripts/lib.sh"
# Resuelve rutas del proyecto actual sin depender de dónde esté instalado el plugin.

set -o pipefail

gf_die()  { echo "[godot-forge] ERROR: $*" >&2; exit 1; }
gf_info() { echo "[godot-forge] $*" >&2; }

# Raíz del repo: git si existe, si no el directorio actual.
gf_repo_root() {
  if [[ -n "${CLAUDE_PROJECT_DIR:-}" && -d "${CLAUDE_PROJECT_DIR}" ]]; then
    echo "$CLAUDE_PROJECT_DIR"; return
  fi
  git rev-parse --show-toplevel 2>/dev/null || pwd
}

# Busca project.godot: primero hacia arriba desde $PWD, luego hacia abajo (profundidad 3).
gf_find_project_dir() {
  local d="$PWD"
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

# Busca el ejecutable de Godot .NET.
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

# Carga config del proyecto y rellena valores por defecto.
# Exporta: GF_REPO, GF_CONFIG, GF_OUT, GODOT_PROJECT_DIR, GODOT_CSPROJ, GODOT_BIN, GF_TEST_FRAMEWORK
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
    || gf_die "No encuentro project.godot. Ejecuta gf-init o define GODOT_PROJECT_DIR en .godot-forge/config.env"
}
gf_require_godot() {
  [[ -n "$GODOT_BIN" ]] \
    || gf_die "No encuentro Godot .NET. Define GODOT_BIN en .godot-forge/config.env (en Windows usa el ejecutable *_console.exe)"
}
gf_require_csproj() {
  [[ -n "$GODOT_CSPROJ" && -f "$GODOT_CSPROJ" ]] \
    || gf_die "No encuentro el .csproj. Abre el proyecto una vez en Godot (Project > Tools > C# > Create C# solution) o define GODOT_CSPROJ"
}

# Ejecuta con timeout si existe la utilidad.
gf_timeout() {
  local secs="$1"; shift
  if command -v timeout >/dev/null 2>&1; then timeout "$secs" "$@"
  elif command -v gtimeout >/dev/null 2>&1; then gtimeout "$secs" "$@"
  else "$@"; fi
}

gf_stamp() { date +%Y%m%d-%H%M%S; }
