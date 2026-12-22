#!/usr/bin/env bash
# landingpage-forge smoke test: lint, hooks, init and build with a fake npm. No network, no browser.
# Usage: bash tests/smoke-landing.sh   (exit 0 if everything passes; prints FAIL: ... for each broken check)
# Needs node. Runs on Linux, macOS (bash 3.2) and Git Bash.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN="$(cd "$HERE/../plugins/landingpage-forge" && pwd)"
TMP="$(mktemp -d 2>/dev/null || mktemp -d -t lpfsmoke)"; TMP="$(cd "$TMP" && pwd -P)"
trap 'rm -rf "$TMP"' EXIT
unset CLAUDE_PROJECT_DIR LPF_ROOT
export CLAUDE_PLUGIN_ROOT="$PLUGIN" LPF_TOOLS="$TMP/tools"
FAILS=0; PASSES=0
ok()   { PASSES=$((PASSES+1)); }
fail() { FAILS=$((FAILS+1)); echo "FAIL: $*"; }
expect_code() { [[ "$1" == "$2" ]] && ok || fail "$3: exit $2 (expected $1)"; }
expect_out()  { grep -qE -- "$1" <<<"$2" && ok || { fail "$3: /$1/ not found"; printf '%s\n' "$2" | sed 's/^/    | /' | head -n 20; }; }
expect_no()   { grep -qE -- "$1" <<<"$2" && { fail "$3: /$1/ found"; printf '%s\n' "$2" | sed 's/^/    | /' | head -n 20; } || ok; }

# --- syntax ---
for f in "$PLUGIN"/bin/* "$PLUGIN"/scripts/*.sh; do bash -n "$f" 2>/dev/null && ok || fail "bash -n $f"; done
for f in "$PLUGIN"/scripts/*.mjs; do node --check "$f" 2>/dev/null && ok || fail "node --check $f"; done

# --- init: new folder ---
mkdir -p "$TMP/site" "$TMP/fakebin"; cd "$TMP/site" || exit 1
echo "keep me" >.gitignore
OUT="$("$PLUGIN/bin/lpf-init" . --no-install 2>&1)"; expect_code 0 $? "init"
expect_out "INIT OK: Astro starter" "$OUT" "init verdict"
[[ -f src/lib/motion.ts && -f src/pages/index.astro && -d .landingpage-forge/out ]] && ok || fail "starter files missing"
G="$(cat .gitignore)"; expect_out "^keep me$" "$G" "gitignore kept"; expect_out "^node_modules/$" "$G" "gitignore extended"
echo "changed" >src/styles/global.css
OUT="$("$PLUGIN/bin/lpf-init" . 2>&1)"; expect_out "existing project" "$OUT" "second init"
[[ "$(cat src/styles/global.css)" == "changed" ]] && ok || fail "init overwrote a file"
cp "$PLUGIN/assets/starter/src/styles/global.css" src/styles/global.css

# --- check ---
OUT="$("$PLUGIN/bin/lpf-check" 2>&1)"; expect_code 0 $? "check on the starter"; expect_out "^CHECK OK" "$OUT" "starter is clean"
cat >src/pages/bad.astro <<'X'
<img src="/a.png">
<img src="/b.png" alt="">
<p>Lorem ipsum</p>
<a href="#">x</a>
<style>
  .reveal { opacity: 0; }
  .js .fine { opacity: 0; }
  @keyframes k { from { opacity: 0; } to { opacity: 1; } }
  .t { background-clip: text; min-height: 100vh; }
  /* transition: all 1s */
</style>
<script>
  // markers: true
  gsap.to('.a', { x: 1, scrollTrigger: { markers: true, scrub: true, toggleActions: 'play none none none' } });
  gsap.to('.b', { scrollTrigger: { containerAnimation: t, pin: true } });
