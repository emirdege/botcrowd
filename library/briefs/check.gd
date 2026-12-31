extends SceneTree
## Delivers things with known mistakes and looks whether briefs.gd finds each one, and nothing else.
## godot --headless --path . --script res://library/briefs/check.gd

const DIR := "user://briefs_check"
const NUMBERS := {"game": "Check", "view": "side", "dimension": "3d", "screen": [1280, 720], "camera": {"height_shown": 8.0},
	"player": {"height": 1.2, "width": 0.6, "speed": 4.0, "jump_height": 2.0, "jump_apex": 0.4, "fall": 1.6},
	"budget": {"triangles": 10000, "particles": 50}, "palette": {"hero": "#F2B441", "ground": "#39324A"}}
const PUZZLE := {"game": "Puzzle", "view": "board", "dimension": "2d", "screen": [720, 1280], "camera": {"height_shown": 1280}, "palette": {"hero": "#F2B441", "ground": "#39324A"}}
const HERO := "res://showcase/lamplighter/art/lamplighter.glb"

var failed := 0
var done := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	_files()
	var hero := {"id": "hero", "kind": "character", "role": "player", "file": HERO, "height": 1.2, "width": 0.6, "triangles": 5000, "materials": 2, "bones": 20}
	var run := {"name": "run", "seconds": 0.5, "loop": true, "speed": 4.0}
	var light := {"name": "light", "seconds": 0.5, "events": {"contact": 0.17}, "reach": {"bone": "Tip", "distance": 0.75}}

	_try("a good delivery", NUMBERS, [_with(hero, {"clips": [run, light]})], [])
	_try("centimetres", NUMBERS, [_with(hero, {"file": DIR + "/large.glb"})], ["Centimetres instead of metres"])
	_try("lying below the ground", NUMBERS, [_with(hero, {"file": DIR + "/low.glb"})], ["the lowest point is at -0.30"])
	_try("facing backwards", NUMBERS, [_with(hero, {"file": DIR + "/turned.glb", "clips": [run]})], ["faces the wrong way"])
	_try("too heavy", NUMBERS, [_with(hero, {"triangles": 1000, "bones": 10})], ["3808 triangles", "18 bones"])
	_try("sliding feet", _with(NUMBERS, {"player": _with(NUMBERS.player, {"speed": 6.0})}), [_with(hero, {"clips": [_with(run, {"speed": 6.0})]})], ["They would slide"])
	_try("a hit at the wrong time", NUMBERS, [_with(hero, {"clips": [run, _with(light, {"events": {"contact": 0.4}})]})], ["is farthest forward at"])
	_try("a missing clip", NUMBERS, [_with(hero, {"clips": [run, {"name": "die", "seconds": 1.0}]})], ["the clip die is missing"])
	_try("a jump that does not close", NUMBERS, [_with(hero, {"clips": [run, {"name": "jump", "seconds": 0.4, "loop": true}]})], ["jump has to repeat", "jump jumps by"])
	_try("numbers that differ", NUMBERS, [_with(hero, {"height": 1.5, "file": "res://not_there.glb", "clips": [_with(run, {"speed": 5.0})]})], ["height is 1.5 here", "The feet would slide"])

	var post := {"id": "post", "kind": "prop", "file": DIR + "/post.glb", "size": [0.5, 2.0, 0.5], "origin": "bottom", "triangles": 50}
	_try("a good post", NUMBERS, [_with(post, {"collision": true, "parts": []})], [])
	_try("the wrong size", NUMBERS, [_with(post, {"size": [0.5, 3.0, 0.5]})], ["2.00 m high (y), the brief says 3.00"])
	_try("a missing part", NUMBERS, [_with(post, {"parts": ["post", "lid"]})], ["the part lid"])
	_try("no licence", NUMBERS, [_with(post, {"source": "free"})], ["no licence"])

	var map := {"id": "street", "kind": "map", "pieces": {"post": 10}, "gap": 2.0, "step": 1.0, "narrow": 1.0, "length": 40, "seconds": 20, "ahead": 4.0}
	_try("a good map", NUMBERS, [post, map], [])
	_try("a map nobody can finish", NUMBERS, [post, _with(map, {"gap": 3.5, "step": 2.5, "narrow": 0.5, "seconds": 5, "ahead": 1.0, "pieces": {"post": 900, "well": 1}})],
		["the largest gap", "the largest step", "does not fit through", "without a stop", "danger is seen", "\"well\", which has no brief", "triangles together"])
	_try("an enemy without a warning", NUMBERS, [{"id": "bat", "kind": "character", "role": "enemy", "height": 0.5, "clips": [{"name": "bite", "seconds": 0.5, "events": {"contact": 0.2}}]}], ["bite hits after 0.20 s"])
	var slam := {"name": "slam", "seconds": 2.0, "events": {"aim": 0.3, "contact": 0.9}}
	_try("a warning that stands still", NUMBERS, [{"id": "golem", "kind": "character", "role": "enemy", "height": 2.6, "clips": [slam]}], [])
	_try("a warning that follows too long", NUMBERS, [{"id": "golem", "kind": "character", "role": "enemy", "height": 2.6, "clips": [_with(slam, {"events": {"aim": 0.6, "contact": 0.9}})]}], ["stops following the player only 0.30 s"])
	_try("a picture that is not there", _with(NUMBERS, {"language": "tr"}), [_with(hero, {"picture": "res://not_there.png"})], ["the picture res://not_there.png"])
	_try("several briefs in one file", NUMBERS, [{"id": "a", "kind": "sound", "on": "game.a"}, {"id": "b", "kind": "sound", "on": "nobody.b"}], ["b: starts on"], true)
	_try("events that nothing has", NUMBERS, [{"id": "boom", "kind": "effect", "on": "bat.bite.contact", "particles": 90}], ["starts on", "90 particles"])

	var tile := {"id": "cat", "kind": "character", "file": DIR + "/sheet.png", "frame": [64, 64], "height": 40, "clips": [{"name": "purr", "seconds": 0.5, "frames": 4, "loop": true}]}
	_try("a good sheet", PUZZLE, [tile], [])
	_try("a sheet with an empty frame", PUZZLE, [_with(tile, {"clips": [{"name": "purr", "seconds": 0.5, "frames": 5}, {"name": "nap", "seconds": 1.0, "frames": 2}]})], ["frame 5 is empty", "nap needs row 1"])
	_try("a picture without transparency", PUZZLE, [_with(tile, {"file": DIR + "/solid.png"})], ["not transparent"])
	var menu := {"id": "menu", "kind": "screen", "start": true, "touch": [{"name": "play", "size": [200, 100]}], "text": [{"name": "play", "size": 30}], "leads_to": ["board"]}
	var board := {"id": "board", "kind": "screen", "touch": [{"name": "back", "size": [96, 96]}], "leads_to": ["menu"]}
	_try("good screens", PUZZLE, [menu, board], [])
	_try("screens for tiny fingers", PUZZLE, [menu, _with(board, {"touch": [{"name": "back", "size": [60, 60]}], "text": [{"name": "score", "size": 14}], "leads_to": []}), {"id": "shop", "kind": "screen", "leads_to": ["menu"]}],
		["too small for a thumb", "too small to read", "no way out", "no other screen leads here"])
	_try("a late sound", PUZZLE, [{"id": "tap", "kind": "sound", "on": "game.tap", "file": DIR + "/late.wav", "seconds": 0.3, "peak_db": -12.0}], ["ms of silence", "is 0.50 s long", "peaks at"])

	print("BOTCROWD %d of %d as expected" % [done - failed, done])
	quit(1 if failed else 0)

