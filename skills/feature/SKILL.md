---
name: feature
description: Flujo completo para añadir una feature a un juego Godot C# con el equipo de agentes - spec, diseño técnico, implementación, QA y revisión.
disable-model-invocation: true
argument-hint: "<descripción de la feature> [--auto]"
---

# Flujo de feature

Petición: $ARGUMENTS

Eres el **orquestador**. No implementes tú: delega en los subagentes de este plugin y coordina. Mantén al usuario informado con una lista de tareas (una por fase).

Si la petición incluye `--auto`, no pares a pedir aprobación tras la spec (sí ante preguntas bloqueantes). Si no, para tras el paso 1.

## 0. Contexto
- Si `.godot-forge/config.env` no existe, di al usuario que ejecute `/godot-forge:init` primero y para.
- Lee `docs/backlog.md` y localiza si la feature ya existe allí o tiene spec.

## 1. Spec → agente `game-designer`
Pídele que cree o actualice `docs/specs/NNN-<slug>.md` con la plantilla, enlazada en el backlog. Devuelve: ruta, resumen de 5 líneas y preguntas abiertas.
- Si hay preguntas bloqueantes: házselas al usuario y para.
- Sin `--auto`: muestra el resumen y los criterios de aceptación y pide aprobación.

## 2. Diseño técnico → agente `godot-architect` (sólo si hace falta)
Necesario si la feature crea un sistema nuevo, toca más de 2 escenas, añade autoloads, cambia datos guardados o la spec no tiene la sección técnica. El arquitecto rellena "Diseño técnico" de la spec y, si la decisión es relevante, escribe un ADR. Para cambios pequeños, sáltalo.

## 3. Implementación → agente `gameplay-dev`
Pásale la ruta de la spec. Debe terminar con `gf-check`, `gf-build` y `gf-run` limpios y devolver: archivos cambiados, cómo lo verificó, y dudas.

## 4. QA → agente `godot-qa`
Pásale la ruta de la spec y la lista de archivos cambiados. Escribe/ejecuta tests y verifica cada criterio de aceptación con evidencia (informe de `gf-run`, capturas, salida de tests).
- Si algún criterio falla: vuelve al paso 3 con el informe de QA literal. **Máximo 3 vueltas**; después, para y explica al usuario dónde está el bloqueo.

## 5. Revisión → agente `godot-reviewer`
Revisa el diff (`git diff` si hay git; si no, los archivos listados). Los hallazgos `BLOQUEANTE` vuelven al paso 3 (y después QA de nuevo); los `SUGERENCIA` se listan al usuario.

## 6. Cierre
- Marca la spec y la línea del backlog como `hecho` (o `verificando` si quedan criterios `[humano]`).
- Resume al usuario en pocas líneas: qué se hizo, evidencia (comando para verlo él: p. ej. `gf-run -s res://...` o abrir el editor), criterios `[humano]` que debe probar jugando, sugerencias pendientes.
- No hagas commit salvo que el usuario lo pida; sugiere el mensaje.
