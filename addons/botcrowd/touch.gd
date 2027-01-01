extends SceneTree
## Touches everything that a game draws itself with a real finger, on every size of phone, and looks at what the game made of it:
## a touch that is swallowed, one that counts although it should not, one that goes to the neighbour, one that counts twice.
## The game's own areas come from a small file, see touch_areas.gd.
## godot --headless --path GAME --script res://addons/botcrowd/touch.gd -- areas=res://touch_areas.gd
##   shapes=      small,tall,notch,fold,tablet   (default: all)
##   times=20     how often each area is touched in each way. Where the game is random, more finds more
##   pictures=yes a picture for each problem, with a ring where the finger was. Opens a window outside the visible screen
##   seed=1       out=  folder for the results (default: botcrowd_out in the project)
## Everything else on the command line goes to the areas file, which can read it too.
## Kinds of touch: a tap in the middle, taps near the four corners, a tap with a finger that slips a little, and one that the phone
## takes away again (a gesture, a call). The last one must never change anything.

const Alone := preload("alone.gd")
const SHAPES := {"small": Vector2i(360, 640), "tall": Vector2i(412, 915), "notch": Vector2i(402, 874), "fold": Vector2i(673, 841), "tablet": Vector2i(768, 1024)}
const SLIP := 6.0        # points. Android and iOS call up to about 8 to 10 still a tap
const CORNER := 0.1      # so far inside the edge, as a share of the size
var o := {"areas": "res://touch_areas.gd", "shapes": ",".join(SHAPES.keys()), "times": "20", "pictures": "no", "seed": "1", "out": "res://botcrowd_out"}
var game: BotcrowdTouchAreas
var found := {}          # "area|kind": {"times", "of", "at", "shape", "said"}
var tried := {}          # area: {kind of touch: how many}
var pictures := {}
var broken := ""

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2 and o.has(kv[0]):
			o[kv[0]] = kv[1]
	if not Alone.is_child():
		quit(_start())
		return
	_run.call_deferred()

func _start() -> int:
	if not FileAccess.file_exists(o.areas):
		printerr("BOTCROWD no %s. Write it first, see addons/botcrowd/touch_areas.gd" % o.areas)
		return 1
	var data := Alone.folder(o.out).path_join("userdata/touch")
	if DirAccess.dir_exists_absolute(data):
		Alone.clear(data)
	var how: PackedStringArray = ["--fixed-fps", "60", "--audio-driver", "Dummy"]
	how.append_array(Alone.window_args() if o.pictures == "yes" else PackedStringArray(["--headless"]))
	var result := Alone.start("res://addons/botcrowd/touch.gd", data, OS.get_cmdline_user_args(), how)
	Alone.pass_on(result[1])
	if not " touches, " in result[1]:
		printerr("BOTCROWD the game stopped before the end:\n", result[1].right(1500))
		return 2
	return 0 if result[0] == 0 and not "SCRIPT ERROR" in result[1] else 1

func _run() -> void:
	await Alone.hide_window(self)
	Alone.stop_drawing()
	var script: GDScript = load(o.areas)
	var made: Variant = script.new() if script and script.can_instantiate() else null
	if not made is BotcrowdTouchAreas:
		printerr("BOTCROWD %s has a script error or does not extend BotcrowdTouchAreas" % o.areas)
		quit(1)
		return
	game = made
	game.tree = self
	seed(int(o.seed))
	var w: int = ProjectSettings.get_setting("display/window/size/viewport_width")
	var wide: bool = w > int(ProjectSettings.get_setting("display/window/size/viewport_height"))
	for shape: String in o.shapes.split(",", false):
		if not SHAPES.has(shape):
			printerr("BOTCROWD unknown shape %s. There are: %s" % [shape, ", ".join(SHAPES.keys())])
			quit(1)
			return
		var size: Vector2i = SHAPES[shape]
		root.min_size = Vector2i.ZERO
		root.size = Vector2i(size.y, size.x) if wide else size
		await _again()
		var names := game.areas().map(func(a: Dictionary) -> String: return a.name)
		if names.is_empty():
			broken = "areas() is empty on %s" % shape
		for name_: String in names:
			for i in int(o.times):
				for kind: String in ["tap", "corner", "slip", "taken away"]:
					await _touch(name_, kind, i, shape)
	_report()

## A fresh start. Whatever start() returns is added to the tree once.
func _again() -> void:
	var node := game.start()
	if node and not node.is_inside_tree():
		root.add_child(node)
	elif node == null and current_scene == null:
		change_scene_to_file(ResourceUID.ensure_path(ProjectSettings.get_setting("application/run/main_scene", "")))
	for i in 3:
		await process_frame

