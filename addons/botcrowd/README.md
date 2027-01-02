# Botcrowd

Simulated players and checks for your Godot game, 4.5 or newer. They play your levels again and again and say where and why they lost. Nothing is sent anywhere, and no AI runs while they play.

## Start

1. Turn on "Botcrowd" in Project > Project Settings > Plugins. A panel appears at the bottom of the editor.
2. The bots need to know how your game is played. Choose the closest template in the panel (match-3, platform or idle). It becomes `res://botcrowd_adapter.gd`. Change every line marked with "YOURS". [More about the templates](templates/README.md)
3. Choose "Simulated players" and press Start, then Open report. An idle game gets its 30 days instead of levels.

Without the panel, in a terminal in your project's folder:

```sh
godot --headless --path . --script res://addons/botcrowd/check_adapter.gd
godot --headless --path . --script res://addons/botcrowd/run.gd      # idle games: idle.gd
```

## Works for every game, without an adapter

- `survive.gd` plays at random, starts the game again and again, and damages its save.
- `apk.gd` makes an APK to try the game on an Android phone, or says what is missing for it.
- `screens.gd` measures buttons and text on five screen sizes.
- `touch.gd` touches what the game draws itself and finds touches that are swallowed, count twice or go to the neighbour. It needs a small file, see `touch_areas.gd`.
- `story.gd` walks every way through a story that branches: scenes nobody can reach, dead ends, choices that change nothing. It needs `story_adapter.gd`.
- `dodge.gd` measures the last moment at which a player can still run from an attack. It needs a small file, see its first lines.
- `walk.gd` goes through any game with taps and drags and takes pictures.
- `speed.gd` says which script takes how long.

The first lines of each script explain its options.

## Good to know

- The players are guesses. Compare levels with each other; do not read the numbers as percentages of real people. They cannot judge fun.
- "Nothing stands out" is not proof that a level is good.
- `terms.gd`, `find.gd`, `directions.gd`, `contest.gd` and `grow.gd` need the `library/` folder of the [whole project](https://github.com/emirdege/botcrowd). That one also has the commands for Claude Code.
- Leave `addons/botcrowd` out of your exported game. Nothing in it is needed there.
- To take it out of your project, delete `addons/botcrowd`, `botcrowd_out` and `botcrowd_adapter.gd`. In the whole project `tidy.gd` does that, and names what somebody changed before it goes.

[MIT License](LICENSE)
