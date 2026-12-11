# Changelog

Formato: versión semántica. Sube `version` en `.claude-plugin/plugin.json` en cada release y crea la etiqueta `godot-forge-vX.Y.Z`.

## 0.1.0 — 2026-12-11
- Primera versión: 5 agentes (game-designer, godot-architect, gameplay-dev, godot-qa, godot-reviewer).
- Flujos: init, feature, bug, playtest.
- Skills: godot-csharp, godot-scenes, godot-verify, godot-testing, godot-patterns, game-design.
- Herramientas: gf-init, gf-check, gf-build, gf-run, gf-test.
- Hooks: detección de proyecto al iniciar sesión; lint + build tras editar .cs/.tscn/.tres.
- Puente de pruebas GodotForgeBridge (input simulado, capturas, informe del árbol de escena).
