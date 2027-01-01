# The exam

Do the tools find real mistakes, and do they leave healthy games alone? `exam.gd` makes games with one mistake each, and a healthy twin of every one that differs in nothing else, runs the tools on them and counts.

```sh
godot --headless --path . --script res://example/exam/exam.gd                          # short, for every change
godot --headless --path . --script res://example/exam/exam.gd -- full=yes              # the games to work with
godot --headless --path . --script res://example/exam/exam.gd -- full=yes set=test     # the games kept for the end
godot --headless --path . --script res://example/exam/exam.gd -- full=yes set=second   # games for a later version
godot --headless --path . --script res://example/exam/exam.gd -- full=yes set=third    # games for the version after that
```

The answer is written to `botcrowd_out/exam/`.

## Rules, fixed before the first run

A mistake counts as **found** only if the tool names it by itself, with the right kind and the right place. Somebody who reads numbers and draws a conclusion does not count.

| Mistake | What the tool has to say | Where |
|---|---|---|
| Impossible level | nobody finishes it | the level |
| Sudden jump in difficulty | a jump. Losses at one spot are not enough | the level |
| Far too easy level | too easy | the level |
| Pay wall | paying players pass, others do not | the level |
| Stuck | the game hangs there | the level |
| Broken save | the game does not survive a damaged save | the file |
| Button off a small screen | it is partly outside | the button |
| A false choice | which kind: the two roads play the same, or one is never worse. And which road that is | the choice |
| A swallowed touch | not part of this exam, see [touch.gd](../touch/) | |

- 27 games for each mistake: 3 severities, 3 places (early, middle, late), 3 seeds. No two of them share a seed.
- **False alarm:** the same thing said about a healthy game, or about another level.
- A run without a result counts as not found.
- **False choice:** before the game the player takes the high or the low road. In the healthy twin each road is easier on some levels. In a broken game the low road changes nothing (or its gaps differ by 1 or 2 percent), or is the easier one everywhere, or the harder one everywhere.
- Whether a level can be finished is worked out from the rules of the game, not by the bots.
- Change the tools only while looking at the tuning set. The test set is opened once, when the code is done. If something is changed afterwards, it needs new seeds.

## What it does not say

These are two tiny games of our own with mistakes that we thought of. The shares hold for them and say little about yours. With 27 games a result of 0 false alarms still allows up to 12%.

## Results now

Climbers now measure only where something looks odd, and levels that are too easy and false choices are looked for with them. `set=third` was opened once, after that was finished: 27 new games for each mistake.

| Mistake | Found | 95% interval | Mild, medium, strong (of 9 each) |
|---|---|---|---|
| Impossible, stuck, broken save, button off a small screen | 27 each | 88 to 100% | 9, 9, 9 |
| Far too easy level | 27 | 88 to 100% | 9, 9, 9 |
| Sudden jump | 25 | 77 to 98% | 7, 9, 9 |
| False choice | 25 | 77 to 98% | 8, 8, 9 |
| Pay wall | 24 | 72 to 96% | 6, 9, 9 |

- No healthy twin was blamed for any of these mistakes: 0 of 27 each.
- In 2 broken games a second level was named with another mistake than the one in the game: once too easy, once a jump.
- We had asked for at least 24 jumps, too easy levels and pay walls and 18 false choices before the code was written. Pay walls only just made it.
- It took three repairs, all made while looking at the tuning set only. The last ones were about time: see [measuring only where it is needed](../guess/README.md#measuring-only-where-it-is-needed).

## Results with climbers on every level

Since then other players measure how much each level forgives, see [a guess in the adapter](../guess/README.md). `set=second` was opened once, after that was written: 27 new games for each mistake.

| Mistake | Found | 95% interval | Mild, medium, strong (of 9 each) |
|---|---|---|---|
| Impossible, stuck, broken save, button off a small screen | 27 each | 88 to 100% | 9, 9, 9 |
| Sudden jump | 27 | 88 to 100% | 9, 9, 9 |
| Pay wall | 25 | 77 to 98% | 7, 9, 9 |
| Far too easy level | 20 | 55 to 87% | 2, 9, 9 |

- No healthy game was called broken: 0 of 27.
- In 11 of the 27 games with a far too easy level, a normal level beside it was called a jump. We repaired that afterwards: written again from the same recorded runs, the reports blame none, and still find all 27 jumps. New games have not confirmed it yet.
- 9 of 9 repairs of the strongest jumps worked.
- All 27 jumps here are gaps that got narrower. With other games the same version found 20 of 25.

## Results without them

8 players of each kind on each level, Godot 4.7.2, 27 games for each mistake. The test set was opened once, after the code was finished.

| Mistake | Before this exam existed (tuning set) | Now, tuning set | Now, test set | 95% interval |
|---|---|---|---|---|
| Impossible level | 27 | 27 | 27 | 88 to 100% |
| Stuck | 27 | 27 | 27 | 88 to 100% |
| Broken save | 27 | 27 | 27 | 88 to 100% |
| Button off a small screen | 27 | 27 | 27 | 88 to 100% |
| Pay wall | 9 | 26 | 22 | 63 to 92% |
| Sudden jump | 0 | 22 | 20 | 55 to 87% |
| Far too easy level | 0 | 20 | 19 | 52 to 84% |

- By severity on the test set, from mild to strong: jump 5, 6 and 9 of 9, too easy 2, 8 and 9, pay wall 6, 7 and 9.
- No healthy game was called broken: 0 of 27, which still allows up to 12%.
- In broken games "too easy" was said 4 times about the wrong level. The level beside an impossible one looks easy.
- Explanations of losses ("the player saw it too late") appeared in 54 of 54 healthy games before, now in 1 of 54.

**Do the repairs help?** `exam.gd -- repair=yes set=test` lets `try.gd` look for a repair for the 9 strongest jumps, and other players check it. The extra trouble has to shrink by at least half, and the level must not become easier than those beside it by more than half a loss. 9 of 9 did, from 2.3 to 4.9 extra losses for each player down to between -0.1 and 0.7. On the tuning set it was first 7 of 9: two repairs overdid it, until `try.gd` learned to test the middle between too little and too much. This is the easy case: the adapter offers exactly the value that was broken.
