# claude-plugins

Catálogo de plugins para Claude Code.

| Plugin | Para qué | Versión |
|---|---|---|
| [godot-forge](plugins/godot-forge) | Juegos en Godot 4 con C#: agentes, flujos, verificación automática | 0.1.0 |

## Instalar

```
/plugin marketplace add TU_USUARIO/claude-plugins
/plugin install godot-forge@claude-plugins
```

Activa la actualización automática en `/plugin` → **Marketplaces** → `claude-plugins`.

## Añadir un plugin nuevo

1. Crea `plugins/<nombre>/` con su `.claude-plugin/plugin.json`.
2. Añádelo a la lista `plugins` de `.claude-plugin/marketplace.json`.
3. Valida: `claude plugin validate ./plugins/<nombre>` y `claude plugin validate .`
4. Versiona cada plugin por separado: etiquetas `<plugin>-vX.Y.Z`.

Desarrollo local sin instalar: `claude --plugin-dir ./plugins/<nombre>`.
