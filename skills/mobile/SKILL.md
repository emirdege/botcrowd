---
name: mobile
description: Add what a phone game in Godot needs around the game itself. Use for saving, touch controls, joystick, swipe, pause on calls, back button, sound and vibration, settings, translations, loading, battery, tutorial, daily reward, notifications, ads, purchases or a high score list.
---

# What a phone game needs

You add one thing at a time to the person's own game, in its own style, and show that it works there. Not a toolbox, and nothing nobody asked for.

The botcrowd folder is two folders above this file. On Windows, `godot` often needs the full path of its `_console.exe`.

## 1. Find the right row

Search `library/mobile.md` for what they said. It gives the way in Godot, the usual mistake and a check. If they ask "what is still missing?", read the project first and go through the headings. Name at most five things, in the order in which players would be hurt, with the file where you saw it. Losing progress comes first, then what cannot be pressed or read, then crashes, then everything else. Leave out what fits this game badly: a daily reward in a story of two hours is a mistake.

Look at how the game does it now. Half of the time something is there, and repairing it is better than a second one beside it.

## 2. Build it

- **Four things are finished** in `parts/`: `save_file.gd`, `safe_area.gd`, `interruptions.gd` and `pretend_store.gd`. The lines at the top say how to use them. Copy only the one that is needed, and give it the game's own names. They need Godot 4.5.
- **The rest is a few lines** of Godot each, written for this game. For something large, such as dialogue or online play, read `library/parts.md` before you write it yourself.
- **An existing save is sacred.** Before you change how a game saves, write down what is in the old file, and read it into the new one. Try it with a real old save. Players who update must keep everything.
- If a version of Godot or a rule of a store matters, look it up. Do not trust your memory.

## 3. Show that it works in this game

A demo proves nothing about their game. Take the check from the row and run it on the real scenes: start, do the thing, close, start again, compare. For saves, take `parts/check.gd` as a pattern and use the coins, levels and items of this game. Then run `survive.gd` as the `test` command describes, because everything here touches starting, saving and stopping.

Then say in a few lines what the player notices, which files changed, what you tried, and what can only be tried on a phone. If you replaced something, say how to go back.

## 4. Where to go on

How it looks is `look`. Buttons and texts on all sizes are `ui`. Whether an idea fits the game is `design`. The stores are `release`.
