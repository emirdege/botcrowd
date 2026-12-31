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