</script>
X
OUT="$("$PLUGIN/bin/lpf-check" 2>&1)"; expect_code 1 $? "check with errors"
expect_out "bad.astro:1: ERROR \[IMG-ALT\]" "$OUT" "missing alt"; expect_no "bad.astro:2:" "$OUT" "empty alt is fine"
expect_out "bad.astro:3: ERROR \[PLACEHOLDER\]" "$OUT" "lorem"
expect_out "bad.astro:4: WARN \[DEAD-LINK\]" "$OUT" "dead link"
expect_out "bad.astro:6: WARN \[HIDDEN-DEFAULT\]" "$OUT" "hidden default"; expect_no "bad.astro:[78]:" "$OUT" "guarded rule and keyframes"
expect_out "TELL-GRADIENT-TEXT" "$OUT" "gradient text"; expect_out "100VH" "$OUT" "100vh"
expect_no "TRANSITION-ALL" "$OUT" "comments are ignored"
expect_out "bad.astro:14: ERROR \[MARKERS\]" "$OUT" "markers"; expect_no "bad.astro:13:" "$OUT" "commented markers"
expect_out "SCRUB-TOGGLE" "$OUT" "scrub and toggleActions"; expect_out "ERROR \[CONTAINER-PIN\]" "$OUT" "container pin"
expect_out "^CHECK: [0-9]+ errors, [0-9]+ warnings$" "$OUT" "verdict line"
mkdir -p "$TMP/plain/src"; echo "gsap.to('a', { scrollTrigger: {} });" >"$TMP/plain/src/a.js"; echo '{}' >"$TMP/plain/package.json"
OUT="$(cd "$TMP/plain" && "$PLUGIN/bin/lpf-check" 2>&1)"
expect_out "\[REGISTER\]" "$OUT" "missing registerPlugin"; expect_out "\[REDUCED-MOTION\]" "$OUT" "missing reduced motion"

# --- hooks ---
hook() { printf '{"tool_input":{"file_path":"%s"}}' "$1" | bash "$PLUGIN/scripts/hook-post-edit.sh" 2>&1; }
OUT="$(hook "$TMP/site/src/pages/bad.astro")"; expect_code 2 $? "hook blocks on errors"; expect_out "IMG-ALT" "$OUT" "hook output"
OUT="$(hook "$TMP/site/src/pages/index.astro")"; expect_code 0 $? "hook on a clean file"; expect_no "." "$OUT" "hook silent when clean"
OUT="$(cd "$TMP/plain" && hook "$TMP/plain/src/a.js")"; expect_code 0 $? "hook outside a landing"; expect_no "." "$OUT" "hook silent outside"
OUT="$(bash "$PLUGIN/scripts/hook-session-start.sh" 2>&1)"; expect_code 0 $? "session hook"; expect_out "Landing page project" "$OUT" "session context"
OUT="$(cd "$TMP/plain" && bash "$PLUGIN/scripts/hook-session-start.sh" 2>&1)"; expect_no "." "$OUT" "session hook silent outside"

# --- build with a fake npm ---
cat >"$TMP/fakebin/npm" <<'X'
#!/usr/bin/env bash
if [[ -n "${FAKE_FAIL:-}" ]]; then printf '\033[31mError: Cannot find module x\033[0m\n'; exit 1; fi
echo "built"
X
chmod +x "$TMP/fakebin/npm"; PATH="$TMP/fakebin:$PATH"
OUT="$("$PLUGIN/bin/lpf-build" 2>&1)"; expect_code 1 $? "build without node_modules"; expect_out "dependencies not installed" "$OUT" "missing dependencies"
mkdir node_modules
OUT="$(cd src && "$PLUGIN/bin/lpf-build" 2>&1)"; expect_code 0 $? "build"; expect_out "^BUILD OK" "$OUT" "build verdict"
OUT="$(FAKE_FAIL=1 "$PLUGIN/bin/lpf-build" 2>&1)"; expect_code 1 $? "failed build"; expect_out "^Error: Cannot find module x$" "$OUT" "build error without colors"

echo "smoke-landing: $PASSES passed, $FAILS failed"
[[ $FAILS -eq 0 ]]
