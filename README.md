<div align="center">

<img src="docs/logo.svg" width="96" alt="">

# Botcrowd

**Six commands that help Claude make and finish your Godot game, on phones above all.**<br>
Design it, give it a look, fit it to every screen, let a crowd of simulated players test it, and get it ready for the stores.

[![Godot 4.5+](https://img.shields.io/badge/Godot-4.5%2B-478cbf?logo=godotengine&logoColor=white)](https://godotengine.org)
[![License: MIT](https://img.shields.io/badge/license-MIT-2ea44f)](LICENSE)
[![Claude Code skill](https://img.shields.io/badge/Claude_Code-skills-d97757)](skills)

[The commands](#the-commands) · [Install](#install) · [Design and look](#design-and-look) · [Phone screens](#phone-screens) · [Around the game](#around-the-game) · [Testing](#testing) · [Release](#release) · [Limits](#limits) · [Contributing](CONTRIBUTING.md)

<img src="docs/looks.webp" width="800" alt="A small platform game made of grey boxes. At the press of a key it becomes a living medieval manuscript where snails eat the words, then a night-time linocut print, while the same fight goes on.">

<br>

<sub>The same game before and after. Claude, using this skill, built both looks on its own in code, with no image, font or sound files. The keys switch them during play. <a href="showcase">Play it yourself</a>.</sub>

</div>

## The commands

Say what you want in your own words. Claude picks the command, or you type it.

| Command | You say | You get |
|---|---|---|
| `/botcrowd:design` | "I have an idea for a game about night fishing" | Similar games and how they solved it, a brief, and a first version you can play |
| `/botcrowd:look` | "It works, but it looks boring" | A finished new look and feel in your own game, and keys to compare versions while you play |
| `/botcrowd:ui` | "It looks wrong on my phone" | Every screen at five phone and tablet sizes, measured, repaired and measured again |
| `/botcrowd:mobile` | "Save the progress" "What is still missing?" | Saving, touch, pause on calls, sound, settings, translations, ads and more, built into your game and tried there |
| `/botcrowd:test` | "Is it too hard?" "It crashes sometimes" "It stutters" | Simulated players and what each one went through, restarts, phone calls and broken saves with the line that failed, and what each script costs |
| `/botcrowd:release` | "Can I put it on Google Play?" | What the stores would refuse today, repaired settings, and a build to try |

The tools behind them are plain GDScript. They run on your computer and cost no tokens while they run.

## Install

You need [Claude Code](https://claude.com/claude-code) and [Godot](https://godotengine.org/download) 4.5 or newer. Start this in your game's folder:

```sh
git clone https://github.com/emirdege/botcrowd /path/to/botcrowd
claude --plugin-dir /path/to/botcrowd
```

> [!TIP]
> On Windows, Godot is usually not found by the name `godot`. Tell Claude where your `Godot_v4..._console.exe` is, and use its full path in the commands on this page.

## Design and look

You do not need levels, or even a clear idea, to start. Tell Claude what you have in mind, in any style:

```
/botcrowd:design A small game about night fishing in a village where something is wrong. There are two of us.
/botcrowd:design How should the difficulty rise in my puzzle game?
/botcrowd:design How does my game compare with others like it?
/botcrowd:look My game works but looks boring. Make it something people remember.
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

## Phone screens

<div align="center">

<img src="docs/ui.webp" width="800" alt="A shop screen at five screen sizes. Before, two buttons cover each other, text is cut off and everything sticks to the left on a foldable and a tablet. After, all of it is readable and centred.">

<br>

<sub>A small test game with mistakes made on purpose, before and after Claude repaired it with <code>/botcrowd:ui</code>.</sub>

</div>

```sh
godot --headless --path . --script res://addons/botcrowd/screens.gd -- go="Play>Pause"
```

This presses your buttons, measures each screen and names what is too small to touch or read, too pale, cut off, overlapping or under the camera. Add `longer=1.4` to see what a longer language does to your texts. It opens its window outside the visible screen, so you can go on working.

## Around the game

A phone game needs more than the game: a save that survives an empty battery, a pause when somebody calls, a volume switch, a second language. [library/mobile.md](library/mobile.md) has a row for each, with the way in Godot, the usual mistake and a check.

Four things that are easy to get wrong are [finished files](parts) with 32 checks: a save with backup and updates, the safe area, interruptions with the back button, and a pretend store that cancels, answers twice or closes in the middle of a purchase.

## Testing

**Does it survive?** This needs no preparation:

```sh
godot --headless --path . --script res://addons/botcrowd/survive.gd
```

A random player plays for two minutes. Then the game is started 20 times, interrupted by phone calls, launched again, and given save files that are empty or cut in half. You get the errors, the lines and what was never freed. A game that freezes is stopped and reported.

**What makes it slow?** `speed.gd` plays to the busiest moment and switches each script off for an instant. On a test game that was slow on purpose:

```
at that moment, 1.47 ms for a frame, 83 nodes, 3 scripts at work:
   1.11 ms  res://enemy.gd, 80 in the scene
   0.37 ms  res://hud.gd, 1 in the scene
```

**What happens in a whole night?** One command runs all of these, then goes on with other random players and writes one page for the morning:

```sh
godot --headless --path . --script res://addons/botcrowd/night.gd -- hours=8
```

It pays off for rare bugs. In our [broken test game](showcase/coin-garden), one short run missed the crash on the 25th flower. The night found it in 9 of 14 rounds, with the command that plays it again.

**Is it fair?** uses a crowd. You have played your own levels a hundred times, so you can no longer tell which ones are too hard. Playtesters can, but they are few and slow to find.

Botcrowd plays every level with many players of different skill and shows you where they lose. It does not replace playtesters. It tells you where to look first.

<div align="center">

<img src="docs/demo.gif" width="800" alt="42 simulated players fly through level 2 of the example game. All 14 novices, 12 of 14 impatient players and 4 of 14 experts crash into the same wall.">

<br>

<sub>42 bots on their first try at level 2 of the <a href="example">example game</a>, drawn from recorded flights. The narrow gap is there on purpose. The bots found it.</sub>

</div>

### Meet the crowd

<div align="center">

<img src="docs/crowd.webp" width="800" alt="A table of twelve simulated players and six levels. Each cell shows two faces, before and after a change. In level 2 the unhappy novices become content, while two impatient players do slightly worse. In level 6 everybody stays unhappy.">

<br>

<sub>One gap in level 2 was made wider. Left face before, right face after, the number is the losses until the player would stop. Novices are much happier, two impatient players lost more often, and level 6 is still broken. Twelve of the 24 players are shown.</sub>

</div>

Every player has a diary, and the report says why each kind of player lost:

> **Bora, novice**, level 2: "Wall at 31%. When I saw it, 0.3 s before, it was already too late. The same spot, 7 times in a row. That is enough, I would stop playing."

No AI writes these lines. They are filled with what the bot really measured: when it first saw the wall, whether it still found a way out, and how fast its hands are. The mood follows [a few open rules](addons/botcrowd/diary.gd).

- **Different kinds of players.** Novices react late, impatient players take risks, experts look ahead.
- **Players who pay and players who do not.** See whether free players hit a wall that money opens, and which shop items nobody wants.
- **Your real game.** In real-time games, bots play your own scene through ordinary input events.
- **No AI calls while playing.** Bots are plain GDScript, so a thousand runs cost no tokens.
- **Light on your computer.** No window and no graphics card. It uses half of your CPU cores by default.
- **Repeatable.** The same command with the same seed gives the same result, so you can compare before and after a change.

### Try the example

No Claude needed. In the folder of this repo:

```sh
godot --headless --path . --script res://addons/botcrowd/run.gd
```

A few seconds later, open `botcrowd_out/report.html`:

<img src="docs/report.png" width="800" alt="Report of the example game. Nobody finishes level 6, and every loss in level 2 happens at the same spot.">

Two of the six levels are wrong on purpose: level 2 has a sudden narrow gap and level 6 cannot be finished without buying a shield. Open the project in Godot and press play to try them yourself.

### How it works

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

### Your own game

Ask Claude: "Playtest my game with botcrowd". The [skill](skills/test/SKILL.md) tells it how to write the adapter, run the bots and check surprising results. By hand:

1. Copy `addons/botcrowd` into your project.
2. Write `botcrowd_adapter.gd` in the project root. Start from the [example adapter](example/botcrowd_adapter.gd), which is under 100 lines with its shop.
3. Run the bots:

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

## Release

```sh
godot --headless --path . --script res://addons/botcrowd/release.gd
```

This reads your project and export settings and compares them with what Google Play and the App Store ask for: Android version, 64-bit libraries, icons, permissions, purchases, signing files that should not be in git. It changes nothing and sends nothing. Signing, store texts and the upload stay with you.

## Tried on real games

On two finished phone games, the new tools found buttons too small for a thumb in both. In one they also found settings that never refreshed when the player came back to the game.

Two Claudes repaired a small broken game with these commands and two without. All four found nearly everything, because the game was under 200 lines long. Our own checks afterwards found no problem in the two with botcrowd. One without it reported an error as repaired that was still there.

On a 30-level 3D flying game, bots made 2,340 attempts. That is 4.7 hours of play, done in about 3 minutes with 4 games at once on a 4-core Linux machine. A smaller run at normal speed gave nearly the same results as the fast one.

Botcrowd has also been run on a 200-level puzzle game.

A separate Claude, given only this repo, also tested an open source platformer with 5 levels that it had never seen. That took 27 minutes, most of it writing the adapter. It found a spot where a block can get stuck for good, and it dropped one false finding after checking it again.

## Limits

- **The players are guesses.** Reaction times, mistakes and spending habits are set by hand, not measured from real people. Compare levels with each other, and do not read the numbers as "40% of my players will quit here".
- **Bots can be wrong.** In an early test even the experts failed a first level, partly because the bots could not see far enough ahead. Play the spot yourself before you change it.
- **Bots do not have opinions.** They cannot judge fun, art, sound or whether a new player understands the game.
- **Looks are judged by eye.** Claude checks still pictures of your game. It cannot hear sound or feel movement, so play before you decide.
- **A computer is not a phone.** The real cut-out, touch and speed have to be checked on a real device. The survival test finds errors, but "passed" only means that this run found none.
- **Store rules change.** `release.gd` says when they were last read. It has checked settings so far, and has not yet been through a real store review.
- **Early days.** Tested with Godot 4.7 on Linux. The simulated players, the search and the plans also ran on Windows 11. The tools for screens, survival and release have not run there yet, and nothing has on macOS.

## Contributing

The most useful help right now is real player data to replace the guesses, runs on macOS, and adapters for new kinds of games. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE)
