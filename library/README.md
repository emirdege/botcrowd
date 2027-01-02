# Design library

How existing games answered design questions, by kind of game. Every card names its sources, and three questions also have small models that you can run.

| Category | Question | Cards | Try it |
|---|---|---|---|
| Puzzle | How should the difficulty rise? | [steady climb](puzzle/difficulty/steady.md), [teach, then combine](puzzle/difficulty/teach.md), [waves](puzzle/difficulty/waves.md), [adaptive help](puzzle/difficulty/adaptive.md), [open paths](puzzle/difficulty/choice.md) | `plan.gd`, `contest.gd` |
| Word | What does one visit look like? | [one a day](word/session-shape/one-a-day.md), [stop at any rank](word/session-shape/ranks.md), [take turns](word/session-shape/take-turns.md) | |
| Merge | What limits a session? | [energy](merge/session-limits/energy.md), [board space](merge/session-limits/board-space.md), [order mix](merge/session-limits/order-mix.md) | |
| Idle | How does the character grow? | [generators](idle/character-growth/generators.md), [prestige](idle/character-growth/prestige.md), [duplicates](idle/character-growth/duplicates.md), [loot](idle/character-growth/loot.md), [mastery](idle/character-growth/mastery.md) | `grow.gd` |
| Simulation | Why does the player come back? | [things that get ready](simulation/reasons-to-return/timers.md), [no skipping](simulation/reasons-to-return/no-skipping.md), [a day with an end](simulation/reasons-to-return/game-day.md) | |
| Runner | How does an endless run get harder? | [rising speed](runner/getting-harder/speed.md), [blocks and rests](runner/getting-harder/rhythm.md), [missions](runner/getting-harder/missions.md) | |
| Platformer | How can it be hard but fair? | [quiet forgiveness](platformer/hard-but-fair/forgiveness.md), [assist options](platformer/hard-but-fair/assist.md), [one button](platformer/hard-but-fair/one-button.md) | |
| Racing | How do races stay close? | [fixed field](racing/close-races/fixed.md), [catch-up items](racing/close-races/catch-up.md), [planned pack](racing/close-races/planned-pack.md), [ghosts](racing/close-races/ghosts.md), [medals](racing/close-races/medals.md) | `contest.gd` |
| Action | What stays after a run? | [choices inside a run](action/progress-between-runs/run-choices.md), [permanent upgrades](action/progress-between-runs/permanent-upgrades.md), [a story that goes on](action/progress-between-runs/story-in-runs.md) | |
| Action | How do fights feel good on a phone? | [signal and answer](action/combat-feel/signal-and-answer.md), [fill the bar, then finish](action/combat-feel/fill-then-finish.md), [switch and combine](action/combat-feel/switch-and-combine.md) | |
| Tower defense | How is the player made to change the plan? | [new enemies](tower-defense/forcing-change/new-enemy.md), [immunity](tower-defense/forcing-change/immunity.md), [resistance](tower-defense/forcing-change/resistance.md) | |
| Strategy | How does a match fit into ten minutes? | [a fixed number of turns](strategy/short-matches/turn-limit.md), [a small board that shows what comes next](strategy/short-matches/small-board.md), [both act at the same time](strategy/short-matches/same-time.md) | |
| Shooter | How does one aim with thumbs? | [stand still to shoot](shooter/aiming-with-thumbs/stand-to-shoot.md), [two ways to fire](shooter/aiming-with-thumbs/two-ways-to-fire.md), [gentle help](shooter/aiming-with-thumbs/gentle-help.md) | |
| Sport | How does a whole sport fit under one thumb? | [only the attack](sport/one-thumb/only-the-attack.md), [three clicks](sport/one-thumb/three-clicks.md), [draw the way of the ball](sport/one-thumb/draw-the-shot.md) | |
| Card | How do matches stay short and tense? | [energy that fills up](card/short-tense-matches/rising-energy.md), [fixed turns](card/short-tense-matches/fixed-rounds.md), [raise the stakes](card/short-tense-matches/raise-the-stakes.md) | |
| Role-playing | What makes a battle interesting? | [strong against weak](rpg/interesting-battles/type-chart.md), [break the guard](rpg/interesting-battles/break.md), [points to spend](rpg/interesting-battles/action-points.md) | |
| Any | What can it look like, with the people we have? | [plain shapes](look/style/plain-shapes.md), [very few colours](look/style/few-colours.md), [ready-made art](look/style/ready-made.md), [simple 3D with big pixels](look/style/low-resolution-3d.md), [3D that looks drawn](look/style/cel-3d.md), [small figures, big moments](look/style/small-figures.md), [illustrations that move](look/style/moving-illustration.md), [quiet places, clear characters](look/style/quiet-backgrounds.md) | |
| Any | How can it earn without annoying people? | [ads the player asks for](earning/without-annoying/chosen-ads.md), [one unlock](earning/without-annoying/one-unlock.md), [a shop without chance](earning/without-annoying/open-shop.md), [pay once](earning/without-annoying/pay-once.md), [more of the good thing](earning/without-annoying/more-of-it.md), and [what is common in each genre](market.md) | |

