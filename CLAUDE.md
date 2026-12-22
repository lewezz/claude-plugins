# claude-plugins

Personal Claude Code plugin catalog. Internal catalog name: `forge-plugins` (the validator rejects `claude-plugins` as looking official). Documentation, skills and tool messages: **English**. Agents reply to the user in the user's language.

## Layout
- `.claude-plugin/marketplace.json`: catalog; each plugin listed with `source: ./plugins/<name>`.
- `plugins/godot-forge/`: plugin for Godot 4 C# games (see its README). Install: `godot-forge@forge-plugins`.
  - `agents/`: 2 fresh-eyes subagents: `playtest-critic` (plays, reads screenshot sheets, ranks issues) and `godot-reviewer` (bug-focused review). Both read-only.
  - `skills/`: 19 knowledge skills (quality-bar, art-direction, game-design, game-feel, godot-csharp, godot-scenes, godot-patterns, godot-verify, godot-testing, godot-ui, qol-ux, godot-audio, level-design, narrative, godot-2d-art, godot-3d-art, godot-shaders-vfx, godot-performance, godot-export) and 7 workflows: `init` (`disable-model-invocation: true`, it modifies project files) and model-invocable `game`, `feature`, `polish`, `bug`, `playtest`, `qol-audit`.
  - `bin/`: `gft-*` tools (added to PATH when the plugin is enabled): gft-init, gft-check, gft-build, gft-run, gft-test, gft-import. Shared logic in `scripts/lib.sh`. New tools use the `gft-` prefix.
  - `hooks/hooks.json` + `scripts/hook-*.sh`: SessionStart (detection) and PostToolUse (gft-check + gft-build after editing .cs/.tscn/.tres; exit 2 only when the error is in the edited file) — SessionStart also warns when another godot-forge version shadows `gft-*` on PATH.
  - `assets/godot_forge_bridge.gd`: autoload that `gft-init` copies into the game project; active only with `--gf-*` args and in debug builds.
- `plugins/landingpage-forge/`: plugin for animated landing pages (Astro + GSAP + Lenis + Three.js). Install: `landingpage-forge@forge-plugins`.
  - `agents/`: `landing-critic` (looks at the page as a visitor and creative director) and `landing-reviewer` (code). Both read-only.
  - `skills/`: workflows `landing` and `elevate`; knowledge skills wow-bar, concept, landing-copy, motion, webgl, visual-assets, landing-verify, landing-ship.
  - `bin/`: `lpf-*` tools (init, check, build, shot, audit): thin bash wrappers; the logic is in `scripts/check.mjs` and `scripts/browser.mjs` (Node is always present in web projects).
  - `assets/starter/`: Astro starter copied by `lpf-init`. Keep it visually neutral: it must not suggest a look.
  - Marker folder `.landingpage-forge/`: the hooks do nothing without it.
- `tests/smoke.sh` (godot-forge) and `tests/smoke-landing.sh` (landingpage-forge): smoke tests with fake projects and binaries.

