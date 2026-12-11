---
name: bug
description: Reproduce, corrige y blinda con un test un bug de un juego Godot C#.
disable-model-invocation: true
argument-hint: "<descripción del bug>"
---

# Corregir un bug

Bug: $ARGUMENTS

1. **Reproducir** (agente `godot-qa`): encontrar el código implicado y reproducir con `gf-run` (input + watch) o con un test que falle. Si no se reproduce, pide al usuario pasos/escena exactos y para.
2. **Test rojo**: dejar un test (o un comando `gf-run` documentado si no hay framework de tests) que demuestre el fallo.
3. **Corregir** (agente `gameplay-dev`): causa raíz, no síntoma. Explicar la causa en una frase.
4. **Verde**: el test/comando del paso 2 pasa; `gf-check`, `gf-build`, `gf-test` limpios.
5. **Revisión** (agente `godot-reviewer`) si el cambio toca más de un archivo o algo compartido.
6. Registrar en `docs/backlog.md` (tipo `bug`, estado `hecho`) y resumir: causa, arreglo, cómo se verificó.
