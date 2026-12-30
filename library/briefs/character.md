# Character brief

## Say this

1. **Role in one sentence**, and what the player should feel on seeing it.
2. **Silhouette:** the one or two basic shapes, and the feature nobody else in the game has. Test: a black shape at the size it has on a phone.
3. **Proportions** in heads, and what is larger than in nature. The smaller the figure on the screen, the larger the head, hands and tool. Below about 60 px a face is two dots.
4. **Values and colours:** where the lightest area is (that is where the eye goes), shares of the palette, what the accent marks.
5. **What to leave out.** Whatever is smaller than 2 px on a phone flickers.
6. **Build:** height, origin, parts, bones, materials.
7. **Variants**, if there are any: what changes (colour, hat, size) and what never does.
8. **States** the art has to show: hurt, angry, asleep, upgraded.

## A figure people want to have

In a blind comparison a fox whose feet did not slide and whose letter really left the hand lost 0 to 3 against one with a smile. The face and the clothes come first, the measurements after.

- **Give the face its own round.** Render the head alone, from the front and at the angle of the game, larger than it will ever be seen. Repair it until a stranger would name the mood in one word.
- **Eyes:** large, dark, with one light spot at the same side in both. Brows or lids carry the mood. A figure that has to be liked needs a mouth that can be seen, with corners that go up; an enemy needs brows that go down.
- **A light patch must not become a moustache or a beard.** A muzzle goes under the mouth and up the cheeks, not in one straight band across. Look at the picture and say what it could be mistaken for: in shape, age and sex as well.
- **Judge it at game size too,** next to the box it replaces. If the face is lost there, the head is too small: 2 to 2.5 heads for a figure under a fifth of the screen height. Compare two head sizes before you build the clips.
- **Both directions.** What tells who it is (bag, badge, tool) has to be seen when it faces left as well.
- **Material by contrast, not by one colour.** Rust is worn paint with rust breaking through at edges and rivets, not an orange-brown body. Old wood, moss, dirt: the same. Say what it was before.
- **Clothes with a few clear lines:** an edge in a light colour at collar, cuffs and hat, one badge, one thing that tells the job from behind too. Legs and arms in values that differ from the body, or they melt together when it runs.
- **Large stones, plates and limbs need light edges** in the colour of the palette. From far away they are otherwise one dark lump.
- **Not the same on both sides:** one larger arm, a patch, a plant on one shoulder. It is the thing people remember.

## Start with

| What | Value | Why |
|---|---|---|
| Triangles, 3D | what `briefs.gd` prints as enough, for the player. Enemies in groups a third of it or less | [Google](https://developer.android.com/games/optimize/geometry): keep triangles above 10 px in area |
| Materials | 1, plus 1 if something glows or is transparent. Never above 3 | [Unity](https://docs.unity3d.com/2018.4/Documentation/Manual/ModelingOptimizedCharacters.html): two or three are enough in almost all cases |
| Texture | One tiny palette picture for flat colours. Otherwise the next power of two above twice the height in pixels | Front and back share it |
| Bones | 15-25 without fingers | Each costs time for every figure on the screen |
| Rest pose | T-pose with Godot's humanoid names, if clips from elsewhere will be used | [Retargeting](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/retargeting_3d_skeletons.html) |
| 2D frame | Figure plus a quarter on each side, drawn at the height `briefs.gd` prints | Room for swings, sharp on good phones |

## Mistakes that come back

- **It faces the wrong way.** The face looks along **-Y in Blender**, which is **+Z in Godot** ([docs](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/model_export_considerations.html)). In code use `look_at(target, Vector3.UP, true)`.
- **Scale not applied.** The mesh looks right and every collision shape is wrong.
- **Procedural materials.** Noise and ramp nodes of Blender do not come along. Plain colours, a picture, or bake.
- **Asking for "detailed" or "high quality".** That gives buttons on buttons. Name three shapes and what to leave out.
- **Organic bodies from code alone** come out stiff. Blender through Python is strong at turned, mirrored and stacked shapes: robots, dwarfs, toys, insects, animals made of balls. For a realistic human start from a ready body and say so.

## Fields

`role` (`player`, `enemy`, `other`), `height`, `width` (of the collision, not of the hat), `origin` (`feet`, `center`), `triangles`, `materials`, `texture`, `bones`, `clips` (or a brief of its own, see [animation](animation.md)). 2D: `frame` [w, h], `scale` (pixels in the art for one pixel of the base screen).
