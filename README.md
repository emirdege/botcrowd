<div align="center">

<img src="docs/logo.svg" width="96" alt="">

# Botcrowd

**A crowd of simulated players for your Godot game.**<br>
Find the levels that are too hard, broken or pay-to-win before real players do.

[![Godot 4.5+](https://img.shields.io/badge/Godot-4.5%2B-478cbf?logo=godotengine&logoColor=white)](https://godotengine.org)
[![License: MIT](https://img.shields.io/badge/license-MIT-2ea44f)](LICENSE)
[![Claude Code skill](https://img.shields.io/badge/Claude_Code-skill-d97757)](skills/botcrowd/SKILL.md)

[Quick start](#quick-start) · [How it works](#how-it-works) · [Paying players](#paying-and-not-paying) · [Your own game](#test-your-own-game) · [Design library](#design-library) · [Limits](#limits) · [Contributing](CONTRIBUTING.md)

<img src="docs/demo.gif" width="800" alt="42 simulated players fly through level 2 of the example game. All 14 novices, 12 of 14 impatient players and 4 of 14 experts crash into the same wall.">

<br>

<sub>42 bots on their first try at level 2 of the <a href="example">example game</a>, drawn from recorded flights. The narrow gap is there on purpose. The bots found it.</sub>

</div>

## Why

You have played your own levels a hundred times, so you can no longer tell which ones are too hard. Playtesters can, but they are few and slow to find.

Botcrowd plays every level with many players of different skill and shows you where they lose. It does not replace playtesters. It tells you where to look first.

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

## Design library

Before you have levels to test, you have questions. The [design library](library/README.md) collects how existing games answered them, with sources, for 12 kinds of mobile games: puzzle, word, merge, idle, simulation, runner, platformer, racing, action, tower defense, card and role-playing. It also covers ways to earn money without annoying people.

```
/botcrowd:design How should my character grow in an idle game?
```

Claude shows you ideas that really differ and names games that use them. For puzzle, racing and idle games it can also try them out with simulated players:

| Character growth in an idle game | Example | Growth of the first month done on day 1 | Visits with nothing to do |
|---|---|---|---|
| [Generators](library/idle/character-growth/generators.md) | Cookie Clicker | 85% | 2% |
| [Prestige](library/idle/character-growth/prestige.md) | Cookie Clicker | 53% | 0% |
| [Duplicates](library/idle/character-growth/duplicates.md) | AFK Arena | 21% | 90% |
| [Loot](library/idle/character-growth/loot.md) | Legend of Mushroom | 33% | 59% |
| [Mastery](library/idle/character-growth/mastery.md) | Melvor Idle | 19% | 8% |

<sub>Our small models with three visits a day, not measurements of these games. Most numbers in the models are guesses, so change them to yours.</sub>

Your own level plan can be tried before a single level exists. Say how many players should win, and simulated beginners, regular players and experts show where they get stuck:

```sh
godot --headless --path . --script res://addons/botcrowd/plan.gd -- plan=95x10,85x20,75x30,70x40 peak=10:20 help=0/3
```

This part is new. It answers one question for each kind of game so far, and [new cards are welcome](library/README.md#what-a-card-must-have).

## Tried on real games

On a 30-level 3D flying game, bots made 2,340 attempts. That is 4.7 hours of play, done in about 3 minutes with 4 games at once on a 4-core Linux machine. A smaller run at normal speed gave nearly the same results as the fast one.

Botcrowd has also been run on a 200-level puzzle game.

A separate Claude, given only this repo, also tested an open source platformer with 5 levels that it had never seen. That took 27 minutes, most of it writing the adapter. It found a spot where a block can get stuck for good, and it dropped one false finding after checking it again.

## Limits

- **The players are guesses.** Reaction times, mistakes and spending habits are set by hand, not measured from real people. Compare levels with each other, and do not read the numbers as "40% of my players will quit here".
- **Bots can be wrong.** In an early test even the experts failed a first level, partly because the bots could not see far enough ahead. Play the spot yourself before you change it.
- **Bots do not have opinions.** They cannot judge fun, art, sound or whether a new player understands the game.
- **Early days.** Tested with Godot 4.7.1 on Linux. Windows and macOS are untested.

## Contributing

The most useful help right now is real player data to replace the guesses, runs on Windows and macOS, and adapters for new kinds of games. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
