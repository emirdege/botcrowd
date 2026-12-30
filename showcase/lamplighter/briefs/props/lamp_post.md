# Lamp post

What the whole game is about: dark, then lit. The largest moment of joy in the level, so it gets the most triangles of all props.

## Look

2.4 m high, twice the player, so that its top is visible over every ledge. Cast iron, slightly crooked. The glass sits at 1.9 m: high enough to need the pole, low enough to reach from the ground.

## States

Dark: glass `stone`. Lit: the same mesh, the glass material switched to `hero` with emission, plus an `OmniLight3D` with a range of 5 m and no shadow. At most four are lit on one screen.

## Prompt

> Low-poly lamp post in Blender, 2.4 m high, foot 0.5 x 0.5 m, slightly crooked. Six-sided lantern head whose glass centre is at 1.9 m. Foot at the origin. At most 700 triangles, 2 materials: Iron (#5B5273) and Glass (#39324A). A second object Post-colonly, a six-sided prism of 0.2 m width up to 1.6 m, for the collision. Export both in one GLB.

## Check

```json
{
	"id": "lamp_post", "kind": "prop",
	"file": "res://art/lamp_post.glb",
	"size": [0.5, 2.4, 0.5], "origin": "bottom", "collision": true,
	"triangles": 700, "materials": 2,
	"colours": ["stone", "ground", "hero"]
}
```
