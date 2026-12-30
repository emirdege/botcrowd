---
title: Prestige
model: models/prestige.gd
example_games: Cookie Clicker
checked: 2026-12-30
---
# Prestige

When growth slows down, the player starts over and keeps a permanent bonus. The second climb is faster than the first.

## How it works

- The bonus depends on everything earned so far, with a root so that it cannot explode. In Cookie Clicker the prestige level is the cube root of all cookies ever baked, counted in trillions [1].
- Each of those levels adds 1% to production, and the levels add up [1].
- Something must survive the reset. Cookie Clicker keeps the upgrades bought with its prestige currency [1].

## Good for

Making a small amount of content last longer, and players who enjoy planning when to reset. It sits on top of another idea, most often [generators](generators.md).

## Watch out for

- The first reset scares people. Show what they keep and what they gain before they press the button.
- If the bonus is too small, starting over feels like a punishment. Our model only resets when the bonus at least doubles.
- For a role-playing character, losing everything can hurt the story. Resetting the world and keeping the hero is one way around it.

## Sources

1. [Cookie Clicker Wiki, Prestige](https://cookieclicker.wiki.gg/wiki/Prestige) (community wiki)
