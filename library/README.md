# Design library

Ways that existing games solved a design question, each with its sources and, where possible, a small model you can run.

| Genre | Question | Cards |
|---|---|---|
| Idle | How does the character grow? | [generators](idle/character-progression/generators.md), [prestige](idle/character-progression/prestige.md), [duplicates](idle/character-progression/duplicates.md), [loot](idle/character-progression/loot.md), [mastery](idle/character-progression/mastery.md) |

Compare all cards of one question with simulated players:

```sh
godot --headless --path . --script res://addons/botcrowd/grow.gd -- cards=res://library/idle/character-progression
```

The table is also written to `botcrowd_out/growth.md`.

## What a card must have

- One idea per card, at `library/<genre>/<question>/<idea>.md`.
- At the top: `title`, `example_games`, `checked` (the day you checked the sources), and `model` if there is one.
- The parts **How it works**, **Good for**, **Watch out for** and **Sources**.
- A numbered source for every claim about a real game. Prefer developers and official pages, and say when it is a community wiki.
- Your own words. Do not copy text, pictures, code or data files from the games.
- If a claim comes from our model, say "in our model".

A model is a subclass of [`BotcrowdGrowth`](../addons/botcrowd/growth.gd), usually under 100 lines. Mark which numbers come from a source. The rest are guesses.
