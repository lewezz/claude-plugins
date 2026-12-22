# claude-plugins

Claude Code plugin catalog (marketplace name: `forge-plugins`).

| Plugin | Purpose | Version |
|---|---|---|
| [godot-forge](plugins/godot-forge) | Godot 4 C# games: agents, workflows, automatic verification | 0.1.0 |
| [landingpage-forge](plugins/landingpage-forge) | Animated landing pages: concept, motion, WebGL, visual verification | 0.1.0 |

## Install

```
/plugin marketplace add lewezz/claude-plugins
/plugin install godot-forge@forge-plugins
/plugin install landingpage-forge@forge-plugins
```

Enable auto-update in `/plugin` → **Marketplaces** → `forge-plugins`.

## Adding a plugin

1. Create `plugins/<name>/` with its `.claude-plugin/plugin.json`.
2. Add it to the `plugins` list in `.claude-plugin/marketplace.json`.
3. Validate: `claude plugin validate ./plugins/<name>` and `claude plugin validate .`
4. Version each plugin separately: tags `<plugin>-vX.Y.Z`.

Local development without installing: `claude --plugin-dir ./plugins/<name>`.
