# Animation brief

## Say this

1. **Character in one line:** heavy or light, proud or afraid. It decides more than any curve.
2. **A row for each clip:** seconds, whether it repeats, and the **poses that matter** with their time. An animator needs the extremes, not a feeling.
3. **Events:** the moment a foot lands, a hit counts, a hand lets go. Rules, sounds and effects start on these, so they stand in the brief with a name and a time.
4. **On the spot or travelling.** On the spot is the usual way: the game moves the body. Then the feet have to run at the speed of the game.
5. **Overlap:** what leads, what follows and how many frames later. Hips, chest, head, what is carried.
6. **Blending:** seconds between clips. Attacks and jumps start at once.

## Which clips

Write down what the player can do and what can happen to the figure, and give each a clip only if it is seen for longer than 0.2 s. A first version needs idle, move and the one action the game is about. Hurt and win can start as squash, a flash and a turn in code.

## Start with

| Clip | Seconds | Poses |
|---|---|---|
| Idle | 1.5-3, repeats | Chest first, head later. 1-3% of the height |
| Walk | 1.3 body heights for each cycle: `seconds = 1.3 x height / speed` | Contact, down, passing, up, mirrored. A foot is always on the ground |
| Run | 1.5-2 body heights for each cycle | The same, and both feet are in the air between the steps |
| Jump | Leaves on the first frame | Stretch while rising, tuck at the top. The squat belongs into the landing |
| Attack of the player | Contact within 0.1-0.2 s | Short back swing, fast through, **hold 2-3 frames at the contact**, then recover |
| Attack of an enemy | Contact after `reaction` + 0.1 s or later | The warning is a pose with another silhouette, not only a colour |
| Aim of an enemy | Stands still from `reaction` + 0.1 s before the contact, better 0.6 s on a phone | A warning that follows the player until just before the hit is no warning |
| Hurt | 0.15-0.3 | The first frame is the farthest one |
| Tile or card | 0.12-0.2 to move, 0.08 to land | Squash 10% on landing, neighbours answer 1 frame later |

2D by hand: 8-12 drawings a second look alive. Hold the important ones longer instead of drawing more.

## Mistakes that come back

- **Sliding feet.** On the ground an ankle moves back at exactly the speed of the game. `briefs.gd` measures it. Say the speed in the prompt, not only "a run cycle".
- **The loop jumps.** The last frame equals the first.
- **It plays once and stops.** The name in Blender ends in `-loop` ([docs](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/node_type_customization.html)). Godot repeats it and removes the ending from the name.
- **Only one clip arrives.** Each action needs its own NLA track, and the export mode has to be `NLA_TRACKS` or `ACTIONS`.
- **The hit does not match the picture.** Say which bone is where at the contact. A bone at the tip of the weapon makes it exact.
- **What is thrown appears next to the hand.** Start it at the position of the hand bone, in the frame in which the hand opens, after a back swing that can be seen from the camera of the game.
- **Everything moves at once** and looks like a puppet. Shift the followers by 1-3 frames.

## Fields

`for` (id of the character), `file` only if the clips are not in the file of the character, `feet` (bones, if they are not called foot), and `clips`, each with `name` (without `-loop`), `seconds`, `loop`, `speed` (only for moving on the ground), `events` {name: seconds; `contact` is the hit, `aim` the moment the target no longer follows the player}, `reach` {`bone`, `distance` in front of the origin}, `travels`: true for root motion. 2D: `row`, `frames`.
