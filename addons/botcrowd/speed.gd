extends SceneTree
## What makes the game slow? A random player plays, then each script is switched off for a moment to see what it costs.
## godot --headless --path GAME --script res://addons/botcrowd/speed.gd
##   seconds=60   how long the random player plays, in game time
##   scene=       the scene to start with (default: the main scene)
##   seed=1       another random player
##   window=no    do not look at drawing. Otherwise a window opens outside the visible screen
##   links=ok     go on although the game opens web pages
##   out=         folder for the results (default: botcrowd_out in the project)
## The times are from this computer. A phone needs several times as long, and how many times depends on the phone.
## Use them to compare: one script with another, and the game before and after a change.

const Alone := preload("alone.gd")
const HITCH := 12.0        # ms. Less than one frame here, but visible on a phone
const LOW := {"draw calls": 300, "texture memory in MB": 256}   # our own limits for a closer look, not rules
var o := {"seconds": "60", "scene": "", "seed": "1", "window": "yes", "links": "", "out": "res://botcrowd_out", "part": "", "at": "0"}
var player: RefCounted
var told := 0

func _initialize() -> void:
	root.unfocusable = true
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2 and o.has(kv[0]):
			o[kv[0]] = kv[1]
		else:
			printerr("BOTCROWD unknown option ", arg)
	if o.scene == "":
		o.scene = ResourceUID.ensure_path(ProjectSettings.get_setting("application/run/main_scene", ""))
	if not Alone.is_child():
		quit(_parent())
		return
	seed(int(o.seed))
	player = preload("random_player.gd").new(root, int(o.seed))
	auto_accept_quit = false
	quit_on_go_back = false
	call_deferred("_" + o.part)

func _parent() -> int:
	if o.links != "ok" and Alone.code().values().any(func(text: String) -> bool: return "shell_open" in text):
		print("BOTCROWD stopped before the start: the game can open web pages. Skip that when OS.has_environment(\"BOTCROWD\"), or pass links=ok")
		return 1
	var text := _part("play", ["--headless"])
	var at := RegEx.create_from_string("BUSIEST (\\d+)").search(text)
	if at == null:
		print("BOTCROWD the game stopped before the end:\n", text.right(800))
		return 1
	o.at = at.get_string(1)
	_part("blame", ["--headless"])
	if o.window == "no" or OS.get_name() == "Linux" and OS.get_environment("DISPLAY") + OS.get_environment("WAYLAND_DISPLAY") == "":
		print("BOTCROWD drawing was not looked at", "" if o.window == "no" else ": there is no screen here. Put xvfb-run -a in front")
	else:
		_part("draw", ["--audio-driver", "Dummy"] + Array(Alone.window_args()))
	return 0

func _part(part: String, how: Array) -> String:
	var data := Alone.folder(o.out).path_join("userdata/speed")
	if DirAccess.dir_exists_absolute(data):
		Alone.clear(data)
	var args := PackedStringArray()
	o.part = part
	for key: String in o:
		args.append("%s=%s" % [key, o[key]])
	var result := Alone.start("res://addons/botcrowd/speed.gd", data, args, PackedStringArray(how + ["--fixed-fps", "60"]), 90.0)
	Alone.pass_on(result[1])
	if result[0] == Alone.HANG:
		print("BOTCROWD PROBLEM the game froze")
	return result[1]

# ---- in the process of the game ----

func _process(_delta: float) -> bool:
	if Alone.is_child() and Time.get_ticks_msec() - told > 2000:
		told = Time.get_ticks_msec()
		print("alive")
	return false

func _start() -> void:
	if DisplayServer.get_name() == "headless":
		Alone.full_size(root)
	change_scene_to_file(o.scene)
	for i in 60:
		await process_frame

## Plays up to a frame. The same seed and the same frames give nearly the same game each time.
func _play_frame(i: int) -> void:
	if i % 6 == 0:
		player.act()

func _play() -> void:
	await _start()
	var times := PackedFloat32Array()
	var hitches: Array = []
	var nodes := 0
	var scene := current_scene
	for i in int(float(o.seconds) * 60):
		_play_frame(i)
		var t := Time.get_ticks_usec()
		await process_frame
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		times.append(ms)
		var now := get_node_count()
		if ms > HITCH:
			var why := "a scene was opened" if current_scene != scene else ("%d new nodes" % (now - nodes) if now - nodes > 5 else "no new nodes: look for load(), files or a long loop")
			hitches.append([ms, i / 60.0, why])
		nodes = now
		scene = current_scene
	player.release()
	var best := 0
	var most := 0.0
	for i in range(0, times.size() - 30, 10):   # the half second with the most work
		var here := _middle(times.slice(i, i + 30))
		if here > most:
			most = here
			best = i + 15
	print("BUSIEST ", best)
	Alone.played("speed.gd", "a random player, time per frame")
	print("BOTCROWD the game's own work for one frame, without drawing: usually %.2f ms, in the busiest half second %.2f ms (after %.0f s)" % [_middle(times), most, best / 60.0])
	hitches.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	# Frames that are slow all the time are not hitches. The scripts below explain those.
	hitches = hitches.filter(func(h: Array) -> bool: return h[0] > most * 3.0)
	if hitches.is_empty():
		print("BOTCROWD no single frame stood out")
	for h: Array in hitches.slice(0, 5):
		print("BOTCROWD look  one frame took %.0f ms after %.1f s, %s" % h)
	quit()

