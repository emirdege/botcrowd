# Parts: what Godot has, and what is worth adding

Look here before you write a large system or suggest an addon. Checked on 30 December 2026, at the projects' own pages. Read a project's page again before you use it: versions change fast.

## Rules

1. **Godot first.** If a node in the first table does it, use it. Many lists on the internet recommend addons for things that Godot has had for years.
2. **A little code of our own** for small things: hit stop, coyote time, a floating joystick, one conversation with two lines.
3. **An addon** when the need is large and lasting, such as hundreds of lines of dialogue. Most requests need none. Suggest at most one at a time, by what the player will see, and say what it costs.
4. **Try it in a copy.** Only after a yes. Take the project's own release, not a fork and not the newest state of the branch. Addons run code inside the editor, and some hold ready-made programs that nobody can read, so say so. Copy only the `addons/<name>/` folder.
5. **Show the difference** as before and after: the same moment, the time per frame, the size of the build. Run `survive.gd` on both. Then the person keeps it or not.
6. If they keep it, write name, version, page and licence into `ADDONS.md`, and the licence into the game's credits. Note what changed in `project.godot`, so that it can be taken out again.
7. **Look for the opposite too.** An addon in the project for something that Godot has now can often go.

## Godot has it

| What people ask for | In Godot | Since |
|---|---|---|
| "3D things should fall and stack well" | Jolt physics: `physics/3d/physics_engine`. Do not switch a finished game without testing, it moves differently | 4.4, the default for new projects since 4.6 |
| "Enemies should find their way, and not walk into each other" | `NavigationAgent2D`, `NavigationAgent3D` with `avoidance_enabled`. 3D uses the Recast library inside | 4.0 |
| "Find the way on a grid" | `AStarGrid2D` | 4.0 |
| "Explosions, magic, sparks" | `GPUParticles2D/3D`. `CPUParticles2D` for small bursts and old phones | 4.0 |
| "A trail behind the sword or the car" | `Trail3D`. Before that, a `Line2D` or a mesh made in code | 4.8 |
| "A joystick for the thumb" | `VirtualJoystick`. Before that, a small scene of our own with `InputEventScreenTouch` | 4.7 |
| "Movement that is not stiff" | `Tween`, `AnimationTree` | 4.0 |
| "Feet on the stairs, hands on the wall" | `TwoBoneIK3D` and the other IK nodes | 4.6 |
| "The camera should follow softly" | `Camera2D` with smoothing, drag margins and limits | 4.0 |
| "Sounds get boring" | `AudioStreamRandomizer` | 4.0 |
| "Draw levels with tiles that connect" | `TileMapLayer` with terrains | 4.3 |
| "The background should have depth" | `Parallax2D` | 4.3 |
| "Save progress" | `ConfigFile` or JSON in `user://`. Write to a second file, then rename | 4.0 |

## Worth adding

All are open source under the MIT licence. "Phones" is what the project itself says.

| What people ask for | Addon | Good to know |
|---|---|---|
| "Conversations with choices" | [Dialogue Manager](https://github.com/nathanhoad/godot_dialogue_manager) | Version 4 needs Godot 4.6, use 3.x before that. Script only |
| "A visual novel with portraits" | [Dialogic](https://github.com/dialogic-godot/dialogic) | Larger, with its own editor |
| "The camera should move between people and rooms" | [Phantom Camera](https://github.com/ramokz/phantom-camera) | For one smooth camera Godot is enough |
| "Enemies with many behaviours" | [LimboAI](https://github.com/limbonaut/limboai) | 1.9 needs Godot 4.8, 1.8 is for 4.6 and 4.7. Native. Three states need only a `match` |
| "Mountains, a large outdoor world" | [Terrain3D](https://github.com/TokisanGames/Terrain3D) | Native. Android "a bit experimental", iOS needs signing, web "very experimental" |
| "A world of blocks that can be dug" | [Voxel Tools](https://github.com/Zylann/godot_voxel) | Native and large. Only if digging is the game |
| "Big anime-like effects" | [Effekseer](https://github.com/effekseer/EffekseerForGodot4) | Native, with its own editor. 1.80 needs Godot 4.6. Many effects are possible without it |
| "Play online together" | [netfox](https://github.com/foxssake/netfox) | Makes delay bearable. Playing online stays the hardest part of any small game |
| "Sell something on Android" | [Google Play Billing](https://github.com/godot-sdk-integrations/godot-google-play-billing) | Needs the Gradle build |
| "Show ads" | [AdMob plugin](https://github.com/poingstudios/godot-admob-plugin) | Godot 4.5 or newer. Has stand-in ads for the editor |

Tools that make files for the game, so nothing of theirs ends up in it: [Material Maker](https://github.com/RodZill4/material-maker) for textures, [Blockbench](https://github.com/JannisX11/blockbench) for simple 3D models (its GPL licence is about the program, not your models), [Pixelorama](https://github.com/Orama-Interactive/Pixelorama) for pixel art.

## Adding a row

A row needs a real request in plain words, a look at the project's own page, and a sentence on when it is not worth it. Say what you tried and with which Godot version.
