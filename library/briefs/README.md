# Briefs

A brief says what one thing in the game has to be, so exactly that a person, Blender or an image generator can make it without asking, and so that a script can check what came back.

One folder in the game, `briefs/`, with `numbers.json` and a Markdown file for each large asset. Small ones of one kind share a file, such as all sounds: each has its own title and its own `json` block. [Lamplighter](../../showcase/lamplighter/briefs) is a complete one.

| Kind | Guide | Answers |
|---|---|---|
| `character` | [character.md](character.md) | Who is it, how is it recognised, how is it built |
| `animation` | [animation.md](animation.md) | Which clips, how long, what happens when |
| `prop` | [prop.md](prop.md) | Objects and the pieces that maps are built from |
| `map` | [map.md](map.md) | What the player learns, meets and sees, metre by metre |
| `screen` | [screen.md](screen.md) | What is touched and read, and where it leads |
| `effect`, `sound` | [effect_sound.md](effect_sound.md) | What is seen and heard, on which moment of which clip |

## numbers.json

Everything that several briefs share stands here and nowhere else. 3D uses metres. 2D uses pixels of the base screen.

```json
{
	"game": "Lamplighter",
	"view": "side",
	"dimension": "3d",
	"screen": [1280, 720],
	"camera": {"height_shown": 8.0},
	"player": {"height": 1.2, "width": 0.6, "speed": 4.0, "jump_height": 2.0, "jump_apex": 0.4, "fall": 1.6},
	"reaction": 0.3,
	"budget": {"triangles": 100000, "draw_calls": 150, "particles": 200},
	"palette": {"hero": "#F2B441", "ground": "#39324A", "danger": "#D8503F"}
}
```

- `view`: `side`, `top`, `third`, `first` or `board` (cards, tiles, menus).
- `height_shown`: how much of the world fits between the upper and lower edge, at the distance of the player.
- `jump_apex`: seconds from the ground to the highest point. `fall`: how many times stronger gravity is on the way down.
- `player` is left out in a game without a moving figure.
- `language`: the language of the page, `en` or `tr`. For another one add `"words": {"Characters": "Personajes"}`; `addons/botcrowd/words/tr.json` shows all of them, and a file like it for your language works too.
- `palette`: names are jobs, not colours. `hero` and `ground` are compared in brightness.

These few numbers decide many others: gravity, the widest gap, the highest step, how large the player is on a phone, how much detail can be seen there, how early an enemy has to warn. `briefs.gd` prints them, so nobody has to guess or calculate them.

## A brief

A title, one or two sentences on what this thing is for, then what its guide asks for, then:

- **Prompt:** the same facts as one text to paste, for Blender through MCP, an image generator or a person. It stands alone: whoever reads it has not seen the other files.
- **Check:** one block that starts with three backticks and `json`. This is all that the script reads.

Fields for every kind: `id`, `kind`, `file` (where the delivery goes), `source` (`make`, `code`, `free`, `bought`), `licence` (needed for `free` and `bought`), `colours` (names from the palette), `picture` (how it is meant to look, `res://` or a path; it stands on the page before anything is delivered). `triangles`, `materials`, `texture`, `bones` and `particles` are upper limits. Sizes are exact within 5%.

## Checking

```sh
godot --headless --path GAME --script res://addons/botcrowd/briefs.gd
```

It also runs from outside the game, with the full path of `briefs.gd` after `--script`; then nothing has to be copied. Without any delivery it compares the briefs with each other: a gap wider than the jump, a sound on a clip that does not exist, a screen with no way out, a button too small for a thumb. For every file that has arrived it opens the file and measures: size, origin, triangles, clips, whether a loop closes, whether the feet slide at the speed of the game, when a hit is farthest forward, empty frames in a sprite sheet, silence at the start of a sound. `pictures=yes` without `--headless` adds pictures of models and poses. Everything goes into one page, `botcrowd_out/briefs.html`.

It cannot judge beauty. Every brief therefore also says what to look at by eye.

`library/briefs/check.gd` delivers 28 things, most with mistakes on purpose, and looks whether each one is found.
