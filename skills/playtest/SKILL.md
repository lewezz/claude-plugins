---
name: playtest
description: Playtest automático de una escena o del juego - ejecuta con input simulado, captura imágenes, analiza log e informe, y registra observaciones.
disable-model-invocation: true
argument-hint: "[res://escena.tscn] [qué probar]"
---

# Playtest automático

Objetivo: $ARGUMENTS

Delega en el agente `godot-qa` con estas instrucciones (o hazlo tú si la petición es trivial):

1. Determina la escena (argumento, o la escena principal de `project.godot`) y las acciones de input disponibles (`[input]` en `project.godot`).
2. Si hay objetivo concreto, diseña 1-3 secuencias de input que lo ejerciten. Si no, haz un recorrido de humo: quieto 60 frames, moverse en cada dirección, acción principal, combinaciones.
3. Ejecuta `gf-run <escena> -s -e 60 -f <frames> -i "<secuencia>" -w "<propiedades relevantes>"` para cada secuencia.
4. Mira las capturas con Read y lee `report.json` y los problemas del log. Busca: errores/excepciones, nodos que caen fuera del mundo, velocidades absurdas, UI vacía o desbordada, elementos invisibles, nodos huérfanos crecientes, FPS bajos.
5. Escribe `docs/playtests/<fecha>-<escena>.md`: comandos usados, observaciones con evidencia (ruta de captura/informe), bugs encontrados con pasos para reproducir, y sensaciones que debería validar un humano.
6. Ofrece añadir los bugs al backlog (o añádelos si el usuario lo pidió) y resume en 5 líneas.
