---
title: Simple 3D with big pixels
example_games: A Short Hike, Easy Delivery Co.
checked: 2026-12-30
---
# Simple 3D with big pixels

Simple 3D models, drawn at a low resolution on purpose. The missing detail becomes the style.

## How it works

- A Short Hike was meant to be "a 3D game where the pixels are a core part of the aesthetic". It uses flat shading and a soft outline so things stay readable, and one person made nearly everything but the music [1].
- The developer of Easy Delivery Co. chose simple models with pixelated textures because it was the fastest way back to coding [2].
- The same means give different moods. Easy Delivery Co. has no sun and no shadows, only one colour that changes with the time of day, and fog in the same colour [2].
- **In Godot:** draw the 3D scene in a small `SubViewport` and show it enlarged without smoothing.

## Good for

Programmers who model a little, and calm, eerie or nostalgic games.

## Watch out for

- Tiny text and thin lines disappear. Draw the menus at full resolution.
- Moving pixels can make people dizzy. Let players change the pixel size, as A Short Hike does [1].

## Sources

1. [PlayStation Blog, the creation of A Short Hike](https://blog.playstation.com/2021/08/05/crafting-a-tiny-open-world-a-look-behind-the-scenes-at-the-creation-of-a-short-hike/)
2. [80 Level, Inside the making of Easy Delivery Co.](https://80.lv/articles/inside-the-making-of-easy-delivery-co)
