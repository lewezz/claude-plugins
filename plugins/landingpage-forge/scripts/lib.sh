# shellcheck shell=bash
# landingpage-forge — shared functions. Load with: source "$LPF_HOME/scripts/lib.sh"
set -o pipefail

lpf_die()  { echo "[landingpage-forge] ERROR: $*" >&2; exit 1; }
lpf_info() { echo "[landingpage-forge] $*" >&2; }

# Site root: nearest folder upwards holding .landingpage-forge/, else nearest package.json, else $PWD.
lpf_root() {
  local d start; start="$(pwd -P)"
  d="$start"
  while [[ "$d" != "/" && -n "$d" ]]; do
    [[ -d "$d/.landingpage-forge" ]] && { echo "$d"; return; }
    [[ "$d" == "$(dirname "$d")" ]] && break
    d="$(dirname "$d")"
  done
  if [[ -n "${CLAUDE_PROJECT_DIR:-}" && -d "${CLAUDE_PROJECT_DIR}/.landingpage-forge" ]]; then
    (cd "$CLAUDE_PROJECT_DIR" && pwd -P); return
  fi
  d="$start"
  while [[ "$d" != "/" && -n "$d" ]]; do
    [[ -f "$d/package.json" ]] && { echo "$d"; return; }
    [[ "$d" == "$(dirname "$d")" ]] && break
    d="$(dirname "$d")"
  done
  echo "$start"
}

lpf_load() {
  LPF_ROOT="${LPF_ROOT:-$(lpf_root)}"
  LPF_OUT="$LPF_ROOT/.landingpage-forge/out"
  export LPF_ROOT LPF_OUT
}

lpf_require_node() {
  command -v node >/dev/null 2>&1 || lpf_die "node is not on PATH (Node 20+ required; Astro needs 22+)"
}

# Package manager from the lockfile.
lpf_pm() {
  local d="$LPF_ROOT"
  if [[ -f "$d/pnpm-lock.yaml" ]]; then echo pnpm
  elif [[ -f "$d/bun.lock" || -f "$d/bun.lockb" ]]; then echo bun
  elif [[ -f "$d/yarn.lock" ]]; then echo yarn
  else echo npm; fi
}

# playwright-core and axe-core live in a per-user cache, never in the site's dependencies.
LPF_TOOLS="${LPF_TOOLS:-$HOME/.cache/landingpage-forge}"
export LPF_TOOLS
lpf_require_browser_tools() {
  lpf_require_node
  [[ -d "$LPF_TOOLS/node_modules/playwright-core" && -d "$LPF_TOOLS/node_modules/axe-core" ]] && return 0
  lpf_info "first use: installing playwright-core and axe-core in $LPF_TOOLS"
  mkdir -p "$LPF_TOOLS" || lpf_die "cannot create $LPF_TOOLS"
  [[ -f "$LPF_TOOLS/package.json" ]] || echo '{"private":true}' >"$LPF_TOOLS/package.json"
  (cd "$LPF_TOOLS" && npm install --silent --no-audit --no-fund playwright-core@1.66 axe-core@4 >&2) \
    || lpf_die "could not install playwright-core (offline?). Retry with network access"
}