A question often fits another category too. How a racing car improves is close to how an idle character grows.

## Where to begin

[genres.md](genres.md) has a block for each kind of game: the question that decides the most, the first minute, what brings people back, how it can earn, the usual trap, and what bots can find out. [journey/](journey/README.md) is about the way through the game: which screen sends the player where, people who stopped playing, and separate plans for games that live from ads and games that only sell.

## Professional terms and directions

- `terms.json` holds 426 terms with everyday words in English, Turkish, German, Spanish, Portuguese and Hindi, a prompt for each, and 14 groups of terms that belong together for one feeling. Most prompts have not been tried yet, and the answer says so. It asks back when a wish is too vague:

```sh
godot --headless --path . --script res://addons/botcrowd/terms.gd -- find="the edge of my hero should glow"
```

- [craft.md](craft.md) goes from what people say, such as "my punch has no force", to the professional term, a value to start with and a check.
- `directions.tsv` holds 42 directions with their rules: 28 looks, 8 ways to move and 6 ways to touch. This picks some that fit a mood and differ from each other:

```sh
godot --headless --path . --script res://addons/botcrowd/directions.gd -- kind=look mood="cozy,folk" art=shapes
```

The directions are our own recipes. The terms are common ones, most of the values are starting points to change by playing.

## Where the players come from

[players.md](players.md) goes through every number of the simulated players: what was measured, where it was published, and what is only our guess.

## Phones

[mobile.md](mobile.md) has what a phone game needs around the game itself: saving, touch, sound, speed, languages, the first minute, ads and purchases.

## Briefs

[briefs/](briefs/README.md) says what a professional brief for a character, an animation, a prop, a map, a screen, an effect or a sound has to decide, with values to start with and the mistakes that come back.

## Parts

[parts.md](parts.md) goes from a wish, such as "conversations with choices", to what Godot already has for it, and to the few addons that are worth adding, with their licence, their limits and when not to use them.

## Find games like yours

`games.tsv` holds 12,591 games with their year, rating, number of reviews and up to 15 tags that players gave them. `phone_games.tsv` holds 6,775 phone games with their App Store ratings, price, ads, purchases and the genres of the store, such as Puzzle or Racing, but without the finer tags. `find.gd` searches both without a network, in about a second:

```sh
godot --headless --path . --script res://addons/botcrowd/find.gd -- tags="Cozy" any="Puzzle,Cats"
godot --headless --path . --script res://addons/botcrowd/find.gd -- like="Papers, Please"
```

- It is made from the [Steam Games Dataset](https://huggingface.co/datasets/FronkonGames/steam-games-dataset) by Fronkon Games (MIT, December 2026). Only games with at least 300 reviews are in it, and no pornographic ones.
- `games.tsv` has PC games. The phone column says that a game of the same name is in the [table of mobile games](https://boltshorts.com/data/) (Boltshorts, CC BY 4.0). Empty means unknown, not "no". `phone_games.tsv` is a part of that same table: games with at least 1,000 App Store ratings in the US.
- Games that failed have few reviews and are missing too, so the ratings say nothing about your chance of success.

## Try the ideas

Your own level plan, before any level exists. You say how many regular players should win at the first try:

```sh
godot --headless --path . --script res://addons/botcrowd/plan.gd -- plan=95x10,85x20,75x30,70x40 peak=10:20 help=0/3
```

This means 10 levels that 95% win, then 20 levels with 85%, and so on. Every 10th level is 20 points harder, and the plan is tried twice: without help, and with a level getting 3 points easier after each loss in a row. The answer shows how often beginners, regular players and experts have to try, where they get stuck and how long it all takes.

The ideas of a question side by side:

```sh
godot --headless --path . --script res://addons/botcrowd/contest.gd -- cards=res://library/puzzle/difficulty
godot --headless --path . --script res://addons/botcrowd/grow.gd -- cards=res://library/idle/character-growth
```

All of them write their table to `botcrowd_out/`. Every option is listed at the top of the script.

## What a card must have

- One idea per card, at `library/<genre>/<question>/<idea>.md`.
- At the top: `title`, `checked` (the day you checked the sources), and if there are any, `example_games` and `model`.
- The parts **How it works**, **Good for**, **Watch out for** and **Sources**.
- A numbered source for every claim about a real game. Prefer developers and official pages, and say when it is a community wiki.
- Your own words. Do not copy text, pictures, code or data files from the games.
- If a claim comes from our model, say "in our model".

A model is a subclass of [`BotcrowdGrowth`](../addons/botcrowd/growth.gd) or [`BotcrowdChallenge`](../addons/botcrowd/challenge.gd), usually under 100 lines. Mark which numbers come from a source. The rest are guesses.

Check your card before you open a pull request:

```sh
godot --headless --path . --script res://library/check.gd
```
