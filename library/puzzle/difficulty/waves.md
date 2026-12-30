---
title: Waves
model: models/waves.gd
example_games: Candy Crush, Gardenscapes, Portal
checked: 2026-12-30
---
# Waves

A hard level now and then, with something easier right after it.

## How it works

- In Candy Crush difficulty is varied on purpose instead of always rising. A very hard level is commonly followed by something lighter [1].
- Playrix found several very hard levels in a row in Gardenscapes and fixed them, because players "can get demoralized and stop playing" [2].
- The Portal team noticed the same with complicated puzzles and put simpler timed tasks between them [3].
- SayGames tests both smoother curves and stronger spikes. Sometimes the first helps and sometimes the second, and only testing tells which [4].

## Good for

Long level games where a win should sometimes feel big.

## Watch out for

- The size of the spike decides everything. Our model uses a big one every five levels and loses the most beginners. Try your own size with `plan.gd`. There, help after losses kept more beginners than smaller spikes did.
- If a spike is always followed by an offer to buy help, players notice. Do not make a level hard to sell the way out.

## Sources

1. [PocketGamer.biz, interview with a product manager at King](https://www.pocketgamer.biz/crafting-candy-crushs-difficulty-blockers-level-design-ai-and-the-complexity-staircase)
2. [Game World Observer, Playrix on levels and elements in match-3](https://gameworldobserver.com/2019/09/27/playrix-levels-elements-match-3) (2019)
3. [Portal developer commentary](https://theportalwiki.com/wiki/Portal_developer_commentary) (transcript on a community wiki)
4. [SayGames, How to work with difficulty in hybrid puzzles](https://blog.say.games/posts/how-to-work-with-difficulty-in-hybrid-puzzles-so-players-dont-leave--but-stay-and-pay)
