# How the lamplighter moves

**Character in one line:** a heavy coat on young legs. The body lags a little, the feet never do.

30 frames a second, on the spot. The game moves him, so the feet have to keep its pace.

| Clip | Seconds | Poses that matter |
|---|---|---|
| idle | 2.0, repeats | Breath in the chest, head follows 0.1 s later, lantern last. 1 cm of movement, no more |
| run | 0.5, repeats | Contact, down, passing, up, then mirrored. 2 m for each cycle at 4 m/s. Each foot is on the ground for 28% of it, then both are in the air. Chest leans 11° forward and turns against the hips |
| jump | 0.4 | Starts in the squat, because the jump itself has no delay. Arms up at 0.14 s, knees tucked from 0.12 s. The last pose holds until landing |
| light | 0.5 | Back 0.07 s (anticipation), forward to 0.17 s, held for 0.1 s so that the eye can read it, then 0.23 s of recovery |

**Overlap:** hips lead, chest 1 frame later, head 2, pole 3. **Blend:** 0.1 s between idle and run, 0 s into jump and light.

## In Godot

Clips whose name ends in `-loop` repeat after the import, and Godot removes the ending. `light` plays above the legs in an `AnimationTree` with a filter on Spine and its children, so that he can light a lamp while running. Hit and light test at `contact`, on the bone `Tip`, open for 0.1 s.

## Prompt

> Animate the armature Lamplighter in Blender at 30 fps. Four actions, each on an NLA track of its own: idle-loop 60 frames, run-loop 15 frames, jump 12 frames, light 15 frames. On the spot: Root never moves.
> run-loop: during the 28% of the cycle in which a foot is on the ground, its ankle moves straight back at exactly 4.0 m/s and stays at the height of the rest pose. Solve the legs with two-bone IK and key the result on every frame. Left foot lands at frame 0, right foot at 7.5. Lean the chest 11° forward.
> light: Tip pulls back until 0.07 s, is farthest forward (0.75 m in front of the origin) from 0.17 to 0.27 s, and is back in the idle pose at 0.5 s.
> The last frame of a loop equals its first. Show me run-loop at frames 0, 2, 4, 7, 9 and 12 from the side.

## Check

```json
{
	"id": "lamplighter_moves", "kind": "animation", "for": "lamplighter",
	"clips": [
		{"name": "idle", "seconds": 2.0, "loop": true},
		{"name": "run", "seconds": 0.5, "loop": true, "speed": 4.0, "events": {"step_left": 0.0, "step_right": 0.25}},
		{"name": "jump", "seconds": 0.4, "events": {"leave": 0.0}},
		{"name": "light", "seconds": 0.5, "events": {"contact": 0.17}, "reach": {"bone": "Tip", "distance": 0.75}}
	]
}
```

By eye: weight on the front foot, no knee that snaps straight, no hand inside the coat.