## Rules for this repo
- Portable bash: Linux, macOS (bash 3.2: no `mapfile`, no associative arrays) and Windows Git Bash. No required `jq`, `python` or `readlink -f`; timeouts via `gf_timeout`. LF line endings (`.gitattributes`).
- Hooks must do nothing (fast exit 0) outside a Godot project.
- All `gft-*` output is for an LLM: short, repo-relative paths, verdict first (`BUILD OK`, `CHECK: N errors`…). Keep the markers stable.
- Unchanged names: env vars `GF_*`/`GODOT_*`, bridge args `--gf-*`, `GodotForgeBridge`, the `.godot-forge/` folder.
- Bridge GDScript: explicit typing (no `:=` on Variant), compatible with Godot 4.2+.
- Do not invent Godot/GdUnit4 APIs. Check them against the installed version (`GodotSharp.xml` inside the Godot .NET install, or the package XML docs in `~/.nuget/packages/`); otherwise mark them "verify in the installed version" in the skill.
- Agents: one-sentence `description` saying when to use it, `skills:` preload list, `model: inherit`, a fallback line to invoke missing skills, an explicit boundary, a fixed return format, the language line, under ~50 lines. Add an agent only for fresh eyes (critique, review), never for implementation.
- Change skills from observed failures (eval logs, a game's `.godot-forge/friction.log`), not imagined ones; re-run the evaluation after significant changes.
- Workflows run subagents in the foreground only (headless `claude -p` kills background agents after 10 min).

## Verifying changes
1. `bash -n plugins/godot-forge/bin/* plugins/godot-forge/scripts/*.sh`
2. `claude plugin validate .` and `claude plugin validate ./plugins/godot-forge` (only the icon warning is allowed).
3. `bash tests/smoke.sh` (fake project + fake `godot-mono`/`dotnet`: gft-init, gft-check, gft-build, gft-run, gft-import, gft-test, both hooks via stdin JSON).
4. Real test with Godot .NET and a small project when touching `gft-run`, `gft-test`, `gft-import` or the bridge.

For `landingpage-forge`: the same steps with its paths and `bash tests/smoke-landing.sh`. When touching the starter, `browser.mjs` or a code recipe, also run it for real: `lpf-init` in a temporary folder, paste the recipe, `lpf-build`, `lpf-shot --film`, `lpf-audit`, and look at the sheets.

## Commits
- Author and committer: only `lewezz <lewislpz@protonmail.com>`. Never commit as another identity (cloud sessions: set `git config user.name/user.email` to that first).
- Never add `Co-Authored-By`, `Claude-Session`, "Generated with Claude Code" or any other attribution to commits or PRs (`.claude/settings.json` disables it too).
- Messages in English, Conventional Commits: `type(scope): subject`, imperative, ≤72 chars; `!` + `BREAKING CHANGE:` footer for breaking changes.
- Check `git log --format='%an %ae%n%B'` before every push.

## Releasing a version
Bump `version` in `plugins/<name>/.claude-plugin/plugin.json`, add the entry to its `CHANGELOG.md`, commit, tag `<name>-vX.Y.Z`, `git push --tags`. Test locally without installing: `claude --plugin-dir ./plugins/<name>`.

## Decisions
- Referenced plugin instead of copying folders into each project: one original that updates. Game-specific content goes in the game project's `CLAUDE.md`, `docs/` and `.claude/skills/`.
- Plugins split by **stack**, not by language (e.g. a future `bevy-forge` for Rust games and `rust-dev` for non-game Rust). Do not extract a shared plugin (`gamedev-core`) until a second game plugin exists and real duplication is visible.
- **Single author (0.3.0)**: the main session implements; the plugin supplies skills, `quality-bar`, tools and fresh-eyes agents. Decided after a 2-round evaluation (`~/Desktop/plugin-eval/`): the 15-agent relay cost 2.3-4.7x time and 2.8-7x money vs plain Claude and shipped less content and worse looks.
- `game` workflow: design one-pager → M1 core → M2 content → M3 shell+audio → M4 art+feel (≥2 screenshot loops) → playtest-critic → autoplay bot proof → review → close. `feature` hands over to `game` when the project has no gameplay. Stops after the design/plan unless `--auto`. Never commits unless the user asks.
- Docs stay light: `docs/design.md` one-pager; specs only for features touching >3 systems.
- `game`, `feature`, `bug`, `playtest`, `polish`, `qol-audit` are model-invocable; `init` stays manual.

- **landingpage-forge (0.1.0)**: separate from a future web-app plugin, because goals, stack and verification differ. Same single-author design as godot-forge. Third-party skills are references only, credited in `NOTICE.md`; never copy text from `midudev/autoskills` (CC BY-NC, incompatible with MIT).
- Pinned scenes use `position: sticky`, not ScrollTrigger `pin`: measured CLS 2.0 against 0.

## Pending
- [ ] landingpage-forge: evaluate against plain Claude with one same brief; exercise the frame-sequence and view-transition recipes; test the tools on Linux and Windows.
- [ ] Optional: square PNG icon at `plugins/godot-forge/.claude-plugin/icon.png` (the validator's only warning).
- [ ] Re-run the plugin evaluation after each significant change (same lighthouse prompt, `~/Desktop/plugin-eval/`).
- [ ] Real test still missing for: screenshots on Linux with xvfb, GoDotTest, `gft-import` fallback on Godot versions without `--import`. Done on macOS with Godot 4.7.2 .NET: bridge, `--fixed-fps`, `--quit-after`, timeouts, windowed screenshots, `gft-test` with GdUnit4Net, `gft-import`.
