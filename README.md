<div align="center">

<img src="docs/logo.svg" width="96" alt="">

# Botcrowd

**A crowd of simulated players for your Godot game, and the commands to repair what they find.**<br>
They play hundreds of rounds in minutes, tell you where and why they lost, and Claude does the rest: difficulty, looks, phone screens, saves, stores.

[![Checks](https://github.com/emirdege/botcrowd/actions/workflows/checks.yml/badge.svg?branch=main)](https://github.com/emirdege/botcrowd/actions/workflows/checks.yml)
[![Godot 4.5+](https://img.shields.io/badge/Godot-4.5%2B-478cbf?logo=godotengine&logoColor=white)](https://godotengine.org)
[![License: MIT](https://img.shields.io/badge/license-MIT-2ea44f)](LICENSE)
[![Claude Code skill](https://img.shields.io/badge/Claude_Code-skills-d97757)](skills)

[Try it](#try-it-in-a-minute) · [Install](#install) · [Commands](#the-commands) · [From a wish to a game](#from-a-wish-to-a-game) · [Is it fair?](#is-it-fair) · [Does it survive?](#does-it-survive) · [Looks and screens](#looks-and-screens) · [Briefs](#from-an-idea-to-briefs) · [Around the game](#around-the-game) · [Limits](#limits) · [Contributing](CONTRIBUTING.md)

**English** · [Türkçe](docs/readme/README.tr.md) · [Deutsch](docs/readme/README.de.md) · [Español](docs/readme/README.es.md) · [Português (Brasil)](docs/readme/README.pt-BR.md) · [हिन्दी](docs/readme/README.hi.md)

<img src="docs/demo.gif" width="800" alt="42 simulated players fly through level 2 of the example game. All 14 novices, 12 of 14 impatient players and 4 of 14 experts crash into the same wall.">

<br>

<sub>42 bots on their first try at level 2 of the <a href="example">example game</a>, drawn from recorded flights. The narrow gap is there on purpose. The bots found it.</sub>

</div>

## Try it in a minute

You need [Godot](https://godotengine.org/download) 4.5 or newer. No Claude for this part:

```sh
git clone https://github.com/emirdege/botcrowd
cd botcrowd
godot --headless --path . --import
godot --headless --path . --script res://addons/botcrowd/run.gd
```

A few seconds later, open `botcrowd_out/report.html`:

<img src="docs/report.png" width="800" alt="Report of the example game. Nobody finishes level 6, and every loss in level 2 happens at the same spot.">

Two of the six levels are wrong on purpose: level 2 has a sudden narrow gap and level 6 cannot be finished without buying a shield. Open the project in Godot and press play to try them yourself.

## Install

With [Claude Code](https://claude.com/claude-code), start this in your game's folder:

```sh
claude --plugin-dir /path/to/botcrowd
```

A new game begins in an empty folder: say what you want to make. In a game that exists, Claude copies `addons/botcrowd` into your project when it needs it. To use the tools without Claude, copy that folder yourself. All `godot` lines below are meant to be run in your game's folder after that.

> [!TIP]
> On Windows, Godot is usually not found by the name `godot`. Tell Claude where your `Godot_v4..._console.exe` is, and use its full path in the commands on this page.

## The commands

Say what you want in your own words. Claude picks the command, or you type it.

| Command | You say | You get |
|---|---|---|
| `/botcrowd:start` | "I want to make a strategy game" "Where do I begin?" | A few questions about genre, theme and what you already have, a plan with the way through all screens and how it earns, and a first version that bots have played |
| `/botcrowd:test` | "Is it too hard?" "It crashes sometimes" "It stutters" | Simulated players and what each one went through, restarts, phone calls and broken saves with the line that failed, and what each script costs |
| `/botcrowd:ui` | "It looks wrong on my phone" | Every screen at five phone and tablet sizes, measured, repaired and measured again |
| `/botcrowd:look` | "It works, but it looks boring" | A finished new look and feel in your own game, and keys to compare versions while you play |
| `/botcrowd:mobile` | "Save the progress" "What is still missing?" | Saving, touch, pause on calls, sound, settings, translations, ads and more, built into your game and tried there |
| `/botcrowd:design` | "I have an idea for a game about night fishing" | Similar games and how they solved it, a brief, and a first version you can play |
| `/botcrowd:brief` | "Plan the whole game" "Write me a Blender prompt for the hero" | A plan and briefs for characters, animations, maps, screens, effects and sounds that share the same numbers, and a check of every model, sprite sheet and sound that comes back |
| `/botcrowd:release` | "Can I put it on Google Play?" | Your settings compared with the stores' rules, repaired, and a build to try |

<div align="center">

<img src="docs/garden.webp" width="850" alt="Three screens of a small phone game about picking flowers. Before: grey boxes, overlapping buttons and text that can hardly be read. After: a seventies seed packet with a striped sun, drawn flowers that turn into coins, and a clear shop.">

<br>

<sub>A <a href="showcase/coin-garden">small game with mistakes made on purpose</a>, and <a href="showcase/coin-garden-repaired">what Claude made of it</a> with test, ui, look and mobile. Apart from two free fonts, everything you see is drawn in code. The numbers come from the same tests before and after.</sub>

</div>

### Three hidden mistakes

We hid three mistakes in a small puzzle and did not tell botcrowd. A separate Claude with these commands found all three in 5 minutes, and four more that we had not noticed ourselves. One of the three:

<div align="center">

<img src="docs/tap.webp" width="600" alt="Two phones side by side. A short tap on a scrap sews it onto the quilt on the left. On the right, after the repair, it goes back into the basket.">

<br>

<sub>259 of 300 first taps were taken as a move, 0 after the repair. <a href="showcase/scrap-quilt">What it found, how, and what this trial does not show</a>.</sub>

</div>

## From a wish to a game

"I want to make a strategy game" is enough to begin. `/botcrowd:start` asks for the genre, for what you already have or imagine, and how the game should earn. Then it builds a first version, and these tools do the parts that are the same in each game or easy to get wrong:

- **The way of the player, checked before it is built.** [`journey.json`](library/journey/README.md) says which screen leads where, what happens in the first minutes, what waits for people who stopped, and the rules for ads or a shop. `journey.gd` names dead ends and things the stores forbid, and plays a week with four kinds of people.
- **The same file runs the game.** [`parts/shell.gd`](parts/shell.gd) makes home, results, levels, shop, places for ads, settings, saving and the welcome after days away from it. The shop and the ads only pretend until you connect real ones.
- **Levels chosen by simple players.** `rounds.gd` tries many seeds and keeps those that can be won, get harder, and are not won by one habit.
- **Your words into terms.** `terms.gd` finds the professional term and a prompt for "the boss should look powerful" among 426 terms, in English, Turkish, German, Spanish, Portuguese and Hindi. Most of the prompts have not been tried yet, and the answer says which.
- **One file to show.** `one_file.gd` turns the game into one HTML file that opens with a double click.
- **A file for an Android phone.** `apk.gd` makes an APK to try the game on, or says in plain words what is missing for it.

Does it help? We gave the same requests to Claude with and without it, and three other Claudes judged each pair without knowing which was which. The first version of the command lost both requests, 0 to 6 votes. After repairs it won three of four: a strategy game 3 to 0, a card game 2 to 1 and a village bakery 3 to 0, and lost a radio repair shop 0 to 3. The strategy and card games had been used to repair it, the bakery and the radios were new. Most wins were narrow. People have not judged it yet.

## Is it fair?

You have played your own levels a hundred times, so you can no longer tell which ones are too hard. Botcrowd plays every level with many players of different skill and shows you where they lose. It does not replace playtesters. It tells you where to look first.

<div align="center">

<img src="docs/crowd.webp" width="800" alt="A table of twelve simulated players and six levels. Each cell shows two faces, before and after a change. In level 2 the unhappy novices become content, while two impatient players do slightly worse. In level 6 everybody stays unhappy.">

<br>

<sub>One gap in level 2 was made wider. Left face before, right face after, the number is the losses until the player would stop. Novices are much happier, two impatient players lost more often, and level 6 is still broken. Twelve of the 24 players are shown.</sub>

</div>

Up to eight players of each kind keep a diary, and the report says why each kind of player lost:

> **Bora, novice**, level 2: "Wall at 31%. When I saw it, 0.3 s before, it was already too late. The same spot, 7 times in a row. That is enough, I would stop playing."

No AI writes these lines. They are filled with what the bot measured: when it first saw the wall, and whether there still was a way out. The mood follows [a few open rules](addons/botcrowd/diary.gd) that we made up, so compare moods and do not read them as real feelings.

- **Different kinds of players.** Novices react late, impatient players take risks, experts look ahead.
- **Players who pay and players who do not.** See whether free players hit a wall that money opens, and which shop items nobody wants.
- **Your real game.** In real-time games, bots play your own scene through ordinary input events.
- **No AI calls while playing.** Bots are plain GDScript, so a thousand runs cost no tokens.
- **Light on your computer.** No window and no graphics card. It uses half of your CPU cores by default.
- **Repeatable.** The same command with the same seed gives the same result, so you can compare before and after a change.

### What should I change?

The report names levels that suddenly get much harder, levels that are far too easy, levels that nobody finishes and levels that only paying players get past. If your adapter names the values of a level (`knobs()`, for example the width of the gaps), it also lists those that are out of line with the levels beside it. That is a suspicion, not yet the cause. `try.gd` plays the level with other values, picks a change that is enough (the smallest, or the one that comes closest when the level stands out only by how little it forgives) and checks it with players who did not choose it:

```sh
godot --headless --path . --script res://addons/botcrowd/try.gd -- adapter=res://botcrowd_adapter.gd level=5
```

It never changes your files, and it cannot tell whether the level is still fun.

**How often is it right?** [We built an exam](example/exam/README.md): small games with exactly one mistake each, and healthy twins. On 27 unseen games for each mistake, the bots found every impossible level, every level that was far too easy, 25 of 27 sudden jumps, 25 of 27 choices that do not matter and 24 of 27 pay walls. Nearly all they missed was mild. None of the 27 healthy games was called broken. For the 9 strongest jumps, `try.gd` found a value that worked each time. They are two tiny games of our own, so the shares say little about yours. In [five other small games](example/guess/README.md) that the bots had never seen, they found the jump in four and missed it in the fifth.

### How it works

```mermaid
flowchart LR
    G[Your game] <--> A[Adapter<br>written for your game]
    A <--> B[Bots<br>novice, impatient, expert]
    B --> R[Report<br>where players lose]
```

The **adapter** is the only part written for your game. It tells the bots how a level starts, what a player can see, and what a perfect player would do next.

The **engine** turns that perfect player into believable ones by adding late reactions, shaky hands and limited foresight:

| | Novice | Impatient | Expert |
|---|---|---|---|
| Reaction time | 0.30 s | 0.22 s | 0.16 s |
| Notices trouble ahead by | 0.5 s | 0.5 s | 1.2 s |
| Shaky hands | a lot | some | a little |
| Takes risks | rarely | almost always | often |

These are the numbers for real-time games. All of them live in [one file](addons/botcrowd/personas.gd). [Where they come from](library/players.md), and which are only guesses.

### Paying and not paying

Tell Botcrowd what your game sells and it also sends players with different wallets through the game, from the first level until they leave:

```sh
godot --headless --path . --script res://addons/botcrowd/run.gd -- mode=journey
```

| | Watches ads | Pays real money |
|---|---|---|
| Never pays | sometimes | never |
| Watches ads | almost always | never |
| Pays a little | sometimes | when stuck, up to 2 small packs |
| Pays a lot | rarely | most of the time it helps |

The report compares how far each type gets, how long they wait, what they buy and what nobody buys.

Every game sells different things, so the shop is part of your adapter: coins, lives, hints, upgrades, cosmetics, ads, packs, or none of these. **No real store or ad network is ever contacted.** The bots use your game's own rule for "the purchase went through". The results are for finding unfair spots, not for predicting income.

### Thirty days of an idle game

`idle.gd` plays an idle game by its own rules for 30 days with four kinds of people, who come once a week or four times a day. It puts those who never pay, those who watch ads and those who pay side by side, and says when each new thing is reached and how long nothing new comes. Nobody in it gets bored or feels pressed, because we have no measurements for that. So it does not say who would stay.

### Money and loopholes

`goals.gd` plays the economy of a game with people who want different things. Some look for loopholes, some want to get far without effort, the others just play. It finds money from nothing, a reward that is given again, something that is skipped, money that piles up or is short, a pay wall, a product that helps nobody, and progress that is lost when the game is closed. Each finding comes with the number of players who found it and the shortest steps that show it, played again in a new process. Where one value is enough, it says which one to change and how far.

```sh
godot --headless --path . --script res://addons/botcrowd/goals.gd -- adapter=res://botcrowd_goals.gd
```

It needs a [small file](addons/botcrowd/goals_adapter.gd) that says what can be bought, sold and claimed. `goals_draft.gd` writes the first version of it out of your game's code and checks the finished one. [How often it is right, and what it missed](example/goals/README.md).

### A story that branches

`story.gd` walks every way through a story. It finds scenes that nobody can reach, places where the story cannot go on, and choices after which nothing is ever different. Choices that change only the next lines are listed and are no mistake. When the time is too short for every way, it says what is not known.

```sh
godot --headless --path . --script res://addons/botcrowd/story.gd -- adapter=res://botcrowd_story.gd
```

It needs a [small file](addons/botcrowd/story_adapter.gd) that says where the reader is and what can be chosen. In one blind test it found 27 of 27 mistakes in three small stories, with no false alarm in 27 whole ones. Larger stories and real games are not tried yet. Whether a story is good is for people to say.

### After every change

Once a game is connected, one command without AI plays its tests again and says what the last change broke:

```sh
godot --headless --path . --script res://addons/botcrowd/again.gd
```

In [a trial with two large games](example/again/README.md) it caught 5 of 5 broken updates without a false alarm. Plain Claude, asked after every update, did the same. With the connection counted, botcrowd needed 90 minutes and Claude 44, for about the same price. When does the connection pay off? We calculated that from these numbers, we did not measure it: in one game from the 7th update on in price and the 12th in time, in the other from the 5th and the 22nd. The calculation leaves out what it costs to bring the connection up to date when a change alters the game's rules.

**In a third large game, never seen before, it did badly:** it missed both broken updates out of five and said "nothing got worse". Connecting took 54 minutes and $3.65, our goal was 20 minutes and $2. So do not take a quiet answer as proof that nothing broke.

When a change brings a new level, product, rule or reward that the simulated players never meet, the command names it as **NOT TESTED** instead of saying that nothing got worse. It [named 11 of 12 such things](example/again/README.md#new-and-not-tested) in three small games it had never seen, so it can miss one.

### Your own game

Ask Claude: "Playtest my game with botcrowd". The [skill](skills/test/SKILL.md) tells it how to write the adapter, run the bots and check surprising results. By hand:

1. Copy `addons/botcrowd` into your project.
2. Write `botcrowd_adapter.gd` in the project root. Start from the [template](addons/botcrowd/templates) that is closest to your game: match-3 (also cards and other games with one move after another), platform, or idle. Each is a small working game with an adapter, and the lines to change are marked with "YOURS". There is a [longer example](example/botcrowd_adapter.gd) with a shop.
3. Try the adapter. This takes seconds and says in plain words what is wrong: a move that is not made, a copy that is not one, a game that is different each time, an end that never comes.

```sh
godot --headless --path . --script res://addons/botcrowd/check_adapter.gd
```

4. Run the bots, here or with one button in the Godot editor: turn on "Botcrowd" in Project > Project Settings > Plugins, and a panel appears at the bottom with Start, Stop and Open report.

```sh
godot --headless --path . --script res://addons/botcrowd/run.gd
```

> [!IMPORTANT]
> Turn off analytics, ads and purchases in your adapter first, or the bots will show up in your real numbers.

**Which games fit**

| Game | Fits | Adapter |
|---|---|---|
| Runners, flying games, arcade, platformers | Yes | [`BotcrowdRealtimeAdapter`](addons/botcrowd/realtime_adapter.gd) |
| Puzzles and turn-based games | Yes | [`BotcrowdAdapter`](addons/botcrowd/adapter.gd) |
| Idle, clicker and tycoon games | Yes, with `idle.gd` | [`BotcrowdIdleAdapter`](addons/botcrowd/idle_adapter.gd) |
| Story games, online multiplayer | No | |

<details>
<summary><b>Options</b></summary>

Add these after `--`, for example `-- n=20 from=3 to=6`.

| Option | Default | Meaning |
|---|---|---|
| `adapter=` | `res://botcrowd_adapter.gd` | Your adapter |
| `n=` | `8` | Players per personality on each level |
| `losses=` | `8` | Losses before a player gives up on a level |
| `from=` `to=` | all levels | Only these levels. The first is 0, and `to` is not included |
| `workers=` | half of the CPU cores | Games running at once |
| `minutes=` | `20` | Stop after this long and report what is there |
| `personas=` | `novice,impatient,expert` | Add `machine` for a player without mistakes (real-time only) |
| `set=` | | One value for every personality, for example `set=reaction:0.2` |
| `scale=` | | Every personality's own value times this, for example `scale=error:1.4` |
| `turn=` | | A value from `knobs()` for this run only, for example `turn=gap:4:120`: name, level (the first is 0), value |
| `shaky=yes` | | Also very unsteady players, a second way to find levels that are far too easy. `shaky=no` leaves out everybody who only measures (real-time only) |
| `climb=no` | | Leave out the players who measure how much each level forgives. Faster, but sudden jumps can then stay hidden (real-time only) |
| `climbers=0` | `2` | Let all who measure play every level. Otherwise two of each kind go first, and others look again where those saw a difference (real-time only) |
| `choose=` | | Everybody takes this option from the adapter's `choices()`, for example `choose=hero:archer`. `choice.gd` compares them all |
| `mode=journey` | | Players start at the first level and play on until they leave |
| `spenders=` | `free,ads,small,big` | Spending types for `mode=journey` |
| `seed=` | `1` | Another crowd of players |

Results go to `botcrowd_out/`: `report.html` for you and a short `summary.md` for Claude.

</details>

### Do real players find the same levels hard?

The bots are guesses. If you know how many real people started and finished each level, and how many tries were lost, put it into a table and ask:

```sh
godot --headless --path . --script res://addons/botcrowd/calibrate.gd -- data=res://levels.csv fit=error
```

```
level,started,finished,losses
1,850,820,95
2,820,700,610
```

You get how well the two orders of difficulty agree, with an interval, the levels where the bots are most wrong, and whether another value of a setting does better on levels that it was not chosen with. It takes into account that weak players leave first, warns when there are too few levels or people, and sends nothing anywhere. We have only tried it on artificial players, whose hidden setting it has to find: with 200 of them for each level, hands twice as shaky as today's were found in 40 of 40 trials, and today's value was left alone in 40 of 40. Smaller differences are mostly missed, hands half as shaky in 31 of 40 trials. With 30 people for each level it gave wrong advice in 5 of 40 trials where nothing had to change, and with 15% of all results recorded wrongly in 16 of 40.

## Does it survive?

Two warnings first. The random player presses every button it finds, so links, ads, purchases and analytics have to be off: check `OS.has_environment("BOTCROWD")` in the scripts that start them. And keep a copy of your own save. The tools give the game a folder of its own.

```sh
godot --headless --path . --script res://addons/botcrowd/survive.gd
```

A random player plays for two minutes. Then the game is started 20 times, interrupted by phone calls, launched again, and given save files that are empty or cut in half. If a broken save costs all progress without a word, it warns you. You get the errors, the lines and what was never freed. A game that freezes is stopped and reported.

**What makes it slow?** `speed.gd` plays to the busiest moment and switches each script off for an instant. On a test game that was slow on purpose:

```
at that moment, 1.47 ms for a frame, 83 nodes, 3 scripts at work:
   1.11 ms  res://enemy.gd, 80 in the scene
   0.37 ms  res://hud.gd, 1 in the scene
```

It also found 4018 draw calls in our own [small-knight](showcase/small-knight). Now there are 380, and the game looks the same.

**What happens in a whole night?** One command runs all of these, then goes on with other random players and writes one page for the morning:

```sh
godot --headless --path . --script res://addons/botcrowd/night.gd -- hours=8
```

It pays off for rare bugs. In the [broken test game](showcase/coin-garden), one short run missed the crash on the 25th flower. The night found it in 9 of 14 rounds, with the command that plays it again.

## Looks and screens

```sh
godot --headless --path . --script res://addons/botcrowd/screens.gd -- go="Play>Pause"
```

This touches your buttons as a finger would, measures each screen at five sizes and names what is too small to touch or read, too pale, cut off, overlapping, under the camera or out of reach below something invisible. Add `longer=1.4` to see what a longer language does to your texts. It works outside the visible screen. On Windows a small window can flash for a moment.

<div align="center">

<img src="docs/looks.webp" width="800" alt="A small platform game made of grey boxes. At the press of a key it becomes a living medieval manuscript where snails eat the words, then a night-time linocut print, while the same fight goes on.">

<br>

<sub>Versions side by side: Claude built both looks in code, with no image, font or sound files, and the keys switch them during play. <a href="showcase">Play it yourself</a>.</sub>

</div>

For ideas, `design` and `look` work from [12,591 PC games and 6,775 phone games](library/README.md#find-games-like-yours) with ratings, tags or prices, [67 cards](library/README.md) on how known games solved a question, [42 directions](library/README.md) for look and movement, and [the words of the trade](library/craft.md): you say "it needs more punch", Claude works with hit stop, squash and stretch.

A level plan can be tried before a single level exists. Say how many players should win, and simulated players show where they get stuck:

```sh
godot --headless --path . --script res://addons/botcrowd/plan.gd -- plan=95x10,85x20,75x30,70x40 peak=10:20 help=0/3
```

## From an idea to briefs

```sh
godot --headless --path . --script res://addons/botcrowd/briefs.gd -- briefs=res://showcase/lamplighter/briefs
```

Each asset gets a brief with real sizes and times, and a prompt to paste into Claude with Blender MCP, an image generator or a message to an artist. All briefs share one page of numbers, so the script can tell when they contradict each other: a gap wider than the jump, an enemy that hits before anyone can react, a sound on a clip that no longer exists, a screen with no way out.

<div align="center">

<img src="docs/briefs.webp" width="850" alt="Left, a short brief of an old lamplighter with sizes and times. Right, the finished low-poly figure from the front and side, poses of running and lighting a lamp, and four green results of the measurement.">

<br>

<sub>From the <a href="showcase/lamplighter">Lamplighter example</a>: 13 briefs and one finished figure. Claude wrote the briefs and the Blender script together.</sub>

</div>

When a file comes back, it is opened and measured: size, origin, triangles, missing clips, loops that jump, feet that slide at the speed of the game, hits that do not match the picture, empty frames, silence at the start of a sound. [How a brief is written](library/briefs/README.md). Whether it is beautiful, you decide.

## Around the game

A phone game needs more than the game: a pause when somebody calls, a volume switch, a second language. [library/mobile.md](library/mobile.md) has a row for each, with the way in Godot, the usual mistake and a check.

[Four parts](parts) are there to copy, for what is easy to get wrong: a save with backup and updates, the safe area, interruptions with the back button, and a pretend store. Their 64 checks restart the game for real, kill it 12 times in the middle of writing, and close it between paying and getting the coins. They have not been in a released game yet.

## Release

```sh
godot --headless --path . --script res://addons/botcrowd/release.gd
```

This reads your project and export settings and compares them with what Google Play and the App Store ask for: Android version, 64-bit libraries, icons, permissions, purchases, signing files that should not be in git. It changes nothing and sends nothing. Signing, store texts and the upload stay with you.

## Tried on

- **A 30-level 3D flying game:** 2,340 attempts, which is 4.7 hours of play, in about 3 minutes with 4 games at once on a 4-core Linux machine. A smaller run at normal speed gave nearly the same results.
- **Two finished phone games:** buttons too small for a thumb in both, and in one, settings that never refreshed when the player came back.
- **An open source platformer with 5 levels:** a separate Claude, given only this repo, needed 27 minutes, most of it for the adapter. It found a spot where a block gets stuck for good, and dropped one false finding after a second look.
- **Tiny games:** no clear gain. On a broken game of under 200 lines, Claude without these commands found nearly everything too.
- **Four small games with at least 20 levels each:** no gain either. Another AI hid 16 mistakes in them, 12 of them in the economy. Claude with and without these commands found 15 each, and with them it cost about 30% more. It read the code and wrote its own tests, and never started the players who look for loopholes. Games this small can be read from start to end.
- **Three large games, over 5000 lines and 50 days each:** still no gain. Another AI hid 12 mistakes in them that only show late in the game. This time the simulated players did play. Claude found 11 with these commands and 11 without, and both missed the same one. With them it took four times as long and cost almost twice as much. Claude alone read all the code and wrote small simulations of its own.

## Limits

- **The players are guesses.** Reaction times, mistakes and spending habits are set by hand, not measured from real people. Compare levels with each other, and do not read the numbers as "40% of my players will quit here".
- **Bots can be wrong.** In an early test even the experts failed a first level, partly because the bots could not see far enough ahead. Play the spot yourself before you change it.
- **The adapter is work.** For a puzzle or a runner it is a small file. For a platformer somebody has to write a player that can really play it. Claude does that, and it is where most of the time goes.
- **Bots cannot judge** fun, art, sound or whether a new player understands the game. Claude checks looks in still pictures, so play before you decide.
- **A computer is not a phone.** The real cut-out, touch and speed have to be checked on a real device. "Passed" only means that this run found nothing.
- **Store rules change.** `release.gd` says when they were last read. It checks settings, and has not yet been through a real store review.
- **Early days.** Everything runs on Linux with Godot 4.7, and the main tools with 4.5 too. The main tools also run on Windows and macOS, but on macOS only on GitHub's computers so far, not yet on somebody's own Mac.

## Contributing

The most useful help right now is real player data to replace the guesses, runs on your own Mac, and adapters for new kinds of games. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
