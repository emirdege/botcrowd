# Lamplighter, the player

An old man on his last evening shift. Slow to speak, quick on his feet. He carries the only light in the level.

## Look

- **Silhouette:** a bell (the coat) under a disc (the hat), with one long thin diagonal (the pole). Recognisable as a black shape at 40 px. Nothing else in the game has a wide flat brim.
- **Proportions:** 3 heads tall. Head and hat are 35% of the height, because the face is only about 30 px high on a phone.
- **Values:** the coat is dark, the face and beard are the lightest large area. The eye goes to the face, then to the lantern.
- **Colours:** coat 60%, skin and beard 25%, `danger` red only on the scarf, `hero` gold only on hat band, buttons and lantern.
- **Leave out:** fingers, folds, laces, texture of cloth. They flicker at this size.

## Build

- 1.2 m high with hat, 0.6 m wide for collisions (a capsule in Godot). The hat and pole may reach over it.
- Feet at the origin, face along -Y in Blender. All transforms applied.
- Rigid parts, each held by one bone. No cloth simulation. The scarf hangs from the chest.
- Bone names of Godot's humanoid profile (Hips, Spine, LeftUpperLeg, LeftFoot ...), and `Pole` and `Tip` behind the right hand. The game hangs its light on `Tip` and tests the hit there.
- One material for everything, with a 32 x 4 px picture of the palette. A second, glowing one for the glass.

## Prompt

> Build a low-poly game character in Blender with Python, in small steps, and look at the viewport after each step. An old lamplighter, 3 heads tall, 1.2 m high including a wide flat-brimmed hat, bell-shaped coat to the knee, short beard, round nose, red scarf, heavy boots. His right hand holds a thin 0.8 m pole that points forward and up, with a small six-sided lantern hanging at its tip. Simple turned shapes, smooth shading with hard edges above 50 degrees. No fingers, no folds.
> Metres. Feet at 0,0,0. Face along -Y. At most 5,000 triangles after triangulation, 2 materials, one 32 x 4 px palette picture with closest filtering, UVs of each part on its colour: coat #2F5D62, hat and trousers #24474B, skin #E8B796, beard #F7EFE0, scarf #D8503F, gold #F2B441. The glass glows, #F2B441.
> One armature, at most 20 bones, named as in Godot's SkeletonProfileHumanoid (Root, Hips, Spine, Head, LeftUpperArm, LeftLowerArm, LeftHand, LeftUpperLeg, LeftLowerLeg, LeftFoot, the same for Right), plus Pole under RightHand and Tip at the lantern. Every part follows exactly one bone.
> Show me front, side and a black silhouette at 40 px before you rig. Export as GLB with modifiers applied.

## Check

```json
{
	"id": "lamplighter", "kind": "character", "role": "player",
	"file": "res://art/lamplighter.glb",
	"height": 1.2, "width": 0.6, "origin": "feet",
	"triangles": 5000, "materials": 2, "texture": 64, "bones": 20,
	"colours": ["hero", "coat", "skin", "danger"]
}
```

By eye: is he found in one second in a full level? Does the lantern stay visible in every pose?
