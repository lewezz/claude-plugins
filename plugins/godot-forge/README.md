# Godot Forge

Plugin de **Claude Code** con un equipo de agentes, skills, herramientas de verificación y hooks para desarrollar juegos en **Godot 4 con C#**. Se instala una sola vez y funciona en cualquier proyecto: detecta el proyecto Godot en el que estés y se adapta.

## Qué incluye

| Tipo | Elementos |
|---|---|
| **Agentes** | `game-designer`, `godot-architect`, `gameplay-dev`, `godot-qa`, `godot-reviewer` |
| **Flujos** (slash commands) | `/godot-forge:init`, `/godot-forge:feature`, `/godot-forge:bug`, `/godot-forge:playtest` |
| **Skills de conocimiento** | `godot-csharp`, `godot-scenes`, `godot-verify`, `godot-testing`, `godot-patterns`, `game-design` |
| **Herramientas** (en el PATH) | `gf-init`, `gf-check`, `gf-build`, `gf-run`, `gf-test` |
| **Hooks** | Al iniciar la sesión: detecta el proyecto Godot. Tras editar `.cs`/`.tscn`/`.tres`: linter y compilación, y Claude ve los errores al momento |
| **Puente en el juego** | Autoload `GodotForgeBridge` (GDScript, inactivo por defecto) que permite simular input, hacer capturas y volcar el árbol de escena |

## Requisitos

- Claude Code con soporte de plugins
- Godot 4 **edición .NET** y .NET SDK
- Bash (en Windows, Git Bash, que ya es requisito de Claude Code)
- Opcional: `jq`; `xvfb-run` en Linux sin pantalla para hacer capturas

## Instalación

Desde el repositorio de GitHub `claude-plugins`:
```
/plugin marketplace add TU_USUARIO/claude-plugins
/plugin install godot-forge@claude-plugins
```
O desde una carpeta local:
```
/plugin marketplace add /ruta/a/claude-plugins
/plugin install godot-forge@claude-plugins
```
Para probarlo sin instalar: `claude --plugin-dir /ruta/a/claude-plugins/plugins/godot-forge`.

Comprobación: `claude plugin validate /ruta/a/claude-plugins/plugins/godot-forge`.

## Uso en un proyecto

```
cd mi-juego
claude
> /godot-forge:init
> /godot-forge:feature El jugador puede hacer doble salto
> /godot-forge:bug El enemigo atraviesa las paredes al girar
> /godot-forge:playtest res://levels/Level1.tscn comprobar que se puede llegar a la meta
```

`/godot-forge:init` crea:
- `.godot-forge/config.env`: rutas, ejecutable de Godot, framework de tests y autocompilación. Se puede versionar; `GODOT_BIN` mejor como variable de entorno.
- `addons/godot_forge/godot_forge_bridge.gd` y su autoload en `project.godot`. Solo se activa con argumentos `--gf-*` y se elimina solo en builds de release.
- `docs/gdd.md`, `docs/backlog.md`, `docs/specs/`, `docs/adr/`, `docs/playtests/`.
- Una sección `## Proyecto Godot` en el `CLAUDE.md` del repo.

### Flujo de una feature
```
game-designer → spec con criterios comprobables  (pausa para tu aprobación salvo --auto)
godot-architect → diseño técnico/ADR             (solo si hace falta)
gameplay-dev → implementa + gf-check/gf-build/gf-run
godot-qa → tests + verificación con evidencia     (≤3 vueltas con dev si falla)
godot-reviewer → revisión del diff                (bloqueantes vuelven a dev)
cierre → backlog actualizado + qué debes probar tú jugando
```

### Herramientas a mano
```bash
gf-check                       # linter Godot 4 C# + validación de .tscn
gf-build                       # dotnet build con errores condensados
gf-run res://Level.tscn -f 300 -i "wait:30,move_right:90,jump:5" -w "Player:velocity" -s
gf-test                        # GdUnit4 / GoDotTest / comando propio
gf-init --check                # diagnóstico del entorno
```
Los resultados de `gf-run` se guardan en `.godot-forge/out/run-<fecha>/`, con `log.txt`, `report.json` y las capturas.

## Configuración (`.godot-forge/config.env`)

| Variable | Por defecto | |
|---|---|---|
| `GODOT_PROJECT_DIR` | autodetectado | carpeta con `project.godot` |
| `GODOT_CSPROJ` | autodetectado | |
| `GODOT_BIN` | busca `godot-mono`, `godot`… en el PATH | En Windows, el `*_console.exe` |
| `GF_TEST_FRAMEWORK` | `auto` | `gdunit4`, `godottest` o `custom` (con `GF_TEST_CMD`) |
| `GF_AUTOBUILD` | `1` | `0` desactiva la compilación tras cada edición (el linter sigue activo) |

## Personalizar por proyecto

El plugin trae lo genérico. Lo específico de cada juego va en el propio repo:
- `CLAUDE.md`: convenciones y datos del proyecto (lo crea `init`).
- `docs/`: diseño y decisiones.
- `.claude/skills/<nombre>/SKILL.md`: skills propias del juego, por ejemplo "cómo añadir un enemigo a este juego".

## Mejora continua

Cuando un agente cometa el mismo error dos veces, conviértelo en una regla: en `godot-csharp` si es de Godot en general, en `gf-check` (array `CS_RULES`) si se puede detectar con un patrón, o en el `CLAUDE.md` del proyecto si es propio del juego.

## Limitaciones conocidas

- `gf-check` usa heurísticas con regex y puede dar falsos positivos. El veredicto final es de `gf-build`.
- No hay capturas en modo `--headless`: `-s` abre una ventana, o usa xvfb en Linux.
- La API de escenas de GdUnit4Net cambia entre versiones mayores, así que hay que revisar la versión instalada.
- Claude.ai y Cowork no instalan plugins con `bin/`. Este plugin es para Claude Code.
