# Roof piece

The ground of the whole game: 2 m of tiled roof. Ends meet without a visible seam, in any order.

## Look

Large tiles, one in five a little lighter. Lighter edge on top (`stone`), so that the walkable line can be read in the dark. No detail below 0.1 m.

## Prompt

> Modular roof piece in Blender, exactly 2 m wide (X), 1 m high, 2 m deep (Y). The top is flat at Z = 0, the piece hangs below it. Origin at the left end of the top edge. Left and right end have the same outline, vertex for vertex. Tiles overlap by 3 cm. At most 300 triangles, 1 material: tiles #39324A, upper edge #5B5273. A second object Roof-colonly, a plain box of the same outer size.

## Check

```json
{
	"id": "roof", "kind": "prop",
	"file": "res://art/roof.glb",
	"size": [2.0, 1.0, 2.0], "origin": "corner", "collision": true,
	"triangles": 300, "materials": 1,
	"colours": ["ground", "stone"]
}
```
