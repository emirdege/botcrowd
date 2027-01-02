---
name: test
description: Test a Godot game. Use when it crashes, leaks, loses progress or slows down, before showing it to others, or when someone wants it playtested with simulated players for levels that are too hard, broken, stuck or pay-to-win.
---

# Test

**A test means that bots played.** Reading the code gives you suspicions. That is useful, but the person could have had it without this command, and it never stands in for the bots. So:

1. Every topic they chose gets its own tool from the table below, and it runs to the end **before you write the first finding**. If they ask for everything, or name several topics, that is every one of them. Start `survive.gd` in the background at once, and read the code while it plays.
2. Your own short script may check a suspicion afterwards. It does not replace the tool, also when you are already sure what is wrong: the bots look for what you did not think of.
3. Each tool writes a line into `botcrowd_out/played.txt` when it is through. Read this file before you report. **The report begins with what played**, one line for each chosen topic, taken from there: "Money: goals.gd, 72 players, 3 findings". Is there no line for a topic, the report says in its place: "**No bot played this.** What I say about it comes from reading the code", and why.
4. Say at each finding where it comes from: **measured by bots**, **tried by my own script**, or **read in the code**.

If a tool fails, read its first error, correct the adapter and try again, up to three times. Then go on with the others and say it as in 3.

These tests answer different questions. None of them costs tokens while it runs.

- **Does it survive?** `survive.gd` needs no preparation. Do it first, for every game. Section 0.
- **What makes it slow?** `speed.gd` needs no preparation either. Section 0.
- **Everything, overnight.** `night.gd` runs all the tests and goes on with other random players until the morning. Section 0.
- **Is it fair, and how does it feel?** Simulated players (novice, impatient, expert) play the game thousands of times. Your work is to write one adapter file for this game and to explain the results. Sections 1 to 6.

## First: what do they want to know?

If the person already said it ("it crashes", "is level 5 too hard", "is my shop fair", "it stutters"), do not ask. Start with that.

Otherwise look at the game for a minute, then ask **one** question, in their language, before any bot plays: "What do you want to test in your game?" More than one answer may be chosen. Offer the three that fit this game best, in its own words ("Do the coins of the harbour add up?"), and always "I don't know, you choose". Name the others in the question, so that they can write them in:

| They choose | What you run | What it can say |
|---|---|---|
| The levels | sections 1 to 5, for levels that stand out also `try.gd` | sudden jumps, far too easy, nobody finishes it |
| The money and loopholes | `goals.gd`, section 5b. For idle games also `idle.gd` | money from nothing, a reward given again, something skipped, money that piles up or is short, pay walls, a product that helps nobody |
| The fights | `dodge.gd`: its first lines say which small adapter it needs. Use the game's real enemy and the player's real speed | attacks that somebody slow cannot run away from, and how much earlier the enemy has to stop following |
| The choices | `choice.gd`, section 5 | options that change nothing, or that are never worth it |
| The story | `story.gd`. Write `botcrowd_story.gd` after the comments in `story_adapter.gd`; every function calls the game's own rules | scenes that nobody can reach, places where the story cannot go on, choices after which nothing is ever different |
| Is it sturdy | `survive.gd`, `speed.gd`, section 0 | crashes, broken saves, interruptions, slow moments |
| The screen | `screens.gd`, `touch.gd`, see `/botcrowd:ui` | buttons cut off, wrong touches |
| I don't know | `survive.gd` at once. Then choose the two with the most at stake in this game, say why in one sentence each, and go on without another question | |

Whether a story is good (`story.gd` only walks its ways), whether the game is fun, and how it sounds is nothing that bots can measure. If they ask for that, say so, and give your own opinion as an opinion.

**End every report with what was not tested**: the rows of this table that you left out, levels that no bot reached, and everything that only a person can judge.

The engine is in `addons/botcrowd/`, two folders above this file. A complete example is in `example/`. To connect a game, read only `adapter.gd`, `realtime_adapter.gd`, `goals_adapter.gd` or `story_adapter.gd` there and the top comment of the tool you start. **Do not read the code of the tools** (`goals.gd`, `run.gd`, `runner.gd`, `realtime.gd`, `alone.gd`): it is long, stays in the conversation until the end, and answers nothing that these files do not.