func _touch(name_: String, kind: String, turn: int, shape: String) -> void:
	await _again()
	var all := game.areas()
	var mine := all.filter(func(a: Dictionary) -> bool: return a.name == name_)
	if mine.is_empty():      # random games do not offer everything every time
		return
	var area: Dictionary = mine[0]
	var rect: Rect2 = area.rect
	var at := rect.get_center()
	if kind == "corner":
		at = rect.position + rect.size * Vector2(CORNER if turn % 2 == 0 else 1.0 - CORNER, CORNER if turn % 4 < 2 else 1.0 - CORNER)
	var to := at
	if kind == "slip":
		to += Vector2.from_angle(TAU * turn / 8.0) * SLIP / root.get_screen_transform().get_scale().x
	var before := game.state().duplicate(true)
	_finger(at, true)
	await _frames(3)
	if to != at:
		_slide(at, to)
		await _frames(2)
	_finger(to, false, kind == "taken away")
	await _frames(6)
	var after := game.state()
	tried.get_or_add(name_, {})[kind] = tried[name_].get(kind, 0) + 1
	var said := judge(before, after, {} if kind == "taken away" else area.get("changes", {}), all, name_)
	for one: Array in said:
		var what: String = one[0]
		if kind == "taken away":
			what = "counts although the phone took the finger away"
		var f: Dictionary = found.get_or_add("%s|%s" % [name_, what], {"area": name_, "what": what, "times": 0, "at": at, "shape": shape, "changed": one[1], "ways": {}, "shapes": {}})
		f.times += 1
		f.ways[kind] = true
		f.shapes[shape] = true
		if o.pictures == "yes" and not pictures.has("%s|%s" % [name_, what]) and pictures.size() < 12:
			var picture: Image = await Alone.drawn_now(self)
			picture.convert(Image.FORMAT_RGB8)
			_ring(picture, root.get_screen_transform() * at)
			pictures["%s|%s" % [name_, what]] = picture

## What went wrong: [[what, which names in state()]]. wanted: see touch_areas.gd
static func judge(before: Dictionary, after: Dictionary, wanted: Dictionary, all: Array, name_: String) -> Array:
	var changed := after.merged(before).keys().filter(func(k: Variant) -> bool: return not before.has(k) or not after.has(k) or before[k] != after[k])
	var out := []
	var others := changed.filter(func(k: Variant) -> bool: return not wanted.has(k))
	var missing := wanted.keys().filter(func(k: Variant) -> bool: return not k in changed)
	if others:
		# Does what changed belong to another area?
		var owner := all.filter(func(a: Dictionary) -> bool: return a.name != name_ and others.any(func(k: Variant) -> bool: return a.get("changes", {}).has(k)))
		if owner:
			out.append(["goes to %s" % owner[0].name, others])
		else:
			out.append(["counts although a tap should change nothing" if wanted.is_empty() else "changes more than it should", others])
	elif missing:
		out.append(["is swallowed", missing])
	for k: Variant in wanted:
		if k in changed and wanted[k] != null and before.get(k) != null and after.get(k) != null:
			var by: float = float(after[k]) - float(before[k])
			if not is_equal_approx(by, float(wanted[k])):
				out.append(["counts twice" if is_equal_approx(by, 2.0 * float(wanted[k])) else "changes %s by %s instead of %s" % [k, by, wanted[k]], [k]])
	return out

func _frames(n: int) -> void:
	for i in n:
		await physics_frame
	await process_frame

func _finger(at: Vector2, down: bool, taken := false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = root.get_screen_transform() * at
	event.pressed = down
	event.canceled = taken
	_send(event)

func _slide(from: Vector2, to: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = root.get_screen_transform() * to
	event.relative = root.get_screen_transform().basis_xform(to - from)
	_send(event)

func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()

static func _ring(picture: Image, at: Vector2) -> void:
	for i in 720:
		for r: float in [15.0, 16.0, 17.0, 18.0, 19.0]:
			var p := Vector2i(at + Vector2.from_angle(TAU * i / 720.0) * r)
			if Rect2i(Vector2i.ZERO, picture.get_size()).has_point(p):
				picture.set_pixelv(p, Color("ff2d55") if r < 18.0 else Color.WHITE)

func _report() -> void:
	var out := Alone.folder(o.out)
	var list := []
	var touches := 0
	for area: String in tried:
		for kind: String in tried[area]:
			touches += tried[area][kind]
	for key: String in found:
		var f: Dictionary = found[key]
		var file := ""
		var of := 0
		for kind: String in f.ways:
			of += tried[f.area][kind]
		if pictures.has(key):
			file = out.path_join(("touch_%s_%s.png" % [f.area, f.what]).validate_filename().replace(" ", "_"))
			pictures[key].save_png(file)
		print("BOTCROWD PROBLEM  a touch on \"%s\" %s: %d of %d touches (%s; %s), first at %d, %d on %s. Changed or missing: %s%s" % [f.area, f.what, f.times, of, ", ".join(f.ways.keys()), ", ".join(f.shapes.keys()), f.at.x, f.at.y, f.shape, ", ".join(f.changed.map(func(k: Variant) -> String: return str(k))), ". Picture: " + file if file else ""])
		list.append({"area": f.area, "what": f.what, "times": f.times, "of": of, "ways": f.ways.keys(), "shapes": f.shapes.keys(), "x": f.at.x, "y": f.at.y, "picture": file})
	if broken or touches == 0:
		print("BOTCROWD PROBLEM  nothing was tested: ", broken if broken else "no area was there when it was to be touched")
	var file := FileAccess.open(out.path_join("touch.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(list, "\t"))
	file.close()
	var problems := found.size() + int(broken != "" or touches == 0)
	Alone.played("touch.gd", "%d areas, %d touches" % [tried.size(), touches])
	print("BOTCROWD %d areas, %d touches, %d problems" % [tried.size(), touches, problems])
	quit(1 if problems else 0)
