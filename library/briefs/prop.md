# Prop and map piece brief

## Say this

1. **What the player does with it:** walks on it, breaks it, reads it, only sees it. Things that can be used share one mark (a colour, a shape, a light) that nothing else has.
2. **Size next to the player.** "2.4 m, twice the player" is clearer than either half alone.
3. **States:** whole and broken, dark and lit, empty and full. One mesh with another material is cheaper than two meshes.
4. **For pieces:** the grid, which ends meet, and that they meet in any order.
5. **How often it is seen.** A thing that stands there a hundred times gets few triangles, one material shared with its neighbours, and no feature that makes the repeat visible.

## Start with

- Grid of 1 or 2 m in 3D, a tile of 1/8 to 1/12 of the shorter screen side in 2D. All pieces are whole, half or quarter steps of it.
- A first set of pieces: straight, end, corner, step, gap filler, and one landmark. Build a test map from grey boxes of these sizes first.
- Doors 1.3 times the player's height, passages 1.5 times the width.
- Triangles by size on the screen: a third of the player for a thing as tall as the player, far less for what lies around.

## Mistakes that come back

- **Gaps between pieces.** The meeting ends need the same outline, vertex for vertex, and the origin sits on the grid (`"origin": "corner"`).
- **Collision made from the picture.** Add a simple second mesh whose name ends in `-colonly` (or `-convcolonly` for things that move). Godot turns it into a shape and hides it ([docs](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/node_type_customization.html)).
- **Every prop with materials of its own.** Share one palette or one trim texture across the whole set.
- **A search in a free library was forgotten.** Barrels, rocks and trees exist in good quality under CC0. Write `source` and `licence`.

## Fields

`size` [x, y, z] in Godot's directions, so y is up (2D: [w, h]), `origin` (`bottom`, `center`, `corner`), `triangles`, `materials`, `texture`, `collision`: true, `parts` [names] when several pieces come in one file. Then only the names and limits are checked, not the size.
