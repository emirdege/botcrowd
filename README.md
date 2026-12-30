<div align="center">

<img src="docs/logo.svg" width="96" alt="">

# Botcrowd

**A design partner and a crowd of simulated players for your Godot game.**<br>
Get looks and ideas you would not have asked for, playable in your own game. Then find what is too hard or broken before real players do.

[![Godot 4.5+](https://img.shields.io/badge/Godot-4.5%2B-478cbf?logo=godotengine&logoColor=white)](https://godotengine.org)
[![License: MIT](https://img.shields.io/badge/license-MIT-2ea44f)](LICENSE)
[![Claude Code skill](https://img.shields.io/badge/Claude_Code-skill-d97757)](skills/botcrowd/SKILL.md)

[Quick start](#quick-start) · [How it works](#how-it-works) · [Paying players](#paying-and-not-paying) · [Your own game](#test-your-own-game) · [Design partner](#design-partner) · [Limits](#limits) · [Contributing](CONTRIBUTING.md)

<img src="docs/looks.webp" width="800" alt="A small platform game made of grey boxes. At the press of a key it becomes a living medieval manuscript where snails eat the words, then a night-time linocut print, while the same fight goes on.">

<br>

<sub>The same game before and after. Claude, using this skill, built both looks on its own in code, with no image, font or sound files. The keys switch them during play. <a href="showcase">Play it yourself</a>.</sub>

</div>

## Why

You have played your own levels a hundred times, so you can no longer tell which ones are too hard. Playtesters can, but they are few and slow to find.

Botcrowd plays every level with many players of different skill and shows you where they lose. It does not replace playtesters. It tells you where to look first.

<div align="center">

<img src="docs/demo.gif" width="800" alt="42 simulated players fly through level 2 of the example game. All 14 novices, 12 of 14 impatient players and 4 of 14 experts crash into the same wall.">

<br>

<sub>42 bots on their first try at level 2 of the <a href="example">example game</a>, drawn from recorded flights. The narrow gap is there on purpose. The bots found it.</sub>

</div>

- **Different kinds of players.** Novices react late, impatient players take risks, experts look ahead.
- **Players who pay and players who do not.** See whether free players hit a wall that money opens, and which shop items nobody wants.
- **Your real game.** In real-time games, bots play your own scene through ordinary input events.
- **No AI calls while playing.** Bots are plain GDScript, so a thousand runs cost no tokens.
- **Light on your computer.** No window and no graphics card. It uses half of your CPU cores by default.
- **Repeatable.** The same command with the same seed gives the same result, so you can compare before and after a change.

## Quick start

Clone this repo and run the example. You only need [Godot](https://godotengine.org/download).

```sh
git clone https://github.com/emirdege/botcrowd
cd botcrowd
godot --headless --path . --script res://addons/botcrowd/run.gd
```

A few seconds later, open `botcrowd_out/report.html`:

<img src="docs/report.png" width="800" alt="Report of the example game. Nobody finishes level 6, and every loss in level 2 happens at the same spot.">

Two of the six levels are wrong on purpose: level 2 has a sudden narrow gap and level 6 cannot be finished without buying a shield. Open the project in Godot and press play to try them yourself.

## How it works

```mermaid
flowchart LR
    G[Your game] <--> A[Adapter<br>one small file]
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

These are the numbers for real-time games. All of them live in [one file](addons/botcrowd/personas.gd).

## Paying and not paying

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

## Test your own game

### With Claude Code

Start Claude Code in your game's folder with Botcrowd loaded, then ask for a test. The [skill](skills/botcrowd/SKILL.md) tells Claude how to write the adapter, run the bots and check surprising results.

```sh
claude --plugin-dir /path/to/botcrowd
```

```
Playtest my game with botcrowd
```

### By hand

1. Copy `addons/botcrowd` into your project.
2. Write `botcrowd_adapter.gd` in the project root. Start from the [example adapter](example/botcrowd_adapter.gd), which is under 100 lines with its shop.
3. Run the bots:

```sh
godot --headless --path . --script res://addons/botcrowd/run.gd
```

> [!IMPORTANT]
> Turn off analytics, ads and purchases in your adapter first, or the bots will show up in your real numbers.

### Which games fit

| Game | Fits | Adapter |
|---|---|---|
| Runners, flying games, arcade, platformers | Yes | [`BotcrowdRealtimeAdapter`](addons/botcrowd/realtime_adapter.gd) |
| Puzzles and turn-based games | Yes | [`BotcrowdAdapter`](addons/botcrowd/adapter.gd) |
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
| `set=` | | Change a personality, for example `set=reaction:0.2` (real-time only) |
| `mode=journey` | | Players start at the first level and play on until they leave |
| `spenders=` | `free,ads,small,big` | Spending types for `mode=journey` |
| `seed=` | `1` | Another crowd of players |

Results go to `botcrowd_out/`: `report.html` for you and a short `summary.md` for Claude.

</details>

## Design partner

You do not need levels, or even a clear idea, to start. Tell Claude what you have in mind, in any style:

```
/botcrowd:design A small game about night fishing in a village where something is wrong. There are two of us.
/botcrowd:design How should the difficulty rise in my puzzle game?
/botcrowd:design How does my game compare with others like it?
/botcrowd:design My game works but looks boring. Make it something people remember.
```

It answers with directions that really differ, talks them through with you and writes a brief when you are ready. It works from these:

- **[12,591 games](library/README.md#find-games-like-yours)** with their ratings and tags, plus 6,775 phone games with prices and ads, searched on your computer in about a second. They include small games that a small team can learn from:

  | `find.gd -- like="Papers, Please"` | Year | Positive | Shares |
  |---|---|---|---|
  | Beholder 2 | 2018 | 88% | Political, Dystopian, Multiple Endings |
  | Mind Scanners | 2021 | 78% | Political, Dystopian, Simulation |
  | Not Tonight | 2018 | 83% | Political, Pixel Graphics, Simulation |

- **[57 cards](library/README.md)** on how known games solved a question, with sources and what can go wrong: looks a small team can build, difficulty, growth, fights, sessions, and earning without annoying people.
- **[42 directions](library/README.md)** for look, movement and touch, each with the rules that make it work. They are drawn to differ from each other, so that not every game gets the same look.
- **[The words of the trade](library/craft.md).** You say "it needs more punch". Claude works with hit stop, squash and stretch, the values, the Godot method and a check for each, and writes the brief that way too.
- **Versions side by side.** It finishes one version of your game first, then challenges it with another. Keys 1 to 9 switch them while you play. When you choose, the rest is removed.
- **Simulated players** that try a plan before you build it.

Your own level plan can be tried before a single level exists. Say how many players should win, and simulated beginners, regular players and experts show where they get stuck:

```sh
godot --headless --path . --script res://addons/botcrowd/plan.gd -- plan=95x10,85x20,75x30,70x40 peak=10:20 help=0/3
```

This part is new, and [new cards are welcome](library/README.md#what-a-card-must-have).

## Tried on real games

On a 30-level 3D flying game, bots made 2,340 attempts. That is 4.7 hours of play, done in about 3 minutes with 4 games at once on a 4-core Linux machine. A smaller run at normal speed gave nearly the same results as the fast one.

Botcrowd has also been run on a 200-level puzzle game.

A separate Claude, given only this repo, also tested an open source platformer with 5 levels that it had never seen. That took 27 minutes, most of it writing the adapter. It found a spot where a block can get stuck for good, and it dropped one false finding after checking it again.

## Limits

- **The players are guesses.** Reaction times, mistakes and spending habits are set by hand, not measured from real people. Compare levels with each other, and do not read the numbers as "40% of my players will quit here".
- **Bots can be wrong.** In an early test even the experts failed a first level, partly because the bots could not see far enough ahead. Play the spot yourself before you change it.
- **Bots do not have opinions.** They cannot judge fun, art, sound or whether a new player understands the game.
- **Looks are judged by eye.** Claude checks still pictures of your game. It cannot hear sound or feel movement, so play before you decide.
- **Early days.** Tested with Godot 4.7.1 on Linux. Windows and macOS are untested.

## Contributing

The most useful help right now is real player data to replace the guesses, runs on Windows and macOS, and adapters for new kinds of games. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
