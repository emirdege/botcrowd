---
title: Generators
model: models/generators.gd
example_games: AdVenture Capitalist, Cookie Clicker
checked: 2026-12-30
---
# Generators

The character owns many small sources of strength (skills, helpers, tools). Each one costs a little more every time it is bought.

## How it works

- Price of the next one = base price × growth^owned. Income grows in a straight line, price grows exponentially, so every source slows down and the next one takes over.
- Cookie Clicker raises a building's price by 15% each time [1]. AdVenture Capitalist's lemonade stand uses 7% [2].
- Bonuses at round numbers (25, 50, 100 owned) give small goals between big ones. This is a common addition and not taken from the sources below.

## Good for

A first idle game, short visits, and players who like many small purchases. It is also the easiest to build: one formula and a list.

## Watch out for

- It is front-loaded. In our model a player who comes three times a day has 85% of a month's growth on the first day.
- "Buy the cheapest" is often the whole strategy. Add choices that exclude each other.
- With no new layer it ends. Plan what comes after the last source, for example [prestige](prestige.md).

## Sources

1. [Cookie Clicker Wiki, Buildings](https://cookieclicker.wiki.gg/wiki/Buildings) (community wiki)
2. [Anthony Pecorella, The Math of Idle Games, Part I](https://gamedeveloper.com/design/the-math-of-idle-games-part-i)
