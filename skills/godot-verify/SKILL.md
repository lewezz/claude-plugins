---
name: godot-verify
description: Cómo comprobar que el juego compila, arranca y se comporta como debe usando las herramientas gf-check, gf-build, gf-run y gf-test (ejecución automática, input simulado, capturas, árbol de escena). Úsala para verificar cualquier cambio, reproducir bugs o hacer playtests automáticos.
---

# Verificar un juego Godot desde la terminal

Las herramientas están en el PATH (las aporta el plugin). Si alguna dice que el proyecto no está preparado, ejecuta `gf-init`.

| Herramienta | Qué hace | Cuándo |
|---|---|---|
| `gf-check [archivos]` | Linter de trampas de Godot 4 C# y validación de .tscn (segundos) | Tras cada edición (el hook ya lo hace) |
| `gf-build` | `dotnet build` con errores condensados | Tras cambios en C# (el hook lo hace si `GF_AUTOBUILD=1`) |
| `gf-run` | Ejecuta el juego/escena, simula input, guarda informe y capturas | Para comprobar comportamiento |
| `gf-test [filtro]` | Ejecuta los tests (GdUnit4 / GoDotTest / custom) | Antes de cerrar una tarea |
| `gf-init --check` | Diagnóstico del entorno | Cuando algo "no encuentra" Godot/dotnet |

## gf-run en detalle

```bash
gf-run                                   # escena principal, 120 frames, headless
gf-run res://levels/Level1.tscn -f 300   # otra escena, 5 s
gf-run -i "wait:20,move_right:60,jump:3,move_right:40" -w "Player:velocity;Player:Health"
gf-run -s                                # con captura final (abre ventana)
gf-run -e 60 -f 300                      # captura cada segundo
```

Produce `.godot-forge/out/run-<fecha>/` con:
- `log.txt`: salida completa de Godot (errores, excepciones C#, `GD.Print`).
- `report.json`: árbol de escena final (tipo, script, posición, velocidad, visibilidad), muestras de `--watch` cada 10 frames, FPS, nodos huérfanos.
- `shot.png` / `shot_0060.png`…: capturas. **Míralas con la herramienta Read** (es multimodal): es la única forma de verificar lo visual.

La salida en consola ya resume los problemas. Códigos: `0` ok, `1` crash/timeout, `2` hubo errores en el log.

### Cómo usarlo para verificar un comportamiento
1. Traduce el criterio de aceptación a algo observable: posición, velocidad, propiedad, nodo que aparece/desaparece, texto en la UI.
2. Diseña la secuencia de input (`wait:N` deja pasar N frames sin input; `a+b:N` mantiene dos acciones).
3. Usa `--watch` con rutas relativas a la escena actual (`Player`, `UI/HUD/ScoreLabel`) y propiedades **visibles para Godot** (las `[Export]` de C# siempre lo son; propiedades del motor en snake_case: `velocity`, `text`, `global_position`).
4. Lee `report.json` (con `jq` si existe o con Read) y compara con lo esperado. Para lo visual, captura y mira la imagen.
5. Si necesitas observar algo no expuesto, añade temporalmente `GD.Print("[DBG] ...")` y búscalo en `log.txt`; quítalo después.

### Limitaciones a tener en cuenta
- En `--headless` no hay render: sin capturas, pero física y lógica funcionan.
- 60 frames ≈ 1 s a 60 FPS de física. Para simulaciones largas usa `-t 4` (time scale).
- Si la escena principal es un menú, ejecuta directamente la escena del nivel.
- El puente sólo está activo en builds de depuración y con argumentos `--gf-*`; no afecta al juego normal.

## Tests

Ver skill `godot-testing` para escribirlos. Regla: lógica pura (cálculos de daño, inventario, máquinas de estado) → test unitario; comportamiento en escena (el jugador salta, el enemigo persigue) → `gf-run` con input + aserción sobre el informe, o test de escena con GdUnit4.

## Informe de verificación (formato a devolver)

```
VERIFICACIÓN: <feature/bug>
- gf-check: OK | N errores
- gf-build: OK | FAILED (resumen)
- gf-test: OK (N) | FAILED (cuáles) | sin tests
- gf-run: <comando exacto> → <qué se observó> (ruta del informe/captura)
- Criterios de aceptación: [✓] ... / [✗] ... (con evidencia)
```
