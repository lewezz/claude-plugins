---
name: init
description: Prepara el proyecto Godot C# actual para trabajar con los agentes de Godot Forge (config, puente de pruebas, docs) y comprueba el entorno.
disable-model-invocation: true
---

# Inicializar Godot Forge en este proyecto

1. Ejecuta `gf-init --check` y muestra el diagnóstico. Si falta Godot .NET, dotnet o el `.csproj`, explica al usuario cómo resolverlo (en Windows: `GODOT_BIN` debe apuntar al `*_console.exe`; el `.csproj` se crea abriendo el proyecto en el editor → Project → Tools → C# → Create C# solution) y para.
2. Ejecuta `gf-init`. Explica en una línea cada cambio que hizo (config, autoload `GodotForgeBridge`, docs, .gitignore).
3. Ejecuta `gf-build` y `gf-run --no-build -f 60`. Si algo falla, diagnostica: no sigas con el resto hasta que el juego arranque.
4. Lee `project.godot` (nombre, escena principal, acciones de input, autoloads, capas) y recorre la estructura del proyecto. Con eso:
   - Si `docs/gdd.md` es la plantilla vacía y el proyecto ya tiene contenido, rellena lo que se deduce del código (controles, entidades, escenas) marcando con `(deducido)` lo que no esté confirmado, y pregunta al usuario la visión y los pilares.
   - Añade (o actualiza) en el `CLAUDE.md` de la raíz del repo una sección `## Proyecto Godot` con: versión de Godot y del SDK, ruta del proyecto, escena principal, convenciones observadas (namespaces, carpetas, nombres), autoloads, acciones de input, y "Usa los agentes de godot-forge y verifica con gf-check/gf-build/gf-run/gf-test". Máximo ~30 líneas. No dupliques lo que ya diga.
5. Si no hay tests, ofrece montar GdUnit4 (skill `godot-testing`) como siguiente paso.

Termina con un resumen de 3-5 líneas: qué está listo, qué falta y el comando para empezar (`/godot-forge:feature <descripción>`).
