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

Repair each PROBLEM. Read the week of the four players like a designer: what does somebody who plays every day still find on day six? And on day twenty: the line with thirty days names the days without anything new. Fill them under `later` with things you will really make, not with the same reward again. Then change the plan, not the check. Give no income forecast. If they want a sum, their own guesses go into `assume`.

## 4. The round

The ten seconds that repeat, in this theme, with models of the right size and colours: their own if they have some, else made in Blender (`blender --background --python`) or drawn in Godot. This is where your work goes, because everything around it is there already (step 5).

- **The first picture decides first.** In every blind trial the prettier one was forgiven more. Model the place and the main character in Blender with warm light and render them, or draw them with light, shadow and more than one tone. The character is seen whole and large, not as a small head, and evening may fall. Flat shapes on an empty ground are a stand-in.
- **The hands do what the person said.** Write down the verbs of the wish and of the real work: repairing a radio is unscrewing, dusting, finding the dead part, tuning. Those are the moves of the game. In a blind trial a repair game whose repairs were a pipe puzzle lost 0 to 3 against one where one really unscrews the back, although its plan was better. A known puzzle under another picture is the wrong answer to a wish for a place or a job.
- **People have faces**, a name and a wish, and are drawn, not only written on a card. So has the place: it changes with what the player did.
- **The mood decides about losing.** Strategy, cards and action need something at stake. In a cozy game nobody loses and nothing runs out: variety, small finds, care and a story carry it, and it has only ads that the player asks for.
- **One touch, one move.** Count the touches for one decision. Two or more ("choose a card, choose a place, confirm") needs a reason.
- **What will happen is visible** before the move, and why it went wrong afterwards: one sentence for the result screen.
- **It grows.** If the game can be lost, something is at stake by round 3. Round 1 cannot be lost but shows the idea, not only a harmless piece of it. From then on one new thing at a time, never four. After five rounds the same steps in the same order are a routine: change which are needed.
- **At least 12 rounds that differ**, and a daily one from a seed. Rules, drawing and numbers in three files, so that bots can play the rules in seconds.
- **It fills the phone:** the board as large as the width allows, nothing smaller than 24 of 720 units, no empty third.

**Let bots play it.** If the rules can be played without pictures, write `rules.gd` as the first lines of `rounds.gd` say (five small functions), with the habits the genre block names. This tries seeds for each level, keeps those that can be won, get harder and are not won by habit, and writes `rounds.json`:

```
godot --headless --path GAME --script BOTCROWD/addons/botcrowd/rounds.gd -- rules=res://rules.gd rounds=30
```

**Then let one do nothing.** Play every round once without a single touch, and once with the simplest habit (always the same direction, always attack). In a race the one who never steers comes last from the first hill on, also if nobody can fail there; in an action game no flame goes out by itself. If doing nothing wins, or comes first, the round is not finished: put the first turn, the first obstacle or the first rival there. In a blind trial all three judges won the first race without steering, and called it dull.

For a cozy game count instead: seconds for each round, how often a step repeats, days until everything was seen. Change the rules and play again. Tell the person what changed because of it, in one sentence with both numbers.

## 5. The whole game around it

Copy `parts/shell.gd` with `save_file.gd`, `interruptions.gd`, `safe_area.gd` and `pretend_store.gd` into `shell/` of the game. Its first lines say what the round has to offer. From `journey.json` it makes the first start, result, home, levels, what got ready, shop, places for ads, settings, saving and the welcome after days away. Do not write these yourself. Spend the time on what makes them belong to this game:

- `look` with your colours and a font, and words of this world in `say` ("Night 4" instead of "Level 4"), all names in `journey.json` in the player's language;
- `item_view()`: a picture of everything that can be bought. A list of brown buttons sells nothing and looks unfinished, and so do your own screens without pictures;
- `finished()`: what somebody meets who has won the last level;
- `home_view()`: the main character in their place, alive, and changing with the progress. It is the first picture of everybody who comes back;
- one screen of its own through `screen()`, such as letters or an album, filled from `save.data.mine`, that makes people want the next round. If the game is about something from the person's life, let them write or draw the real thing there: invented memories are marked as such;
- buttons that only the maker needs, such as "500 coins", only in `tests`, never among the settings;
- five or six short sounds, made in code if there is nothing else, and an answer to each touch within 0.1 s.

Play the way yourself in pictures: first start, three rounds, home, shop, an ad place, a loss, "away for 8 days" (settings, "For testing only"). Look at each: is the most important thing the first that one sees? Does the text fit? `walk.gd` takes them all in one go: `--script res://addons/botcrowd/walk.gd -- steps="shot start; tap Next; shot result"`.

**Then make it easy to open:**

```
godot --headless --path GAME --script BOTCROWD/addons/botcrowd/one_file.gd -- download=yes zip=yes
```

One HTML file that opens with a double click, without Godot. Open it in a browser and play a round before you hand it over (with Playwright: phone size, touch; a message about a service worker is harmless). To try it on their own phone, serve the folder of `PLAY.html` in the home network (`python3 -m http.server 8000 --bind 0.0.0.0`, tell them that everybody in this network can open it, and stop it afterwards) and give them the address to type, or let them upload `PLAY.zip` to itch.io. For an Android phone, `/botcrowd:release` makes an APK where the Android tools are installed.

**If that file cannot be made** (no download allowed, no web parts of Godot), the person still needs a way to hold the game in their hand today. Give them one they can do alone: install the Godot editor from Google Play on an Android phone or tablet, copy the folder of the game to it, allow the editor to see all files, open `project.godot` there and press play. The editor must be as new as the game's Godot, and it is small and fiddly on a phone. Say so, and say that you have not tried it. For an iPhone there is only the web file.

## 6. Hand it over, and go on

Use the time you have: a game with one weak spot repaired is worth more than an early answer. Reply in at most a page and a half, in this order:

1. How to open it, in one line for each device, with a way onto the phone that works today. What was not tried on a real phone.
2. What the game is, in three sentences, and what the bots found.
3. The screens and where each leads the player, what comes in which round, all as it is in the game now.
4. How it earns, with the prices and rules in the game, and what an honest sum looks like: an example with *their* number of players, marked as a guess. What you would not sell.
5. How people come back, by days away, and how to see it (settings, "For testing only", "away for ... days").
6. What to do next: today, this week (five people play while the person watches and says nothing), then, and before the store. New personal accounts at Google Play need a closed test with 12 people over 14 days, so they should be asked early.
7. What is missing or weak. One question.

Give `botcrowd_out/journey.html` as the picture of the plan after looking at it, and write `PLAN.md` for the next conversation: one sentence of promise, pillars, core loop, order of work, the largest risk with its test, open decisions, the stage below.

| Stage | Done when | Skill |
|---|---|---|
| Fun in simple clothes | the person starts another round without being asked | `design` for changes of the rules |
| One finished piece | one round looks and sounds as the whole game will | `brief`, then `look` |
| Ready for a phone | real ads or purchases behind the pretended ones, right on every screen size | `mobile`, `ui` |
| Enough of it | bots pass all rounds, no wall, nothing useless | `test` |
| Out of the house | five strangers have played without help, the stores' rules are met | `release` |

## Limits

Bots find walls, dead rules and unfair starts. They cannot say whether it is fun, and the four players of the week are guesses. An online game against people, a server or a story of ten hours is not a first project: say so, and offer the small version that still feels like the idea.
