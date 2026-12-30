---
title: Planned pack
model: models/planned_pack.gd
example_games: Pure
checked: 2026-12-30
---
# Planned pack

Rivals follow a plan around the player: some start ahead and fade, some stay near, some fall back.

## How it works

- In Pure each rider gets a wanted distance to the player that changes during the race. One group starts 500 metres ahead and ends level with the player [1].
- The game adjusts how well riders perform tricks and jumps instead of simply making them faster, so it is harder to notice [1].
- Riders stop improving in the last fifth of the race, so that the player can still recover from a mistake [1].

## Good for

Single-player arcade racing where each race should tell a small story.

## Watch out for

- It is the most work of these ideas. The author, a programmer on the game, describes plain rubber banding as unfair and easy to spot [1].
- Careful with the numbers. Our first version of this model had a delay in it that made nearly everybody lose, whatever their skill.
- If the plan decides too much, driving well stops mattering. In our model experts win 4 of 10 races and beginners 2.

## Sources

1. [Eduardo Jimenez, The Pure Advantage: Advanced Racing Game AI](https://www.gamedeveloper.com/design/the-pure-advantage-advanced-racing-game-ai)
