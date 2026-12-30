---
title: Loot
model: models/loot.gd
example_games: Legend of Mushroom
checked: 2026-12-30
---
# Loot

One hero and a stream of random gear. The player keeps what is better, sells the rest, and improves the box the gear comes from.

## How it works

- In Legend of Mushroom, bosses drop lamps. Each lamp gives one random piece of gear for one of 10 slots [1].
- Gear that is not worn is sold for gold and experience, and that experience is the main way the hero levels up [1]. A bad drop is never worthless.
- The lamp itself has a level. Raising it costs gold and time and makes rare gear more likely [1].

## Good for

A single character, very short decisions (wear or sell), and small teams: one hero, many item pictures.

## Watch out for

- Boxes only open while the game is open. In our model this is the idea where playing more pays most: a player with one short visit a day gets 83% of the growth of a devoted one.
- Thousands of items need automatic selling. The game added filters for that after its opening part [1].
- If boxes are sold for money, the same rules apply as for [duplicates](duplicates.md).

## Sources

1. [Deconstructor of Fun, The Magic of Legend of Mushroom (2024)](https://www.deconstructoroffun.com/blog/2024/4/15/the-magic-of-legend-of-mushroom)
