---
title: 3D that looks drawn
example_games: Guilty Gear Xrd, Honkai Impact 3rd
checked: 2026-12-30
---
# 3D that looks drawn

3D characters with hard edges between light and shadow, outlines, and stiff, posed movement.

## How it works

- In Guilty Gear Xrd each character has a light of its own, and artists decide point by point how easily an area falls into shadow [1].
- Its outlines are a second, darker copy of the model, grown a little and drawn behind it [1]. Honkai Impact 3rd also uses outlines made from geometry, with a width that artists can change along the model [2].
- Honkai Impact 3rd shades faces less than the rest of the body, so they stay clean [2].
- Movement matters as much as shading. Guilty Gear Xrd removes the smooth motion between poses, and every frame is posed by hand [1].
- **In Godot:** set Diffuse Mode to Toon in a `StandardMaterial3D` and turn ambient light down. For the outline add a second pass that is black, unshaded, with Cull Front and some Grow, or use the Outline stencil mode from Godot 4.5 on [3].

## Good for

Games where the camera moves around the characters, or where one model needs many outfits and moves.

## Watch out for

- A toon shader on an ordinary model does not look like anime. The faces, the poses and the light do most of the work.
- Guilty Gear Xrd uses about 40,000 triangles and 500 bones for a character [1]. That is a fighting game with few characters on screen, not a target for a phone.
- Outlines draw every character twice. Measure on a cheap phone early.
- Outlines tear open on models with hard edges. The model needs smooth shading [3].

## Sources

1. [Arc System Works, GuiltyGearXrd's Art Style (talk slides)](https://www.ggxrd.com/Motomura_Junya_GuiltyGearXrd.pdf)
2. [miHoYo, anime rendering in Honkai Impact 3rd (talk slides)](https://docswell.com/s/UnityJapan/KWLQP5-unite-tokyo-20183rd)
3. [Godot docs, StandardMaterial3D](https://docs.godotengine.org/en/latest/tutorials/3d/standard_material_3d.html)
