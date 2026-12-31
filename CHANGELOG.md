# Changes

Not released yet. Before 1.0, adapters may still need small changes after an update.

## 0.3.0

**New**

- **A panel in the Godot editor**: start a test, watch it, stop it, open its report. No terminal needed.
- **Templates** for match-3, platform and idle games, and `check_adapter.gd`, which says what is wrong with an adapter before any bot plays.
- **`idle.gd`**: 30 days of an idle game, with people who pay, watch ads or do neither.
- **The report says what to look at**: sudden jumps in difficulty, levels that are far too easy, places that paying players pass more often, and which values of a level are out of line. `try.gd` tries other values with other players.
- **`calibrate.gd`** compares the bots with numbers of real players, if you have some, and tests its own result on levels it has not seen.
- **An exam** for the bots: [small games with one mistake each](example/exam/README.md), with everything they missed.
- [Where the numbers of the simulated players come from](library/players.md), and which are guesses.
- Four more commands search the list of terms with your own words, and the search understands more of them.

**Different**

- "Never saw it coming" is now called "thought their way was safe". That is what was measured.
- Players in `run.gd` can get other settings in turn-based games too (`set=`).

**Known limits**

- The players are still guesses. They have not been compared with real people.
- In the exam the bots missed 7 of 27 sudden jumps, 8 of 27 levels that were too easy and 5 of 27 places that paying players pass more often.
- How far your adapter stays away from danger is a guess, and it can change the losses many times over. Try two distances.

## 0.2.0

- Eight commands for Claude Code: `start`, `design`, `brief`, `ui`, `look`, `mobile`, `test` and `release`.
- Simulated players, checks for crashes, speed, saves and screen sizes, ready parts for phone games, and the library.
