#!/usr/bin/env bash
# SessionStart hook: brief context when the folder is an initialized landing page project.
LPF_HOME="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
source "$LPF_HOME/scripts/lib.sh"
lpf_load
[[ -d "$LPF_ROOT/.landingpage-forge" ]] || exit 0
echo "[landingpage-forge] Landing page project."
P="$(command -v lpf-shot 2>/dev/null)"
if [[ -z "$P" || ! "$P" -ef "$LPF_HOME/bin/lpf-shot" ]]; then
  echo "WARNING: lpf-shot on PATH is ${P:-missing}, not this plugin's. Run the tools as: export PATH=\"$LPF_HOME/bin:\$PATH\"; lpf-..."
fi
echo "Tools on PATH: lpf-check (lint), lpf-build, lpf-shot (scroll sheets, --film motion strips), lpf-audit (errors, a11y, overflow, fps)."
echo "New page: landingpage-forge:landing workflow. Existing page to push further: landingpage-forge:elevate. Concept: docs/concept.md."
exit 0
