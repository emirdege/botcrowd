# Settings

A sheet over the darkened street. Sound, music, vibration, less movement, language. Every row is 104 px high and can be touched over its whole width. Changes work at once, there is no "save".

## Check

```json
{
	"id": "settings", "kind": "screen",
	"touch": [{"name": "row", "size": [640, 104]}, {"name": "close", "size": [104, 104]}],
	"text": [{"name": "row", "size": 32}],
	"leads_to": ["title", "street"],
	"states": ["from the title", "during play"]
}
```