## 0. Does it survive?

Look in the code first for what a random player must not touch: real purchases, ads, analytics, online scores. The game sees the environment variable `BOTCROWD` and can switch these off. Copy `addons/botcrowd/` into the game's `addons/`, on a branch or in a copy, then:

```
godot --headless --path GAME --script res://addons/botcrowd/survive.gd
```

It plays two minutes at random, starts the game 20 times, sends the signals of a phone call and the back button, launches it again with the same save, and then with every save file emptied and cut in half. It uses a save of its own.

For each finding, open the named line and explain it before you call it a bug. Repair only what the person agreed to, and run the same command again. Useful to know:

- A finding about "objects more after every new start" is not proof. Something that is kept on purpose, such as a pool, looks the same.
- "Resumed function after await, but class instance is gone" matters only if the player can leave the scene at that moment.
- "WARNING the progress is gone" means that the game runs, but one damaged file costs the player everything. Tell the person, although the last line says that nothing crashed.
- "The random player made no progress" means that this was not tested, so do not call the save safe. Get a save with real progress, from the person or from a player you write yourself, and run again with `save=FILE`. The file is only copied.
- A crash that is gone with `window=yes` came from the missing screen, not from the game.
- "Passed" means that this run found nothing. The time per frame is from this computer without drawing. It can show that a change made the game slower, never that it runs well on a phone.

**If it stutters or gets hot**, run `speed.gd` in the same way. It plays, goes back to the busiest moment and switches each script off for an instant, so you see what each one costs. It also names single slow frames, draw calls and the largest pictures. Start with the largest number and leave the rest alone. Before you change code, read why the work happens in every frame: many nodes that each look at all the others, `queue_redraw()` for a picture that does not change, `load()` in the middle of play. Run it again afterwards, on the same computer with nothing else running, and give both numbers. Never turn them into a frame rate on a phone.

**For a whole night**, ask whether the computer may stay on and tell the person to switch off its sleep mode. Then:

```
godot --headless --path GAME --script res://addons/botcrowd/night.gd -- hours=8 go="Play>Pause"
```

Try it with `hours=0.02` first, so that it does not stop on a small thing after five minutes. It stops earlier if 60 rounds in a row found nothing new. In the morning read `botcrowd_out/night.md`. "Seen in 3 of 200" is a rare bug, and the last column plays it again. Explain the few that matter, with their cause in the code, instead of passing the table on.

What it cannot know: whether the restored save holds the right things. Write a short script for this game that sets coins, level and one unlocked item, saves, starts again and compares.

## 1. Look at the game first

Read `project.godot`, the main scene's script and the files that hold the rules and the levels. Find out:

- How a level starts, and how the code knows it was won or lost.
- What the player does: steer all the time, or plan and then commit?
- What touches the outside world: saves, analytics, ads, purchases, online play. Check the autoloads too, because they run before the adapter does.
- Whether the rules live apart from drawing. If they do, the bots can think ahead.

If the game has no levels, treat each wave, seed or difficulty setting as a level. For an endless game, set a goal, such as 40 pieces placed. If neither adapter type fits, say so and stop. Online multiplayer and games won by reading text do not fit.

## 2. Set up

Copy `addons/botcrowd/` into the game's `addons/`. Work on a branch or a copy, and do not change the game's own code without asking. Godot 4.5 or newer is needed. Use the version named in `project.godot`; another one can rewrite the project's `.import` files, so check `git status` after the first run.

**Keep test runs away from real services.** Find a switch that already exists, or turn things off in `start_game()`. The launcher sets the environment variable `BOTCROWD`, so with permission an autoload can skip its network code when `OS.has_environment("BOTCROWD")`. Set it yourself on the first command as well, as shown below. If analytics or purchases cannot be turned off, ask before running. On Linux, `unshare -rn` in front of the command cuts the network completely.

