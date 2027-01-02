# Contributing

Thank you for helping. Small pull requests are welcome, and so are reports that only say "this did not work with my game".

## Good places to start

- **Run botcrowd on your own game, best of all on a Mac,** and open an issue with what happened. Include your Godot version.
- **Compare bots with real players.** If you know how many real people pass each level of your game, tell us how the bots' order of difficulty compares: `addons/botcrowd/calibrate.gd` works it out from a small table. No need to share the game or the table.
- **Add a language.** The report and the brief page take their words from one file: copy `addons/botcrowd/words/tr.json`, translate it and name it like your language. No code is needed, and the check says what you forgot.
- **Add a personality.** They are a few numbers in `addons/botcrowd/personas.gd`. Say what kind of player it stands for.
- **Add a design card.** How did a game you know well solve something? See [what a card must have](library/README.md#what-a-card-must-have).
- **Try a new kind of game** and tell us what the adapter could not express.

## Working on the code

Run the checks that belong to your change. Each takes less than a minute and says at the end how much was wrong:

```sh
godot --headless --path . --import
godot --headless --path . --script res://example/check.gd    # the bots still find levels 2 and 6, the same seed gives the same numbers
godot --headless --path . --script res://example/calibration_check.gd  # calibrate.gd finds the hidden setting of artificial players
godot --headless --path . --script res://example/adapter_check.gd  # check_adapter.gd finds broken adapters, and the templates work
godot --headless --path . --script res://example/plugin_check.gd  # the panel in the editor starts tests and stops them all
python release/check.py  # the package for the Asset Store works in an empty project (set GODOT to your Godot)
godot --headless --path . --script res://example/words_check.gd  # the pages for people open in Turkish too, with no sentence forgotten
godot --headless --path . --script res://example/guess/check.gd  # a jump in difficulty is found whatever distance from danger the adapter keeps
godot --headless --path . --script res://example/save/check.gd   # a broken save that costs all progress is named, and only then
godot --headless --path . --script res://example/goals/check.gd  # players with goals find money from nothing and other mistakes in an economy
godot --headless --path . --script res://example/goals/draft_check.gd  # a draft of the adapter comes out of a game's code, and broken adapters are found
godot --headless --path . --script res://example/again/check.gd  # again.gd says what a change broke, and keeps quiet when nothing did
godot --headless --path . --script res://example/story/check.gd  # story.gd finds what is broken in a story, and keeps quiet about a whole one
godot --headless --path . --script res://example/dodge/check.gd  # dodge.gd names attacks that nobody slow gets away from, and keeps quiet about a fair one
godot --headless --path . --script res://example/exam/exam.gd  # short exam: games with one mistake each, and healthy ones
godot --headless --path . --script res://example/answers_check.gd  # plan, grow, find, release and night give the answers that can be worked out by hand
godot --headless --path . --script res://example/tidy_check.gd  # tidy.gd takes botcrowd out of a game and nothing else
godot --headless --path . --script res://showcase/check.gd   # the test tools still find the mistakes made on purpose
godot --headless --path . --script res://example/apk_check.gd  # apk.gd names what is missing. With real=yes it builds an APK, where Java and the Android SDK are
godot --headless --path . --script res://example/touch/check.gd  # touch.gd finds wrong touches, walk.gd walks through two games
godot --headless --path . --script res://parts/check.gd      # saves, interruptions, safe area, pretend store
godot --headless --path . --script res://parts/shell_check.gd  # home, levels, shop, places for ads, coming back
godot --headless --path . --script res://library/journey/check.gd  # the plan of a game and the search for terms
godot --headless --path . --script res://library/check.gd    # cards, sources and links
```

GitHub runs all of them on every pull request, with Godot 4.5 and 4.7.2 on Linux, Windows and macOS.

## Rules of thumb

- Bots stay plain GDScript. No AI calls and no network while they play.
- Bots play through the game's own input and rules. They never set variables to win.
- No real store, ad network or analytics is ever contacted.
- Nothing about one particular game goes into `addons/botcrowd`. That belongs in an adapter.
- The report says only what was measured.

## Reporting a problem

Attach `botcrowd_out/summary.md` and `botcrowd_out/worker_0.log`. Read them first and remove anything private.

Found a security problem? Do not open an issue, follow [SECURITY.md](SECURITY.md).

## How we treat each other

Everybody here follows the [code of conduct](CODE_OF_CONDUCT.md).
