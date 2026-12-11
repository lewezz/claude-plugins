# claude-plugins

Catálogo personal de plugins para Claude Code. Nombre interno del catálogo: `forge-plugins` (el validador rechaza `claude-plugins` por parecer oficial de Anthropic). Idioma de documentación, skills y mensajes de las herramientas: **español**.

## Estructura
- `.claude-plugin/marketplace.json`: catálogo; cada plugin listado con `source: ./plugins/<nombre>`.
- `plugins/godot-forge/`: plugin para juegos en Godot 4 con C# (ver su README).
  - `agents/`: 5 subagentes (game-designer, godot-architect, gameplay-dev, godot-qa, godot-reviewer).
  - `skills/`: conocimiento (godot-csharp, godot-scenes, godot-verify, godot-testing, godot-patterns, game-design) y flujos con `disable-model-invocation: true` (init, feature, bug, playtest).
  - `bin/`: herramientas `gf-*` (se añaden al PATH al activar el plugin). Lógica común en `scripts/lib.sh`.
  - `hooks/hooks.json` + `scripts/hook-*.sh`: SessionStart (detección) y PostToolUse (gf-check + gf-build tras editar .cs/.tscn/.tres; exit 2 para que Claude vea el error).
  - `assets/godot_forge_bridge.gd`: autoload que `gf-init` copia al proyecto del juego; activo solo con argumentos `--gf-*` y builds de debug.

## Reglas para trabajar en este repo
- Bash portable: debe funcionar en Linux, macOS y Git Bash de Windows. Sin `jq`, `python` ni `readlink -f` obligatorios; `timeout` vía `gf_timeout`. Finales de línea LF (`.gitattributes`).
- Los hooks no deben hacer nada (exit 0 rápido) fuera de un proyecto Godot.
- Toda salida de las herramientas `gf-*` es para un LLM: corta, con rutas relativas al repo, primero el veredicto (`BUILD OK`, `CHECK: N errores`…).
- GDScript del puente: tipado explícito (nada de `:=` sobre Variant), compatible con Godot 4.2+.
- No inventar APIs de Godot/GdUnit4: si hay duda, señalarlo en la skill para que el agente lo verifique en la versión instalada.

## Verificar cambios
1. `bash -n plugins/godot-forge/bin/* plugins/godot-forge/scripts/*.sh`
2. `claude plugin validate .` y `claude plugin validate ./plugins/godot-forge` (solo se admite el aviso de icono).
3. Prueba con un proyecto falso: un repo temporal con `game/project.godot`, un `.csproj` y scripts C# con errores típicos de Godot 3, y binarios falsos `godot-mono`/`dotnet` en el PATH. Ejecutar `gf-init`, `gf-check`, `gf-build`, `gf-run --no-build` y los hooks pasándoles JSON por stdin.
4. Prueba real (pendiente, ver abajo) con Godot .NET y un proyecto pequeño.

## Publicar una versión
Subir `version` en `plugins/<nombre>/.claude-plugin/plugin.json`, anotar en su `CHANGELOG.md`, commit, etiqueta `<nombre>-vX.Y.Z`, `git push --tags`. Probar en local sin instalar: `claude --plugin-dir ./plugins/<nombre>`.

## Decisiones tomadas
- Plugin (referenciado) en vez de copiar carpetas a cada proyecto: un solo original que se actualiza. Lo propio de cada juego va en el `CLAUDE.md`, `docs/` y `.claude/skills/` del proyecto del juego.
- Plugins separados por **stack**, no por lenguaje (p. ej. un futuro `bevy-forge` para juegos en Rust y `rust-dev` para Rust fuera de juegos). No extraer un plugin común (`gamedev-core`) hasta que exista el segundo plugin de juegos y se vea qué se duplica de verdad.
- Flujo `feature`: spec → (arquitecto si hace falta) → implementación → QA (máx. 3 vueltas) → revisión → cierre. Se para tras la spec salvo `--auto`. Nunca hace commit sin que lo pida el usuario.

## Pendiente
- [ ] Decidir la 0.1.1: que Claude lance `feature`, `bug` y `playtest` por su cuenta cuando encajen (quitar `disable-model-invocation`, afinar descripciones); `init` sigue manual o con confirmación.
- [ ] Primera prueba real con Godot .NET: puente GDScript (`--gf-*`), `--quit-after`, capturas (ventana / xvfb), `gf-test` con GdUnit4Net. Hasta ahora solo se ha probado con binarios falsos.
- [ ] Sustituir `TU_USUARIO` en `marketplace.json` y en los README.
- [ ] Opcional: icono cuadrado PNG en `plugins/godot-forge/.claude-plugin/icon.png` (único aviso del validador).
- [ ] Opcional: convertir la prueba con proyecto falso en un script `tests/smoke.sh`.
