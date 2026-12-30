extends SceneTree
## Does the game survive real use? Random players, 20 new starts, a phone call in the middle, a second launch, a broken save.
## godot --headless --path GAME --script res://addons/botcrowd/survive.gd
##   seconds=120  how long the random player plays (in game time, it runs faster than that)
##   scene=       the scene to start with (default: the main scene)
##   seed=1       another random player
##   links=ok     go on although the game opens web pages. A random player can really open them
##   window=yes   use a window outside the visible screen. A few games crash only without one
##   out=         folder for the results (default: botcrowd_out in the project)
## By default it opens no window. It uses a save of its own, and finds crashes, errors and leaks. It cannot see or hear anything.

class Errors extends Logger:
	var seen := {}
	var lock := Mutex.new()
	func _log_error(_fn: String, file: String, line: int, code: String, why: String, _ed: bool, type: int, _bt: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_WARNING:
			lock.lock()
			var what := "%s:%d %s" % [file, line, why if why != "" else code]
			seen[what] = seen.get(what, 0) + 1
			lock.unlock()

const Alone := preload("alone.gd")
var o := {"seconds": "120", "scene": "", "seed": "1", "links": "", "out": "res://botcrowd_out", "part": "", "restarts": "20", "window": "no", "broken": ""}
var errors := Errors.new()
var crashed := false
var rng := RandomNumberGenerator.new()
var times: Array[float] = []
var held: Dictionary = {}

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
	OS.add_logger(errors)
	rng.seed = int(o.seed)
	seed(int(o.seed))
	auto_accept_quit = false
	quit_on_go_back = false
	call_deferred("_" + o.part)

func _parent() -> int:
	var links: Array = []
	var code := Alone.code()
	for file: String in code:
		if "shell_open" in code[file]:
			links.append(file)
	if not links.is_empty() and o.links != "ok":
		print("BOTCROWD stopped before the start: ", ", ".join(links), " can open web pages or the store, and a random player may press that button.")
		print("BOTCROWD Skip it when OS.has_environment(\"BOTCROWD\"), or pass links=ok")
		return 1
	var data := Alone.folder(o.out).path_join("userdata/survive")
	if DirAccess.dir_exists_absolute(data):
		Alone.clear(data)
	var bad := 0
	bad += _part("play", "%s seconds of random play" % o.seconds, data)
	if crashed:   # the other parts would only say the same
		return 1
	bad += _part("restarts", "%s new starts" % o.restarts, data)
	bad += _part("interrupt", "phone call, screen off, back button", data)
	bad += _part("second", "second launch with the save of the first", data)
	var saves := _files(data)
	if saves.is_empty():
		print("BOTCROWD note     the game wrote no save, so broken saves were not tried")
	for file: String in saves:
		var whole := FileAccess.get_file_as_bytes(file)
		for way: String in ["empty", "cut in half"]:
			var f := FileAccess.open(file, FileAccess.WRITE)
			f.store_buffer(whole.slice(0, 0 if way == "empty" else whole.size() / 2))
			f.close()
			bad += _part("second", "start with %s %s" % [file.get_file(), way], data, way)
		var f := FileAccess.open(file, FileAccess.WRITE)
		f.store_buffer(whole)
		f.close()
	print("BOTCROWD %d of the parts above have a problem" % bad if bad else "BOTCROWD all parts passed")
	return 1 if bad else 0

func _part(part: String, title: String, data: String, broken := "") -> int:
	var result := Alone.start("res://addons/botcrowd/survive.gd", data, PackedStringArray(["part=" + part, "broken=" + broken, "seconds=" + o.seconds, "seed=" + o.seed, "scene=" + o.scene, "restarts=" + o.restarts]), ["--fixed-fps", "60", "--audio-driver", "Dummy", "--position", "-8000,0"] if o.window == "yes" else ["--headless", "--fixed-fps", "60"])
	var text: String = result[1]
	var bad := "BOTCROWD   PROBLEM" in text
	if not "BOTCROWD   end" in text:
		print("BOTCROWD CRASH    ", title, ": the game ended by itself. The first lines:\n", text.strip_edges().left(600))
		crashed = true
		if o.window != "yes":
			print("BOTCROWD Try window=yes too. If it runs then, only a missing screen was the reason, not the game")
		return 1
	print("BOTCROWD %s  %s" % ["PROBLEM" if bad else "passed ", title])
	for line in text.split("\n"):
		if line.begins_with("BOTCROWD   ") and not line.begins_with("BOTCROWD   end"):
			print(line.strip_edges())
	return 1 if bad else 0

## Files of a sensible size in the game's user:// folder. Shader caches and logs are not saves.
func _files(folder: String) -> Array[String]:
	var list: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		var path := folder.path_join(file)
		if not file.get_extension() in ["log", "cache", "bin"] and FileAccess.get_file_as_bytes(path).size() in range(1, 2000000):
			list.append(path)
	for sub in DirAccess.get_directories_at(folder):
		if not sub in ["logs", "shader_cache", "vulkan"]:
			list.append_array(_files(folder.path_join(sub)))
	return list.slice(0, 6)

# ---- in the process of the game ----

func _open() -> void:
	if change_scene_to_file(o.scene) != OK:
		print("BOTCROWD   PROBLEM cannot open ", o.scene)
	await _wait(1.0)

func _wait(seconds: float) -> void:
	while seconds > 0.0:
		await process_frame
		seconds -= 1.0 / 60.0

func _play() -> void:
	await _open()
	var frames := int(float(o.seconds) * 60)
	var most := 0
	for i in frames:
		if i % 6 == 0:
			_random_input()
		var t := Time.get_ticks_usec()
		await process_frame
		times.append((Time.get_ticks_usec() - t) / 1000.0)
		most = maxi(most, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
		if current_scene == null and i % 60 == 0:
			await _open()
	_release()
	times.sort()
	print("BOTCROWD   the game's own work: usually %.1f ms, slowest 1%% %.1f ms for each frame on this computer, without drawing. A 60 fps frame has 16.7 ms, and phones are slower" % [times[times.size() / 2], times[int(times.size() * 0.99)]])
	print("BOTCROWD   at most %d nodes" % most)
	_end()

func _restarts() -> void:
	var counts: Array[int] = []
	var orphans: Array[int] = []
	for i in int(o.restarts):
		await _open()
		for j in 20:
			_random_input()
			await _wait(0.1)
		_release()
		unload_current_scene()   # what is still there now was never freed, or is kept on purpose
		await _wait(0.5)
		counts.append(int(Performance.get_monitor(Performance.OBJECT_COUNT)))
		orphans.append(int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)))
	# The first starts fill caches. After that the numbers must stay level.
	var half := counts.size() / 2
	var grown: float = (_middle(counts.slice(-3)) - _middle(counts.slice(half - 1, half + 2))) / float(counts.size() - half)
	var rising := 0
	for i in range(half, counts.size()):
		rising += 1 if counts[i] > counts[i - 1] else 0
	var text := "\n".join(Alone.code().values())
	if not "change_scene" in text and not "reload_current_scene" in text:
		print("BOTCROWD   note: the game never changes or reloads its scene, so this part matters only if you add that")
	if grown > 3.0 and rising >= (counts.size() - half) * 0.7:
		print("BOTCROWD   PROBLEM about %d objects more after every new start (%d, then %d). Something is never freed" % [roundi(grown), counts[half], counts[-1]])
	if orphans[-1] > orphans[half] + 2:
		print("BOTCROWD   PROBLEM nodes taken out of the tree but never freed: %d, then %d" % [orphans[half], orphans[-1]])
	_end()

