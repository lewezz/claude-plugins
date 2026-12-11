---
name: game-design
description: Documentación de diseño de juego para trabajar con agentes — GDD vivo, specs de feature con criterios de aceptación comprobables, backlog y notas de playtest. Úsala al definir o cambiar mecánicas, escribir una spec, priorizar el backlog o convertir una idea vaga en trabajo implementable.
---

# Diseño de juego orientado a agentes

Los documentos viven en `docs/` del proyecto (los crea `gf-init`):

| Archivo | Para qué |
|---|---|
| `docs/gdd.md` | Visión, pilares, core loop, mecánicas, controles, estética. Corto y vivo. Plantilla: [templates/gdd.md](templates/gdd.md) |
| `docs/backlog.md` | Lista priorizada de features/bugs con estado. Plantilla: [templates/backlog.md](templates/backlog.md) |
| `docs/specs/NNN-nombre.md` | Una spec por feature. Plantilla: [templates/feature-spec.md](templates/feature-spec.md) |
| `docs/playtests/AAAA-MM-DD.md` | Observaciones de playtests (automáticos o del humano) |

## Reglas
1. **Lee el GDD antes de proponer nada.** Si la petición contradice los pilares, dilo y pregunta.
2. **Criterios de aceptación comprobables por máquina.** Mal: "el salto se siente bien". Bien: "Mantener `jump` 1 frame desde el suelo eleva al jugador entre 48 y 64 px; mantenerlo 15 frames, entre 96 y 128 px". Si algo es subjetivo (game feel), márcalo como `[humano]` para que lo valide el usuario y da valores iniciales ajustables en un `.tres`.
3. **Nombres concretos**: acciones de input, nombres de nodos, señales, recursos de datos y escenas afectadas. Los agentes de implementación y QA los usan literalmente.
4. **Números de balance en Resources**, nunca en el texto del código. La spec da los valores iniciales.
5. **Alcance pequeño**: si una spec tiene más de ~5 criterios o toca más de ~3 sistemas, divídela.
6. Mantén el backlog: al crear una spec añade la línea; al cerrarla márcala hecha con la fecha.
7. Registra en el GDD sólo decisiones ya tomadas; las dudas van en "Preguntas abiertas" de la spec.

## Convertir una idea en spec
1. Reformula la idea en una frase de "el jugador puede...".
2. Identifica qué pilar del GDD sirve.
3. Define el comportamiento como reglas + casos límite.
4. Escribe criterios de aceptación (automatizables primero).
5. Lista los datos ajustables con valores iniciales.
6. Lista preguntas abiertas: si alguna bloquea, pregunta al usuario antes de pasar a implementación.
