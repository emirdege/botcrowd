# Changes

Not released yet. Before 1.0, adapters may still need small changes after an update.

## 0.3.0

**New**

- **`story.gd`: every way through a story that branches.** It finds scenes that nobody can reach, places where the story cannot go on, and choices after which nothing is ever different, and plays each finding again in a new process. Blind test, once: 27 of 27 mistakes in the right place, no false alarm in 27 whole stories. Those were three small stories by one author, each with about 45 scenes and at most 810 different situations. It says nothing about whether a story is good.
- `goals.gd`: a product that opens something, such as a recipe, is judged only by players who did what it opens. If hardly anybody could, the report says so under "Not tested" and no longer calls the product useless. The adapter names it with `"opens"`.
- Seven design cards: aiming with thumbs, a sport under one thumb, and a strategy match in which both act at the same time.
- **`dodge.gd`: can a player get away from this attack?** It plays the attack in your game and measures the last moment at which running still helps, and how long the enemy follows. Tried on one small example of ours, not on a finished game.
- **The plan is played for a month.** `journey.gd` names the days on which somebody who plays every day finds nothing new. `later` in `journey.json` says what comes after days instead of rounds.
- **`again.gd`: one command after every change.** It plays the tests of your game again, without AI, and says what got worse, what is only different, and what could not be played. `accept=yes` keeps the new state as the good one. In [a trial with two large games](example/again/README.md) it caught what plain Claude caught, 5 of 5, and for five updates it was slower because of the connection. In a third game it missed both broken updates.
- **What is new and was not tested is said by name.** `again.gd` compares what stands in the game with the last good state. A new level, product, rule or reward that no player met is `NOT TESTED`, and stays on the list until the adapter reaches it.
- **Connecting a large game should take less time.** `again.gd` chooses the number of players itself, and `try=` tries one mistake in a copy that it takes away again.
- **Progress that is lost when the game is closed** is a finding of the economy test. Every player closes the game now and then and opens it again. Two ways to the same reward can share a name in `once`, so that a double payment is seen.
- Money that is short for one door is also found when players get on in the end, but have to repeat old rounds for it, even if only weak players do. Only when it is bad: in three long games it had never seen it found all 9 severe cases, but 3 of 9 medium and 3 of 9 mild ones, without a false alarm. The goal we had fixed, 21 of 27, was missed.
- `minutes=` of the economy test now also covers the slow test of every product. What was not tried stands under "Not tested".
- `/botcrowd:brief`: the start page begins with steps for the mouse, every model comes with its `.blend`, and the plan has a table of everything the person named.
- `/botcrowd:test` connects a new game with a simple adapter first and improves it after the first result. In one trial it had worked out perfect solutions for six minutes before any bot played.
- **`survive.gd` warns when a broken save costs all progress.** Before, it only looked whether the game still starts. If the random player got nowhere, it says that it could not see this, and `save=FILE` tries a save of yours.
- **A suggested value has to hold with other players.** When the economy test says which value to change, two other groups of simulated players have tried it. In [a blind test](example/goals/README.md) with three economies it had never seen, 27 of 27 suggestions held. Before, only 13 of 27 mistakes got a value that held.
- **Sudden jumps no longer depend on how careful your adapter is.** Extra players measure how much each level forgives, and try other distances from danger than yours. Multiply your distance in `decide()` with `p.care`. In the last of [four blind tests](example/guess/README.md) this found 20 of 25 jumps, before 6 of 25. One of five games was missed at every distance, so the goal we had set was not reached.
- A normal level beside one that is far too easy is not called a jump.
- **The report and the brief page in Turkish** (`lang=tr` for `run.gd`, `"language": "tr"` for briefs), with every sentence the tools write there. Another language is one file and no code.
- These extra players measure again only where something looks odd. A real-time run takes about twice as long because of them, and much longer in a game whose levels differ a lot. `climb=no` leaves them out.
- **Levels that are far too easy and choices that do not matter** are found far more often. In [a new blind exam](example/exam/README.md#results-now) the bots found 27 of 27 too easy levels (before 20) and 25 of 27 false choices, and blamed no healthy game.
- **`tidy.gd`** takes botcrowd out of a game again, so that only the files of the game remain. It says first what it would do, and leaves alone what somebody changed.
- Five tools that were only started in the checks (`plan.gd`, `grow.gd`, `find.gd`, `release.gd`, `night.gd`) now have to give answers that can be worked out by hand.
- **A panel in the Godot editor**: start a test, watch it, stop it, open its report. No terminal needed.
- **`touch.gd`** touches what a game draws itself with a real finger, on five screen sizes, and finds touches that are swallowed, count twice, go to the neighbour or count although they should not. It needs a small file that says where things lie.
- **`walk.gd`** goes through any game with taps and drags and takes pictures: for another game only the steps change.
- Buttons for testing in `parts/shell.gd` have a screen of their own, and a released game has no way to it. `release.gd` warns of such buttons in other games.
- **Templates** for match-3, platform and idle games, and `check_adapter.gd`, which says what is wrong with an adapter before any bot plays.
- **`goals.gd`** plays the economy of a game with people who look for loopholes, want no effort or just play. It finds money from nothing, rewards given again, skipped levels, money that piles up or is short, pay walls and useless products, each with the shortest steps that show it.
- **`goals_draft.gd`** reads a game's code and writes the first version of the adapter for `goals.gd`: where the money is, what changes it, and with which values. It also tries a finished adapter in seconds and says what is wrong, for example a price that is not what the game takes.
- `/botcrowd:test` has to let bots play for every topic you choose, before it says what is wrong. Each tool writes into `botcrowd_out/played.txt` that it played, and the report begins with that. If no bot played, it says so.
- `/botcrowd:test` asks one question first: what do you want to test? It does not ask if you already said it. Its answer keeps what was measured apart from what Claude thinks of it, and ends with what was not tested.
- **`idle.gd`**: 30 days of an idle game, with people who pay, watch ads or do neither.
- **The report says what to look at**: sudden jumps in difficulty, levels that are far too easy, places that paying players pass more often, and which values of a level are out of line. `try.gd` tries other values with other players.
- **`calibrate.gd`** compares the bots with numbers of real players, if you have some, and tests its own result on levels it has not seen.
- **An exam** for the bots: [small games with one mistake each](example/exam/README.md), with everything they missed.
- **`apk.gd`** makes an APK to try the game on an Android phone, signed with a key only for trying. If Java, the Android SDK or Godot's part is missing, it names it and the official page. It installs nothing and leaves Godot's settings alone.
- [Where the numbers of the simulated players come from](library/players.md), and which are guesses.
- Four more commands search the list of terms with your own words, and the search understands more of them.

**Different**

- `/botcrowd:start` lets a player who does nothing try every round, and gives a way onto an Android phone when no web file can be made. Both were losses in a blind trial. Whether the new words help was not tried yet.
- "Never saw it coming" is now called "thought their way was safe". That is what was measured.
- Players in `run.gd` can get other settings in turn-based games too (`set=`).

**Known limits**

- The players are still guesses. They have not been compared with real people.
- In the last exam the bots missed 3 of 27 places that paying players pass more often, 2 of 27 jumps and 2 of 27 false choices, nearly all of them mild.
- In one of our small games (`sheepdog`) the jump is never found.
- The losses of the usual players still depend on how far your adapter stays away from danger. Only the search for sudden jumps does not. In turn-based games `judge()` is a guess too, and nothing tests it.

## 0.2.0

- Eight commands for Claude Code: `start`, `design`, `brief`, `ui`, `look`, `mobile`, `test` and `release`.
- Simulated players, checks for crashes, speed, saves and screen sizes, ready parts for phone games, and the library.