Saves go to a separate folder on their own (checked on Linux; on Windows and macOS make sure that the real save did not change).

## 3. Write `botcrowd_adapter.gd` in the game's root

`addons/botcrowd/templates/` has three small games with an adapter each: `match3` (one move after another: also cards, merge, tiles), `platform` (Godot's own physics) and `idle` (goes on while nobody plays). Copy the closest `adapter.gd` and change the lines marked "YOURS". Write the first line exactly as shown; the launcher reads it to pick the mode.

**A first result within minutes, then better.** Begin with the simplest adapter that plays by the real rules: a rough `judge()` or `decide()` of a few lines. Let a few players play (`n=2`), look where they fail for a silly reason, and improve that. Do not work out perfect solutions or tables for every level first: real people do not play perfectly either, and it takes longer than the whole test. An exact answer is worth it later, for one level that a finding is about. The same goes for `botcrowd_goals.gd` in 5b.

**Before any bot plays**, run this until it finds nothing. Repair the first problem and run it again:

```
godot --headless --path GAME --script res://addons/botcrowd/check_adapter.gd -- adapter=res://botcrowd_adapter.gd
```

"not checked" is not "fine": look at that function yourself.

**An idle, clicker or tycoon game:** `extends BotcrowdIdleAdapter`, then run `idle.gd` instead of `run.gd` and read `botcrowd_out/idle/idle.md`. It shows how long nothing new comes and how far paying players are ahead. It says nothing about who stays or what the game earns.

**Steering all the time** (runner, shooter, platformer, flying): `extends BotcrowdRealtimeAdapter`. Read `addons/botcrowd/realtime_adapter.gd` for the functions and `addons/botcrowd/templates/platform/adapter.gd` for a pattern. For a finger, use `press()` and `drag()` in `act()` instead of `hold()`. The real scene runs and the bots send ordinary input events.

- `sense()` must return a copy, not the live object.
- `decide()` is what a perfect player would do. Do not add mistakes or delay; the engine does that. But keep the distance from danger that a careful person keeps, and write it as `40.0 * p.care`, whatever the unit. The number is your guess, and it can change the losses many times over: with a wide distance nobody loses and a hard level looks easy. So `run.gd` tries other distances too, up to 25 times yours. `decide()` has to cope with that: if there is no room for so much, aim for the middle of what is free. `check_adapter.gd` says when `p.care` changes nothing.
- Write `predict()` and `imagine()` whenever the rules can be stepped without the scene. Without them bots react late, oversteer and make fair levels look unfair.
- For levels with a route (platformers, mazes), `decide()` first needs the way to the exit. Work it out once per level from the tile map and the jump height, and let `progress()` measure the share of that route already done, not the x position.
- If the game changes scenes itself, return `null` from `start_game()`, change the scene in `begin_level()` and answer "wait" in `state()` until it is there.
- In games where something is picked up, aimed or dragged, let players sometimes touch it and let go again without dragging, and count how often the game takes that as a move. Say in the report how often you made them do it, because that number is yours.
- Control goes to the game only through `press`, `drag`, `hold` and `release`. Use `hold("jump", true)` for keyboard and gamepad games. Never set the game's variables to win.

**Plan, then commit** (puzzle, turn based): `extends BotcrowdAdapter`. Read `addons/botcrowd/adapter.gd`. `judge()` says how close a plan looks to solved, and `commit()` must use the game's real rules.

### If the game sells something

Every game sells different things, so describe this game's own shop. Look for coins or gems, lives or energy, hints, upgrades, cosmetics, rewarded ads, coin packs and one-time unlocks. Tell the person in a few lines what you found and what you will leave out, then write a subclass of `BotcrowdEconomy` (see `addons/botcrowd/economy.gd`) inside the adapter and return it from `economy()`. The end of `example/botcrowd_adapter.gd` shows one.

- `offers()` lists only what the shop would show at that moment, with the daily limits the game has.
- `buy()` calls the function the game itself runs **after** a purchase or an ad has gone through. Never call the store or the ad SDK, not even in test mode.
- Read prices from the game's data. If real-money prices exist only in the store, ask for them, or use round numbers and say so in the report.
- `new_player()` must empty the save, coins included.
- Games without a shop leave `economy()` alone, and that part of the report disappears.
- Change the spending types with `spenders()` if this game's players are different.

## 4. Run small, then large

```
BOTCROWD=1 godot --headless --path GAME --script res://addons/botcrowd/run.gd -- n=1 to=3
```

This is the way to write it on Linux and macOS. In PowerShell it is `$env:BOTCROWD=1; godot ...`, in the old Windows command line `set "BOTCROWD=1" && godot ...`.

A player counts as stuck after 20 seconds without progress. If one lap or a long wait in this game takes more, raise it with `stuck=60`.

Fix script errors and "frozen" reports first; those are usually adapter mistakes. Then check the bots themselves with `n=1 personas=machine` (real-time games only). The machine has no delay and no shaky hands. **If it cannot finish a level, suspect the adapter before the game.**

When that works, run everything by leaving out `n` and `to`. This compares levels. Then, if the game has a shop, run `mode=journey`. It sends new players from the first level on, with four spending types that otherwise have the same luck: never pays, watches ads, pays a little, pays a lot.

A run uses half of the CPU cores at low priority. Options are listed at the top of `run.gd`.

## 5. Read the results

Read `botcrowd_out/summary.md`. It is short on purpose. Do not read the `.jsonl` files whole; filter them for one level when you need detail.

Before telling the person that a level is bad:

1. Look at the level data at that spot. Is there something there that explains it?
2. Run that level again with other settings, for example `set=error:0.12` or `set=lookahead:0.9`. If the finding disappears, it was about the bot. If the numbers are exactly the same as before, that setting is not used by this adapter and the check proves nothing, so try another one, for example `set=reaction:0.15` or `seed=2`.
3. Say which findings held up and which did not.

For the shop, answer these from the summary:

- Do players who never pay get stuck somewhere that paying players pass? That is a pay wall, and the person should know even if they did not ask.
- Does paying help at all? If both get equally far, the shop may be selling something nobody needs.
- What did nobody buy, and are coins piling up with nothing to spend them on?

These need many players. With fewer than about 8 for each pair (`n=8`), differences are mostly luck.

**How a jump is found.** Besides the usual players, climbers play every level of a real-time game. After each win their hands get less steady, or they decide more rarely, or they see everything later; after each loss it gets better, until they lose about half of the time. The report compares how much each level forgives: "only 49% of the unsteadiness" means that a hand may shake half as much there as on the levels beside it. The losses of the usual players still depend on your distance from danger, so do not compare those between two adapters. "Could not measure" means that nothing is known about that level, not that it is fine. With climbers a run takes about twice as long, and much longer in a game whose levels differ a lot; `climb=no` leaves them out.

**When the report names a level** (a sudden jump, far too easy, nobody finishes it, only paying players get past), do not guess the repair. Add `knobs()` and `turn()` to the adapter, with the three or four values that shape a level and which direction is easier. If the levels are a `const`, `turn()` cannot change them: ask before you make them a `var`. Values listed as "out of line" are only suspects. Then:

```
godot --headless --path GAME --script res://addons/botcrowd/try.gd -- adapter=res://botcrowd_adapter.gd level=5
```

It tries the values and checks the best one with other players. Show the person both numbers and ask before you change the game. If it says that the cause is unclear, say so too, and look at the level yourself. Ask first whether the level is meant to stand out: a boss may be hard.

**If the player chooses something** (a hero, a tower, a road, an upgrade that rules out another), ask whether the choice matters. Name it with `choices()` and `choose()` in the adapter, then:

```
godot --headless --path GAME --script res://addons/botcrowd/choice.gd -- adapter=res://botcrowd_adapter.gd
```

The same players take each option. It says when the options play the same, or when one is never worse than another. It only compares difficulty, and the reward if the adapter tells it (`reward` in `outcome()`, or in what `commit()` returns). So before you call an option useless, look in the code for what else it gives. When it says that every player had exactly the same game, look at `choose()` first.

**If they have numbers of real players** for each level (people who started, people who finished, lost tries), save them as a CSV and run `calibrate.gd` with `data=`. Its first lines explain the table. It says how well the bots' order of difficulty agrees with real people and where it does not. Ask for sums only, never for names or device numbers. Pass on its warnings about few levels and few people. Use the `scale=` it suggests only if it says that this holds on other levels too, and say that the bots were fitted.

## 5b. The money, and who looks for loopholes

`goals.gd` lets players loose on the economy who want different things: some look for loopholes, some want to get far without effort, the others just play. What they want and how well they play are separate, and each plays alone. It needs a file `botcrowd_goals.gd` in the game's root. Do not write it from nothing: the first command below reads the code and writes a draft, with every function that moves money and the lines that prove it. Answer the lines marked ASK, and play a level through the game's own round. The second command tries each action once and says in seconds what is still wrong, also the real prices. Then let the players in with the third:

```
godot --headless --path GAME --script res://addons/botcrowd/goals_draft.gd
godot --headless --path GAME --script res://addons/botcrowd/goals_draft.gd -- check=res://botcrowd_goals.gd
godot --headless --path GAME --script res://addons/botcrowd/goals.gd -- adapter=res://botcrowd_goals.gd
```

- **Every** place where money is added or taken belongs into `actions()`. The draft lists in `left_out()` the places it found no action for. Look for more that it missed, for example money with an unusual name (`money=NAME`).
- If the check says that an action is slow, repair that first. The players do hundreds of actions each. `chance()` in `goals_adapter.gd` plays a slow round a dozen times and remembers how often it was won.
- `once` and `limit` are what the game promises the player, from its texts and its design. If you copy them from the code, a reward that the code gives twice looks fine.
- `act()` calls the game's own function for it, never your own version of the rule. A level is played by a simple chance only if the real round cannot be run, and then say so in `left_out()`.
- **One action for each way.** If a reward can be taken from the list and from the shelf, those are two actions with the same text in `once`. An action that tries one way and then the other hides the broken one. In one large game the players missed a double payment because of that.
- Give every game that saves a `"leave"` action: save with the game's own function, make a new game object, load into it. Everybody then closes the game now and then, and whatever is less afterwards is a finding. That replaces a save test of your own.
- Something that is exchanged for money is `"kind": "sell"`, also a second kind of money.
- Put everything except money into `state()`: a purchase that is missing there looks like money from nothing.

Every finding says how many players found it and with which goal, the shortest steps that show it, and, where one value is enough, a change that was tried. A finding whose steps did not show it in a new process is not in the report. Play the steps yourself in the code before you pass one on: an adapter can be wrong too.

In your answer keep two things apart: **Measured** (what the report counted, with its numbers and steps) and **What I think of it** (why it matters for this game, and what you would do). A rewarded ad or a shop that sells comfort is no mistake by itself.

## 6. Report

Write the page in their language: `lang=tr` for `run.gd`. For a language that is not in `addons/botcrowd/words/`, copy `tr.json` out of there, translate it and pass it as `lang=res://words.json`. `summary.md` stays English, it is for you.

Give the person the path of `botcrowd_out/report.html` and at most three places worth a look, with numbers. Then tell them what the crowd went through, because that is what they will remember:

- **Who reacted how.** Compare the kinds of players on the same level: "Novices give up at level 2, experts do not even notice it." The diaries in the summary give one player of each kind. Quote one line and say that it is filled with measured numbers.
- **Why they lost.** "Saw it when it was already too late" asks for another repair than "still had a way out, but did not make it". "Thought their way was safe" only says that the bot's own plan had no warning; look at the spot before you call it a hidden danger. Give the repair for this game, in its own values.
- **What a change did.** After a repair, run the same options again with `before=res://botcrowd_out out=res://botcrowd_out/after`. The report then shows both faces for every player and level. Say also who is worse off now. A repair that only makes everything easier is not always a good one.

The moods follow rules that we made up, written in the report. Do not present them as feelings of real people. "Why they lost" needs `imagine()` in the adapter; without it that part is missing.

## 7. Leave one command behind

Connecting the game was the expensive part. Use it again: after every change one local command, without you, says what the change broke. Do this whenever the person goes on working on the game, and always when they ask for it. It plays on their computer and costs no tokens.

1. Name the tests that should be played each time. The economy and the levels both, if the game has both: a change in a price can make a level too hard.
2. A test of your own only where a rule that matters stands in `left_out()`: `res://botcrowd_own.gd`, `extends SceneTree`, at most 80 lines. It uses the game's real rules, prints what is wrong and ends with `quit(1)`, or `quit(0)` when all is well. Not for saving (the `"leave"` action), not for reaching every level, rewards, prices and balance (`goals.gd` and `run.gd` play those), and not for every button. In two large games such a test of 600 to 900 lines was the most expensive part of the connection. It runs beside the player's save: give it a file of its own.
3. Play the good state once, **as soon as the adapters pass their check** (`goals_draft.gd check=`, and `run.gd` with `n=1 to=3`). Do not play the whole `goals.gd` and `run.gd` before it: this is that run, and their reports are in `botcrowd_out/again/good/0`, `1` and so on. Leave `n=` out. The command measures how slow this game is, chooses the number of players itself and writes it down. Never look for that number by playing again and again. Problems that are already there are kept as known:

```
godot --headless --path GAME --script res://addons/botcrowd/again.gd -- "tests=goals.gd adapter=res://botcrowd_goals.gd; run.gd adapter=res://botcrowd_adapter.gd; survive.gd; res://botcrowd_own.gd"
```

   When a test fails here, repair that one and play it **alone** until it is right. Then this command once more.
4. One try before you hand it over, with a price and a value of a level changed a lot. Write them into `botcrowd_try.json` as `[{"file": "data/shop.json", "old": "...", "new": "..."}, ...]`, each old text exactly as it stands there once. The command makes the copy, plays and cleans up by itself:

```
godot --headless --path GAME --script res://addons/botcrowd/again.gd -- try=botcrowd_try.json
```

   **One try is enough.** Do not build copies with mistakes yourself, and do not play the finished command again to be sure: that took sixteen of forty-one minutes in a large game. If the try misses one of the two, say so to the person instead of adding tests until it shows.
5. Give the person the short command with the full paths, `... --script res://addons/botcrowd/again.gd`, and these four sentences in their language: **WORSE** is a problem that was not there before. **CHANGED** is different, and only they know whether they wanted it. If they did, `-- accept=yes` makes it the new good state. **NOT TESTED** is a level, a product, a rule or a reward that is new in the game and that no simulated player met: call you, so that the adapter learns it.

When a change gives a function another name, the adapter has to follow, and the command then says **NOT PLAYED**. That is the moment to call you again.

When you are called because of **NOT TESTED**: teach the adapter exactly the things on the list, by reading them from the game's data where that is possible, so that the next new one is played by itself. Play the command again. What is still on the list is not tested, and you say so by name. Never say that all is well while something stands there, and do not use `accept=yes` to make it quiet: it stays on the list anyway.

Always say that these are simulated players whose settings are guesses. Compare levels with each other. Never say "40% of your players will quit here", and never turn the spending numbers into expected income or a share of players who will pay. Do not suggest making the game harder to sell more. The bots cannot judge fun, art, sound, or whether a new player understands what to do.

Do not commit `botcrowd_out/`.

**Leave a tidy game.** If you copied `addons/botcrowd/` into it and nobody wants to go on testing there, take it out again. The first call only says what would go, `do=yes` does it, and `keep=` moves the adapter to a folder outside for the next time:

```
godot --headless --path BOTCROWD --script res://addons/botcrowd/tidy.gd -- game=GAME keep=FOLDER
```

`BOTCROWD` is the full path of the botcrowd folder. The results in `botcrowd_out` go too, so give the person the report first, or copy it.
