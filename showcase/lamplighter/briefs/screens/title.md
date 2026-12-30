# Title

The game itself, standing still: a dark roof, the lamplighter idle, one lamp. Touching anywhere near the lamp lights it, and the game begins. No separate menu picture.

- **Order for the eye:** lamp, name of the game, gear.
- **Layout, base 1280 x 720:** name in the upper left third, 88 px. "Play" under the lamp, lower right, where the thumb is. Gear upper right, inside the safe area.
- **Moves:** "Play" breathes, 3% in 2 s. On touch it shrinks to 94% in 0.06 s, then the lamp lights and the camera starts to follow. No loading screen between them.

## Check

```json
{
	"id": "title", "kind": "screen", "start": true,
	"touch": [{"name": "play", "size": [280, 112]}, {"name": "settings", "size": [104, 104]}],
	"text": [{"name": "game", "size": 88}, {"name": "play", "size": 40}],
	"leads_to": ["street", "settings"],
	"states": ["first visit", "returning"]
}
```