func _interrupt() -> void:
	await _open()
	for i in 4:
		for j in 30:
			_random_input()
			await _wait(0.1)
		# The way Android and iOS send them through the scene tree. Fingers are still on the glass.
		for what: int in [Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_APPLICATION_PAUSED]:
			notification(what)
		await _wait(0.2)
		for what: int in [Node.NOTIFICATION_APPLICATION_RESUMED, Node.NOTIFICATION_APPLICATION_FOCUS_IN]:
			notification(what)
		await _wait(0.5)
	notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _wait(0.5)
	notification(Node.NOTIFICATION_OS_MEMORY_WARNING)
	await _wait(0.5)
	_release()
	var text := "\n".join(Alone.code().values())
	if ProjectSettings.get_setting("application/config/quit_on_go_back", true) and not "WM_GO_BACK_REQUEST" in text:
		print("BOTCROWD   note: Android's back button closes this game at once, from anywhere")
	if not "APPLICATION_PAUSED" in text and not "APPLICATION_FOCUS_OUT" in text:
		print("BOTCROWD   note: the game does nothing when a call comes in. On a phone the system stops it, but check that progress is saved and that a fight does not go on at once")
	_end()

func _second() -> void:
	await _open()
	for j in 50:
		_random_input()
		await _wait(0.1)
	_release()
	_end()

