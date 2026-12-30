# During play

- **Left thumb:** an invisible zone on the left 40% of the screen, the stick appears where it is touched.
- **Right thumb:** jump, large and lowest. Light, above and to the left of it. 16 px between them.
- **Top:** only small lamps, one for each in the street, filled when lit. No numbers.
- **Loss:** no window. 0.4 s dark, and he stands at the last lit lamp again.
- **Win:** the camera moves back until all lamps are visible, then "Next" fades in after 1.2 s.

## Check

```json
{
	"id": "street", "kind": "screen",
	"touch": [{"name": "jump", "size": [160, 160]}, {"name": "light", "size": [128, 128]}, {"name": "pause", "size": [104, 104]}],
	"text": [{"name": "next", "size": 40}],
	"leads_to": ["settings", "title"],
	"states": ["playing", "fallen", "won", "paused by a call"]
}
```