## Goes to the busiest moment and switches the scripts off one after another.
func _blame() -> void:
	await _start()
	for i in int(o.at):
		_play_frame(i)
		await process_frame
	player.release()
	var groups := {}
	for node: Node in root.find_children("*", "", true, false):
		if node.get_script() != null and node.can_process() and (node.is_processing() or node.is_physics_processing()):
			groups.get_or_add(node.get_script(), []).append(node)
	var whole := await _measure()
	var found: Array = []
	for script: Script in groups:
		var before := await _measure()
		var on := []
		for node: Variant in groups[script]:
			if is_instance_valid(node):
				on.append([node, node.is_processing(), node.is_physics_processing()])
				node.set_process(false)
				node.set_physics_process(false)
		var off := await _measure()
		for was: Array in on:
			if is_instance_valid(was[0]):
				was[0].set_process(was[1])
				was[0].set_physics_process(was[2])
		var after := await _measure()
		found.append([minf(before, after) - off, script.resource_path if script.resource_path != "" else "a built-in script", on.size()])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("BOTCROWD at that moment, %.2f ms for a frame, %d nodes, %d scripts at work:" % [whole, get_node_count(), groups.size()])
	var rest := whole
	var shown := 0
	for f: Array in found:
		if f[0] > maxf(0.03, whole * 0.05) and shown < 6:
			shown += 1
			rest -= f[0]
			print("BOTCROWD   %5.2f ms  %s, %d in the scene" % f)
	print("BOTCROWD   %5.2f ms  everything else: %s" % [maxf(rest, 0.0), "small scripts, physics, animation, particles and the engine" if shown else "no script stands out. Physics, animation, particles, small scripts and the engine"])
	quit()

func _measure() -> float:
	var times := PackedFloat32Array()
	for i in 24:
		var t := Time.get_ticks_usec()
		await process_frame
		if i >= 4:
			times.append((Time.get_ticks_usec() - t) / 1000.0)
	return _middle(times)

func _draw() -> void:
	await Alone.hide_window(self)
	await _start()
	var most := {"draw calls": 0, "texture memory in MB": 0}
	var began := Time.get_ticks_msec()
	for i in mini(int(float(o.seconds) * 60), 1800):
		if Time.get_ticks_msec() - began > 60000:   # a weak graphics card
			break
		_play_frame(i)
		await process_frame
		if OS.get_name() == "macOS":
			RenderingServer.force_draw(false)   # it draws nothing for a window that nobody can see
		most["draw calls"] = maxi(most["draw calls"], int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		most["texture memory in MB"] = maxi(most["texture memory in MB"], int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0))
	player.release()
	for what: String in most:
		print("BOTCROWD %s  at most %d %s" % ["look" if most[what] > LOW[what] else "    ", most[what], what])
	var pictures := _loaded_pictures("res://")
	pictures.sort_custom(func(a: Texture2D, b: Texture2D) -> bool: return a.get_width() * a.get_height() > b.get_width() * b.get_height())
	for t: Texture2D in pictures.slice(0, 3):
		print("BOTCROWD %s  %s is %d x %d" % ["look" if maxi(t.get_width(), t.get_height()) > 2048 else "    ", t.resource_path, t.get_width(), t.get_height()])
	quit()

## The pictures of the game that are in memory now.
func _loaded_pictures(path: String) -> Array[Texture2D]:
	var all: Array[Texture2D] = []
	for file in DirAccess.get_files_at(path):
		var there := path.path_join(file)
		if file.get_extension().to_lower() in ["png", "jpg", "jpeg", "webp", "svg"] and ResourceLoader.has_cached(there) and ResourceLoader.load(there) is Texture2D:
			all.append(ResourceLoader.load(there))
	for sub in DirAccess.get_directories_at(path):
		if not sub.begins_with("."):
			all.append_array(_loaded_pictures(path.path_join(sub)))
	return all

static func _middle(list: PackedFloat32Array) -> float:
	var sorted := list.duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2] if not sorted.is_empty() else 0.0
