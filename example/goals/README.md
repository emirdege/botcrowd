# Players with goals

`harbour.gd` is a small economy of 20 trips with a shop, gifts, ads and two kinds of money. One of seven mistakes can be put into it. `check.gd` sees whether `goals.gd` still finds each of them, blames no healthy game, and can play every finding again in a new process.

```sh
godot --headless --path . --script res://example/goals/check.gd              # short, for every change
godot --headless --path . --script res://example/goals/check.gd -- full=yes  # 9 games for each mistake
```

## How often is it right?

Somebody else (another AI, Codex) wrote small economies of 20 to 30 levels without knowing the tool. Each has 7 mistakes in 3 strengths and a healthy twin of every one. We did not look at a game or its key before the tool had played it, and the limits were written down before the first line of code.

It took three exams, each with three new games. After the first two we looked at what went wrong, repaired the tool and had new games written.

| Mistake | First exam | Second | Third | Asked for (of 9) |
|---|---|---|---|---|
| Money from nothing | 8 | 9 | 9 | 8 |
| A reward given again | 9 | 9 | 9 | 8 |
| Something skipped | 9 | 9 | 7 | 7 |
| Money that piles up | 9 | 9 | 9 | 7 |
| Money that is short | 9 | 9 | 9 | 7 |
| A pay wall | 6 | 6 | 9 | 7 |
| A product that helps nobody | 3 | 9 | 9 | 7 |
| False alarms in 63 healthy games | 4 | 2 | 0 | at most 2, and 1 of a kind |

- Every finding told in the third exam showed again in a new process, and no step could be left out.
- Half of the runs took less than 10 seconds (8 at once on a PC with 12 threads), the longest 46.
- **A value that repairs it** was suggested in only 11 of the 27 cases with money from nothing, piling or short money. We had asked for 21. A later version suggested one in 26 of the same 27, but when other players tried those values, only 13 held. So we changed the search: every try starts with a fresh adapter, and two other groups of players have to agree before a value is named. In a new blind test with three economies it had never seen, asked for at least 7 of 9 for each kind, it suggested a value in 27 of 27 cases. All 27 held with players who had no part in the search, and no new finding appeared. The test games are small, and a suggestion takes up to a few minutes.

## Which goals help?

We tried five: looking for loopholes, never spending, spending at once, trying everything, and wanting no effort. Each was left out in turn. Only looking for loopholes and wanting no effort found something that the others missed, so only these two are in the tool. In the third exam nobody without a goal found a skip, but everybody found the money from nothing.

## What it does not say

- These are small games made for an exam, with one mistake each. Real games have more money, more rules and mistakes nobody thought of.
- The adapter was written together with each game. In your game Claude writes it, and what it forgets is not tested.
- A skip that hardly anybody can afford is hardly tried. Both misses of the third exam are skips, and so is one in a game of the second.
- For a pay wall and short money, the steps show that a player is stuck there, not why.
- When money is broken, a product can look useless only because of that. The report says so.