static func _with(base: Dictionary, more: Dictionary) -> Dictionary:
	var both := base.duplicate(true)
	both.merge(more, true)
	return both

func _try(what: String, numbers: Dictionary, specs: Array, expected: Array, together := false) -> void:
	var dir := DIR + "/briefs"
	DirAccess.make_dir_recursive_absolute(dir)
	for old in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(old))
	_write(dir + "/numbers.json", JSON.stringify(numbers))
	var all := ""
	for spec: Dictionary in specs:
		var text := "# x\n\n```json\n%s\n```\n" % JSON.stringify(spec)
		all += text
		if not together:
			_write(dir.path_join(spec.id + ".md"), text)
	if together:
		_write(dir + "/all.md", all)
	var output: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/briefs.gd", "--", "briefs=" + ProjectSettings.globalize_path(dir), "out=" + ProjectSettings.globalize_path(DIR + "/out")], output, true)
	var found: Array = Array(str(output[0]).split("\n")).filter(func(line: String) -> bool: return "PROBLEM" in line)
	var wrong: Array = expected.filter(func(e: String) -> bool: return not found.any(func(line: String) -> bool: return e in line)).map(func(e: String) -> String: return "not found: " + e)
	wrong += found.filter(func(line: String) -> bool: return not expected.any(func(e: String) -> bool: return e in line)).map(func(line: String) -> String: return "not expected: " + line)
	if "SCRIPT ERROR" in str(output[0]) or not "delivered," in str(output[0]):
		wrong.append(str(output[0]).right(1500))
	if code != int(not expected.is_empty()):
		wrong.append("exit code %d" % code)
	done += 1
	failed += int(not wrong.is_empty())
	print("%s %s" % ["ok   " if wrong.is_empty() else "WRONG", what])
	for one: String in wrong:
		print("      ", one)

func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

# ---- the files ----

func _files() -> void:
	_change_hero("large", Transform3D(Basis.from_scale(Vector3.ONE * 100), Vector3.ZERO))
	_change_hero("low", Transform3D(Basis(), Vector3(0, -0.3, 0)))
	_change_hero("turned", Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
	var post := Node3D.new()
	for name_: String in ["post", "post-colonly"]:
		var mesh := MeshInstance3D.new()
		mesh.name = name_
		mesh.mesh = BoxMesh.new()
		mesh.mesh.size = Vector3(0.5, 2, 0.5)
		mesh.mesh.material = StandardMaterial3D.new()
		mesh.position.y = 1
		post.add_child(mesh)
		mesh.owner = post
	_save(post, "post")
	var sheet := Image.create(320, 64, false, Image.FORMAT_RGBA8)
	for i in 4:
		sheet.fill_rect(Rect2i(i * 64 + 12, 20 + i % 2, 40, 40), Color.ORANGE)
	sheet.save_png(DIR + "/sheet.png")
	var solid := Image.create(320, 64, false, Image.FORMAT_RGB8)
	solid.save_png(DIR + "/solid.png")
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(22050)
	for i in range(2205, 11025):
		data.encode_s16(i * 2, int(16000 * sin(i * 0.1)))
	sound.data = data
	sound.save_to_wav(DIR + "/late.wav")

func _change_hero(name_: String, change: Transform3D) -> void:
	var state := GLTFState.new()
	var document := GLTFDocument.new()
	document.append_from_file(ProjectSettings.globalize_path(HERO), state)
	var scene := document.generate_scene(state)
	for child in scene.get_children():
		if child is Node3D:
			child.transform = change * child.transform
	_save(scene, name_)

func _save(scene: Node, name_: String) -> void:
	var state := GLTFState.new()
	var document := GLTFDocument.new()
	document.append_from_scene(scene, state)
	document.write_to_filesystem(state, DIR.path_join(name_ + ".glb"))
	scene.free()
