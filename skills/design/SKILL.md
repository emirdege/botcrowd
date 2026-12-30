---
name: design
description: Answer a mobile game design question with examples from existing games and quick simulations. Use when someone asks how a game should work or earn money, before or while building it, such as puzzle difficulty, character growth, close races, or ads and purchases.
---

# Design with examples

Your answer should be better than general advice in two ways: every claim about a real game has a source, and the plan has been tried on simulated players where that is possible.

The botcrowd folder is two folders above this file. `library/README.md` lists every question it covers. Read that first, then only the cards you need.

## 1. Know the game

Look at the project if there is one. Then ask at most three questions, and only if the answer would change your advice. If the person cannot answer now, state what you assume and go on.

## 2. Collect

- Read the cards for the question. If the genre has no card, use one from another genre that answers the same question.
- **Search the web when the library has no card, or when its examples are far from this game**, for example Portal for a match-3 game. Look for two or three close games. Prefer what their developers said.
- For money questions, `library/market.md` shows what is common in each genre and how to filter a table of real games.
- Never invent numbers for a real game, and never use your memory as a source.

## 3. Try it before you recommend it

Run these in the botcrowd folder, or in a copy if it is read-only. Find the path of the `godot` program first if the command is unknown. Each takes a few seconds.

- **Difficulty of a series of levels:** turn your advice into numbers and test exactly that.
  `godot --headless --path . --script res://addons/botcrowd/plan.gd -- plan=95x10,85x20,75x30,70x40 peak=10:20 help=0/3`
  Percentages are first-try wins of a regular player, times the number of levels. A `/` compares two values side by side, as `help=0/3` does here. This is an example, not a good default. Change it until few beginners leave in the first 30 levels. Differences of a few points are luck.
- **Growth over days or close races:** `library/README.md` names the script. To use the person's own numbers, copy a model into a folder of its own, change its constants, add a small `.md` file with `title:` and `model:` between two `---` lines, and pass the folder as `cards=`.
- **Shops:** whether paying opens a wall can be tested later on the finished game with the `botcrowd` skill. Income cannot be simulated.
- **Everything else** has no simulation. Say so, and say what to measure with real people instead.

The simulated players are guesses. They show which of two plans is gentler, not how many people will stay, and nothing about fun.

## 4. Answer

Keep it under about 600 words. Card sources were read already, so open one again only if a decision depends on it.

1. The recommendation in one or two sentences, for this game. Combining ideas is fine.
2. Two to four ideas that really differ, in a table: who does it, good for, biggest risk, work to build.
3. The concrete plan with numbers. Say which come from a source, which from the simulation and which are your own.
4. What the simulation showed, in one or two sentences, if you ran one.
5. The first small step, and the sources.

## 5. Build and check

When the person has chosen, build the smallest playable version in their game, with all numbers in one file. Follow the project's own style. When it can be played, offer the `botcrowd` skill.

Use the ideas, not the property: no names, art, text or data from the example games.
