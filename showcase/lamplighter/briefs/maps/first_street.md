# First street

**Teaches:** a lamp can be lit, and light keeps moths away. **Feeling:** alone, then a little less with every lamp.

## Route

90 m from left to right, about 40 s without mistakes.

| Metres | What | Why |
|---|---|---|
| 0-12 | Flat, one lamp at 8 m, no danger | The light button is learned where nothing can go wrong |
| 12-30 | Three gaps: 1.2, 1.6, 2.0 m | Jumping, each a little wider. A fall costs 3 s |
| 30-36 | Rest. Second lamp, the view opens to the harbour | The picture people will show |
| 36-58 | First moth, circling over a lit lamp | Seen 6 m ahead, 1.5 s before it matters |
| 58-78 | Moth and gaps of 2.0 m together | Both lessons at once |
| 78-90 | Steps up to the last lamp, 1.2 m each | Ends on the highest point, all lit lamps in view |

## Build

Grid of 2 m, `GridMap` for the roofs. Three layers behind, moved with `Parallax2D`-like factors 0.1, 0.3 and 0.6 of the camera. Fog between them in `night`. Never put `hero` gold into the background: it always means a lamp.

## Check

```json
{
	"id": "first_street", "kind": "map",
	"grid": 2.0, "length": 90, "seconds": 40,
	"gap": 2.0, "step": 1.2, "narrow": 1.5, "ahead": 6.0,
	"pieces": {"roof": 40, "lamp_post": 6},
	"characters": {"lamplighter": 1, "moth": 3}
}
```

By eye: can a stranger say after 10 s what the goal is?
