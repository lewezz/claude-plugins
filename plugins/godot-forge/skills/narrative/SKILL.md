---
name: narrative
description: Narrative content for Godot 4 C# games — dialogue and quest data structures (Resources or JSON), branching and conditions, localization keys (CSV/PO + TranslationServer), writing guidelines (voice, brevity, barks), and working with an existing dialogue plugin. Use it when writing story, dialogue, quests or item text, or designing how text is stored.
---

# Narrative in Godot 4 + C#

## 1. First, check what the project uses
Search for an existing dialogue format or plugin (`addons/` folder, `*.dialogue`, `*.dtl`, JSON dialogue files, Resource classes named `Dialogue*`). **If one exists, use it** and follow its documentation for the installed version; do not introduce a second system. Only define a new structure when nothing exists.

## 2. Data structures (when nothing exists)
Text is data, referenced by **keys**; the code only knows keys and conditions.

```csharp
[GlobalClass]
public partial class DialogueLine : Resource
{
    [Export] public StringName Id { get; set; }          // "smith_greet_01"
    [Export] public StringName Speaker { get; set; }     // "smith"
    [Export] public string TextKey { get; set; }         // "DLG_SMITH_GREET_01"
    [Export] public string Condition { get; set; } = ""; // "flag:met_smith" / "item:sword" / ""
    [Export] public Godot.Collections.Array<DialogueChoice> Choices { get; set; } = new();
    [Export] public StringName Next { get; set; }        // next line id when no choices
}

[GlobalClass]
public partial class DialogueChoice : Resource
{
    [Export] public string TextKey { get; set; }
    [Export] public StringName Next { get; set; }
    [Export] public string Condition { get; set; } = "";
    [Export] public string SetFlag { get; set; } = "";
}
```
- A conversation = a Resource with an array of lines and a start id. Keep one conversation per file.
- Conditions are tiny strings parsed by one evaluator (flags, items, quest states) — no scripting language unless the project needs it.
- JSON is fine for large volumes edited outside Godot; load with `FileAccess` + `Json.ParseString`, validate ids on load and report missing ones.
- Quests: `QuestData` Resource with id, title/description keys, ordered objectives (type, target, count) and rewards; runtime state (current objective, counters) lives in the save data, not in the Resource.

## 3. Localization
- CSV: first column `keys`, one column per locale (`en`, `es`, ...). Godot imports CSV files as translations; register them in Project Settings → Localization (`internationalization/locale/translations`). Run `gft-import` after editing.
- Gettext (PO/POT) is the alternative for large projects and translator tooling.
- Runtime: `TranslationServer.SetLocale("es")`; text via `Tr("DLG_SMITH_GREET_01")` or auto-translated control text.
- Key naming: `<TYPE>_<CONTEXT>_<NAME>_<NN>` (`DLG_SMITH_GREET_01`, `ITEM_SWORD_NAME`, `QUEST_MINE_DESC`). Never reuse a key for different text.
- Placeholders: `"{name} found {count} coins"` with `.Format`/string replace — never concatenate translated fragments (word order differs per language).
- Plurals and gender differ per language: give translators full sentences per case.

## 4. Writing guidelines
- **Voice**: write a 3-line voice sheet per major character (vocabulary, rhythm, attitude) in `docs/narrative/` and keep to it.
- **Brevity**: ~1–2 lines per text box; one idea per line; the player skims.
- **Barks** (combat/ambient one-liners): 2–6 words, several variants per trigger to avoid repetition.
- **Show through play**: do not explain mechanics in dialogue that the level can teach.
- **Choices**: each option clearly different in intent; avoid fake choices unless deliberate.
- Item/lore text: name (≤3 words), one functional line, optional one flavor line.

## 5. Handoff to code
Decide before building the runner and the UI: which data types the runner must support, condition syntax, flags used, where text is shown (box, bubble, HUD), and skip/speed requirements from `qol-ux`.

## 6. Verifying
- Every `TextKey` exists in the translation source (grep keys vs CSV/PO).
- Every `Next` points to an existing line; every conversation is reachable from its start (write a small unit test over the Resource/JSON).
- In-game: `gft-run` with an input sequence through the conversation and screenshots of each box (overflow, truncation).
