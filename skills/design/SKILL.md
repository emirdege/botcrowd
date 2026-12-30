---
name: design
description: Answer a mobile game design question with examples from existing games. Use when someone asks how a game should work before or while building it, such as difficulty in a puzzle game, character growth in an idle game or close races.
---

# Design with examples

Help the person choose between ideas that existing games have tried, then test the choice with simulated players. The library is in `library/`, two folders above this file. Start with `library/README.md`, which lists what is covered.

## 1. Understand the game

Look at the project first if there is one. Ask only what changes the answer, at most three questions in one message: the genre, how long and how often people should play, and whether one person or a team is building it. If they already said it, do not ask.

## 2. Offer options that really differ

Read the cards for the question and offer two to four of them. For each: the idea in one sentence, a game that uses it, what it is good for, its biggest risk, and how much work it is to build. Then recommend one for this game and say why.

If the library has no card for the question, say so. Then search the web for how at least three games solve it, name your sources, and keep what you found apart from what you assume. Never invent numbers for a real game, and never present memory as a source.

Questions cross categories. If the person's genre has no card for the question, look whether another one answers it.

`library/market.md` shows how common ads, purchases and paid downloads are in each genre, and how to get a list of real games. Use it for "how do games like mine earn" and to find examples. It shows what is common, not what works.

## 3. Try it

If the cards have models, run them from the botcrowd folder. `library/README.md` says which script belongs to which question:

```
godot --headless --path . --script res://addons/botcrowd/contest.gd -- cards=res://library/puzzle/difficulty
godot --headless --path . --script res://addons/botcrowd/grow.gd -- cards=res://library/idle/character-growth
```

Copy the chosen model, put in the person's own numbers (visits a day, prices, limits), and run again. To run a copy, put it next to a small `.md` file with `title:` and `model:` between two `---` lines, in a folder of its own, and pass that folder as `cards=`.

Explain the table in plain words. For growth: how fast it starts, when new things stop coming, how many visits end with nothing to do. For levels and races: who keeps losing, who leaves, and how much skill still counts. Say that most numbers in the models are guesses. Do not name the "best" idea from the table alone, because it cannot measure fun.

## 4. Build and check

When the person has chosen, build the smallest playable version in their game, with all numbers in one file so they are easy to change. Follow the project's own style. When it can be played, offer to run the `botcrowd` skill on it.

Use the ideas, not the property: no names, art, text or data from the example games.