func _end() -> void:
	# Closed the way a computer does it. Phones often stop a game without this message, so a save must not wait for it.
	if o.part == "play":
		root.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		var before := _files(OS.get_user_data_dir())
		root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
		if before.is_empty() and not _files(OS.get_user_data_dir()).is_empty():
			print("BOTCROWD   PROBLEM the first save was written only when the game was closed. A phone can stop a game without telling it, and then everything is lost")
	var shown := 0
	for what: String in errors.seen:
		if o.broken != "" and ("Parse JSON failed" in what or "parse error" in what.to_lower()):
			continue   # the engine always says this about a broken file. What counts is what the game does next
		shown += 1
		if shown <= 6:
			print("BOTCROWD   PROBLEM %s%s" % [what, "  (%d times)" % errors.seen[what] if errors.seen[what] > 1 else ""])
	if shown > 6:
		print("BOTCROWD   and %d more errors" % (shown - 6))
	print("BOTCROWD   end")
	quit()

## Half of the touches go to a visible button, the others anywhere. Keys come from the game's own actions.
func _random_input() -> void:
	var size := root.get_visible_rect().size
	var roll := rng.randf()
	if roll < 0.6:
		var at := Vector2(rng.randf() * size.x, rng.randf() * size.y)
		if roll < 0.3:
			var buttons: Array = root.find_children("*", "BaseButton", true, false).filter(func(b: BaseButton) -> bool: return b.is_visible_in_tree() and not b.disabled)
			if not buttons.is_empty():
				var b: BaseButton = buttons[rng.randi() % buttons.size()]
				at = b.get_global_transform_with_canvas() * (b.size / 2)
		var to := at + Vector2(rng.randfn(), rng.randfn()) * size.x * 0.2 if roll > 0.45 else at
		_touch(at, true)
		if to != at:
			var move := InputEventMouseMotion.new()
			move.position = to
			move.global_position = to
			move.relative = to - at
			move.button_mask = MOUSE_BUTTON_MASK_LEFT
			root.push_input(move, true)
		_touch(to, false)
	else:
		var actions: Array = InputMap.get_actions().filter(func(a: StringName) -> bool: return not a.begins_with("ui_") or a in [&"ui_accept", &"ui_left", &"ui_right", &"ui_up", &"ui_down"])
		var action: StringName = actions[rng.randi() % actions.size()]
		var down: bool = not held.has(action)
		if down:
			held[action] = true
		else:
			held.erase(action)
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)

func _release() -> void:
	for action: StringName in held:
		Input.action_release(action)
	held.clear()

func _touch(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.global_position = at
	event.pressed = down
	root.push_input(event, true)

static func _middle(list: Array) -> int:
	var sorted := list.duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2]
