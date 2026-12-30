# Moth, the enemy

It wants the light as much as the player does. Not evil, only hungry.

## Look

- **Silhouette:** a wide triangle, point down. The player is a tall bell, so the two can be told apart as black shapes.
- **Colours:** wings `moth`, close to the sky. The eyes and wing tips are `danger`, and brighten 0.2 s before it dives.
- **Size:** 0.9 m from tip to tip, drawn at three quarters of the player, so that three fit on the screen.

## Behaviour that the art has to show

Hovers 2.5 m above the ground, sees the lantern from 5 m, folds its wings for 0.45 s (this is the warning), dives. Misses if the player has moved more than 0.6 m. One lit lamp sends it away.

## Prompt

> Low-poly moth in Blender, 0.9 m wide, 0.5 m high, 0.4 m deep. Fat body like a seed, two pairs of flat triangular wings, two feather-like feelers. Body centre at the origin, face along -Y. At most 900 triangles, 1 material with a palette picture: body #5B5273, wings #B9AFC9, eyes and wing tips #D8503F.
> Bones: Root, Body, LeftWing, RightWing. Actions on NLA tracks at 30 fps: fly-loop 12 frames, wings up and down once, body moves 4 cm against them; dive 24 frames, wings fold straight up until frame 12, at frame 14 they snap down and the body tips 60° forward, then glides.

## Check

```json
{
	"id": "moth", "kind": "character", "role": "enemy",
	"file": "res://art/moth.glb",
	"height": 0.5, "width": 0.9, "origin": "center",
	"triangles": 900, "materials": 1, "texture": 64, "bones": 6,
	"colours": ["moth", "stone", "danger"],
	"clips": [
		{"name": "fly", "seconds": 0.4, "loop": true},
		{"name": "dive", "seconds": 0.8, "events": {"warn": 0.0, "contact": 0.47}}
	]
}
```
