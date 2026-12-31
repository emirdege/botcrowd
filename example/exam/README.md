# The exam

Do the tools find real mistakes, and do they leave healthy games alone? `exam.gd` makes games with one mistake each, and a healthy twin of every one that differs in nothing else, runs the tools on them and counts.

```sh
godot --headless --path . --script res://example/exam/exam.gd                          # short, for every change
godot --headless --path . --script res://example/exam/exam.gd -- full=yes              # the games to work with
godot --headless --path . --script res://example/exam/exam.gd -- full=yes set=test     # the games kept for the end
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
| A choice that changes nothing, a swallowed touch | no tool looks for them yet | |

- 27 games for each mistake: 3 severities, 3 places (early, middle, late), 3 seeds. No two of them share a seed.
- **False alarm:** the same thing said about a healthy game, or about another level.
- A run without a result counts as not found.
- Whether a level can be finished is worked out from the rules of the game, not by the bots.
- Change the tools only while looking at the tuning set. The test set is opened once, when the code is done. If something is changed afterwards, it needs new seeds.

## What it does not say

These are two tiny games of our own with mistakes that we thought of. The shares hold for them and say little about yours. With 27 games a result of 0 false alarms still allows up to 12%.

## Results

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
