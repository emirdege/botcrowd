---
title: Illustrations that move
example_games: Emberstoria
checked: 2026-12-30
---
# Illustrations that move

Characters stay 2D drawings, and a tool bends and moves their parts.

## How it works

- Square Enix used Live2D in Emberstoria to get characters with realistic proportions without leaving 2D [1].
- Its lead engineer says the drawing keeps its original feel while it moves, which 3D cannot copy [1].
- Illustrators draw freely, and a separate person cuts the drawing into layers and rigs it [1].
- **In Godot:** simple versions work with the built-in 2D skeletons and `AnimationPlayer`: breathing, blinking, hair, and a few mouth shapes.

## Good for

Story scenes, character menus, card and idle games.

## Watch out for

- Characters can hardly turn around. It does not fit free movement in a 3D world.
- A drawing must be cut into layers with the hidden parts painted too. Ask the illustrator for that before they start.
- Live2D and similar tools have their own licences. Check the terms and whether they work with Godot.

## Sources

1. [Automaton, interview on Live2D in Emberstoria](https://automaton-media.com/en/?p=52522)
