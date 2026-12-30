# Lamplighter

A game that does not exist yet, but could be built tomorrow: numbers, 13 briefs, and the first delivery.

- [briefs/](briefs) holds the numbers and briefs: player, enemy, clips, map, props, screens, effects, sounds.
- [make/lamplighter.py](make/lamplighter.py) builds the player and his four clips in Blender. No picture files, no downloads. Claude wrote it side by side with his two briefs, so it shows that the numbers can be met, not that a stranger would build the same figure from the text.
- [art/lamplighter.glb](art) is what came out: 3,808 triangles, 18 bones, 2 materials.

Check it from the botcrowd folder:

```sh
godot --headless --path . --script res://addons/botcrowd/briefs.gd -- briefs=res://showcase/lamplighter/briefs
```

The files in the briefs begin with `res://art/`, so to measure the model too, copy `addons/botcrowd` into this folder's `addons/` and run the command here.

Build him again:

```sh
blender --background --factory-startup --python make/lamplighter.py -- art/lamplighter.glb
```
