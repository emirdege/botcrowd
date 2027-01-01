# A guess in the adapter

The adapter says how far a player stays away from danger. That number is a guess of whoever writes it, and it used to decide whether a hard level was noticed: with a wide distance nobody loses, with a narrow one everybody does. These games test whether the tools find the hard level anyway.

```sh
godot --headless --path . --script res://example/guess/check.gd                    # short, for every change
godot --headless --path . --script res://example/guess/check.gd -- full=yes set=4  # five games, five distances each. Many minutes
```

## Rules, fixed before the first line of code

- Another AI (Codex) wrote the games and planted one jump in each: something in one level is halved. The tools were frozen before a set was opened.
- Every game is played with five distances, from almost none to far too much, broken and healthy: 25 broken runs and 25 healthy ones for each set.
- **Found** means that the report names the jump on the right level. "Could not measure" counts as missed.
- Passed: at least 23 of 25, at least 4 of 5 in every game, no jump in a healthy game or on a wrong level, and at most 3 times as long as before.

## Results: not passed

Every set was opened once. After each one the tools were changed, so each row is about another version, and the rows must not be added up. Numbers are from Godot 4.7.2.

| Set | Before | New | Games found with 4 or 5 of 5 distances | Jumps in healthy games | Time |
|---|---|---|---|---|---|
| 1 | 3 of 25 | 6 of 25 | | 0 of 25 | |
| 2 | 10 of 25 | 23 of 25 | 4 of 5 | 0 of 25 | 3.0 times |
| 3 | 4 of 25 | 20 of 25 | 4 of 5 | 0 of 25 | 2.7 times |
| 4 | 6 of 25 | 20 of 25 | 4 of 5 | 0 of 25 | 4.2 times |

What was missed, and what changed because of it:

- **Set 1:** only worse hands were tried, always with the author's distance. Since then every climber tries other distances too, and there is a second measure: how rarely a player may decide.
- **Set 2, `trim`:** two distances were just below the limit. The limit went from 0.5 to 0.4 octaves.
- **Set 3, `foundry`:** a warning became shorter, and nothing measured how late a player may see something. Now a third measure does. This set also had one jump on a wrong level of a broken game.
- **Set 4, `sheepdog`:** missed with every distance. The pen is half as wide, but the measures hardly change, and the usual players win about as rarely in both versions. After this set the measuring itself was not changed any more. Two things in the report were: measurements that hang or have script errors no longer count, and a level beside one that is far too easy is no longer called a jump (the [older exam](../exam/README.md) showed that). Writing the reports of sets 3 and 4 again from the recorded runs gives the same numbers, without the wrong level in set 3.

So the distance no longer decides: in set 4 every game was found with all five distances or with none. Whether a jump is found at all still depends on the kind of game.

## Measuring only where it is needed

Climbers used to play every level, which made a run 3 to 4 times as long. Now two of each kind go first. Where they see a difference, at least five others measure that level and those beside it again, and **only these others decide**. If the first ones counted too, the same chance that made a level look odd would confirm itself: our first try did that and called 13 of 27 healthy games broken. When the second look raises a new doubt beside a level that only the first two have measured, that level is measured too, until no doubt is left.

To save time, every second one of the others goes first and the rest follow only where the doubt is still there. One kind of climber goes after the other, the one that sees most first.

On 20 small games a run now takes 1.9 times as long as without climbers (median; at most 2.7 in 18 of them, but 3.9 and 16 times in the two slowest, whose levels differ a lot). On the same 20 games, each with five distances, it found 95 of 100 jumps and blamed no healthy level. All five misses are one game, `sheepdog`, where no distance helps. We looked at these 20 games while we worked, so this is no blind test.

`climbers=0` lets all of them play every level, as before.

## What it does not say

- Twenty small games by one author, each with one value halved. Yours is different.
- Only real-time games. In turn-based games `judge()` is a guess too, and nothing tests it.
- The adapter has to multiply its distance with `p.care`. `check_adapter.gd` says when that changes nothing.
- No real person played any of this.
