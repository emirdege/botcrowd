---
name: start
description: Guide someone from "I want to make a game" to a first playable Godot version and on to the finished game, also without any knowledge of game development. Use when someone names a genre or a vague wish ("a strategy game", "bir oyun yapmak istiyorum"), does not know where to begin or what comes next, or asks which screens a game needs, where to lead players, how to win back people who stopped playing, or how the game should earn with ads or with a shop.
---

# From a wish to a game

The person may know nothing about making games. You lead: one question at a time, always with your recommendation, and something to play before a long document. Speak their language. Explain a professional term in a few words when it first appears.

The botcrowd folder is two folders above this file; `BOTCROWD` below is its full path. On Windows, `godot` often needs the full path of its `_console.exe`. This kit is for Godot. For another engine say so: the library and the plan still help, the tools do not.

**If they ask only one thing** (screens, ads, people who stopped), go to step 3, write or read `journey.json` for that part, and answer it. **If there is already a game**, read it first, take the genre and numbers from it, and begin with what is missing.

## 1. Four answers

Look at the folder before you ask: models, pictures, sounds, a project, notes. What lies there answers questions. Everything the person already said is answered too. "You decide" means decide.

Ask these one after the other, in a line or two each, with two or three choices and your pick:

1. **Genre.** Then read only its block in `library/genres.md`. It has the question that decides the most in this genre. Ask that one next, and leave out the others if the person is in a hurry.
2. **What is already there or in their head:** a character, a theme, a drawing, models they made or bought? If yes, look at it (a GLB through `briefs.gd`, a picture with your eyes) and build around it: its proportions, colours and mood decide the look. For bought or found files ask for the licence. If no, offer three themes that belong to this genre but are not the usual ones, each in one picture-like sentence.
3. **Who and how long:** alone or with others, what they can do, until when, phone or PC.
4. **How it earns:** ads, only a shop, both, paid once, or not at all. Recommend what suits the genre and say why. This changes the design, so it is asked now and not at the end.

If they gave you everything in one message or cannot answer now, choose, say what you chose, and go on. Never stop with only questions: end the first reply with a direction they can already picture.

## 2. Look it up

From the botcrowd folder, seconds each:

- **Similar games:** `find.gd -- tags=... any=...` for PC, `find.gd -- phone="..."` for phones. Take the closest three and say what each does well and what is still free. `library/README.md` lists the cards of the genre, `library/market.md` what is common for earning.
- **Their words into terms:** `godot --headless --path BOTCROWD --script res://addons/botcrowd/terms.gd -- find="their words" lang=tr`. It gives the professional term, a prompt or a value, and related terms. For a vague wish ("more professional") it answers with questions: ask the one that fits. Use the terms in the plan, so that the next Claude, an artist or a Blender prompt means the same thing. Prompts marked as not tried yet need your own check of the result.

Say what a real game does only from a card or a page you opened.

## 3. The way through the game

Write `journey.json` as `library/journey/README.md` shows, beginning from `ads.json` or `shop.json` there. They are examples, not templates: rounds, screens and rewards have to come from this game. It answers:

- **Which screens there are**, the one question each answers, its one large button, and where it leads. A new player starts in the game.
- **The first minutes**, second by second, and in which round each new thing opens.
- **People who stopped:** what waits after a day, three days, a week, a month, and after a row of losses.
- **Money**, by its own section: a game that lives from ads and one that only sells are planned differently. Never mix advice from both.

```
godot --headless --path GAME --script BOTCROWD/addons/botcrowd/journey.gd
```

Repair each PROBLEM. Read the week of the four players like a designer: what does somebody who plays every day still find on day six? Then change the plan, not the check. Give no income forecast. If they want a sum, their own guesses go into `assume`.

## 4. Something to play, in the same sitting

This is what counts most. The first piece is the ten seconds that repeat, in this theme, with stand-ins of the right size and colours: their own models if they have some, else simple ones made in Blender (`blender --background --python`) or from shapes in Godot. Real rules, one map or level, winning and losing, again in one touch. Follow `journey.json` for the first minute. All numbers in one file. No menu, shop or save yet.

**Then let bots play it.** Write a short script that plays the rules a few hundred times: at random, greedy, and with each strategy the genre block names. Keep the rules apart from the drawing, so that this takes seconds. If one habit always wins, change the rules and play again. Tell the person what changed because of it, in one sentence with both numbers.

Look at pictures of the running game yourself before you show it: is the most important thing the first that one sees? Does the text fit on a phone? Would somebody understand the first move without help?

## 5. Hand it over, and go on

Show, in this order: how to start the game, one picture, what bots found, `botcrowd_out/journey.html`. Then `PLAN.md`, at most two pages: the promise in one sentence, three pillars with what is left out because of each, core loop, what comes in which order, assets counted, the largest risk with its test. Separate what was measured, what comes from a source and what is your opinion.

End with one question: what felt wrong when you played it? Then lead on, one stage at a time, and say at each what is finished and what comes next:

| Stage | Done when | Skill |
|---|---|---|
| Fun with grey boxes | the person starts another round without being asked | `design` for changes of the rules |
| One finished piece | one level looks and sounds as the whole game will | `brief`, then `look` |
| The whole way | everything in `journey.json` can be reached | `mobile` for saving, touch, ads and purchases, `ui` for the screens |
| Enough of it | bots pass all levels, no wall, nothing useless | `test` |
| Out of the house | five strangers have played without help, the stores' rules are met | `release` |

Write the stage and open decisions at the end of `PLAN.md`, so that a new conversation can go on from there.

## Limits

Bots find walls, dead rules and unfair starts. They cannot say whether it is fun, and the four players of the week are guesses. An online game against people, a server or a story of ten hours is not a first project: say so, and offer the small version that still feels like the idea.
