extends SceneTree
## Does the game survive real use? Random players, 20 new starts, a phone call in the middle, a second launch, a broken save.
## godot --headless --path GAME --script res://addons/botcrowd/survive.gd
##   seconds=120  how long the random player plays (in game time, it runs faster than that)
##   scene=       the scene to start with (default: the main scene)
##   seed=1       another random player
##   links=ok     go on although the game opens web pages. A random player can really open them
##   patience=60 seconds without a single frame before the game counts as frozen
##   save=FILE    a save with real progress, for a game in which a random player gets nowhere. It is copied, never changed
##   window=yes   use a window outside the visible screen. A few games crash only without one
##   out=         folder for the results (default: botcrowd_out in the project)
## By default it opens no window. It uses a save of its own, and finds crashes, errors and leaks. It cannot see or hear anything.

class Errors extends Logger:
	var seen := {}
	var lock := Mutex.new()
	func _log_error(fn: String, file: String, line: int, code: String, why: String, _ed: bool, type: int, _bt: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_WARNING and not Alone.harmless(fn, code):
			lock.lock()
			var what := "%s:%d %s" % [file, line, why if why != "" else code]
			seen[what] = seen.get(what, 0) + 1
			lock.unlock()

const Alone := preload("alone.gd")
var o := {"seconds": "120", "scene": "", "seed": "1", "links": "", "out": "res://botcrowd_out", "part": "", "restarts": "20", "window": "no", "patience": "60", "broken": "", "save": ""}
var errors := Errors.new()
var crashed := false
var player: RefCounted
var times: Array[float] = []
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
	OS.add_logger(errors)
	player = preload("random_player.gd").new(root, int(o.seed))
	seed(int(o.seed))
	auto_accept_quit = false
	quit_on_go_back = false
	_begin.call_deferred()

func _begin() -> void:
	await Alone.hide_window(self)
	call("_state_" if o.part == "state" else "_" + o.part)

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
	if o.save != "":
		var same := saves.filter(func(file: String) -> bool: return file.get_file() == o.save.get_file())
		if same.is_empty() or not FileAccess.file_exists(o.save):
			print("BOTCROWD stopped: save=%s has to be a file with the name of a save of this game: %s" % [o.save, ", ".join(saves.map(func(file: String) -> String: return file.get_file()))])
			return 1
		_put({same[0]: FileAccess.get_file_as_bytes(o.save)})
	var whole := {}
	for file: String in saves:
		whole[file] = FileAccess.get_file_as_bytes(file)
	var progress := {} if saves.is_empty() else _progress(data, whole)
	var lost := 0
	if progress.is_empty() and not saves.is_empty():
		print("BOTCROWD note     the random player made no progress that a new start shows, so nobody knows whether a broken save costs it. Play a little yourself and pass that save with save=")
	for file: String in saves:
		for way: String in ["empty", "cut in half"]:
			_put(whole)
			_put({file: whole[file].slice(0, 0 if way == "empty" else whole[file].size() / 2)})
			bad += _part("second", "start with %s %s" % [file.get_file(), way], data, way)
			var gone := progress.keys().filter(func(k: String) -> bool: return _state.get(k) == progress[k])
			if not progress.is_empty() and gone.size() * 2 >= progress.size():
				lost += 1
				print("BOTCROWD   WARNING the progress is gone: with this file broken the game starts like the first time. Keep a second copy of the save and read it when the first is broken")
	_put(whole)
	Alone.played("survive.gd", "a random player, starts, interruptions and broken saves, %s" % ("%d parts with a problem" % bad if bad else "all parts passed"))
	if bad == 0 and lost:
		print("BOTCROWD nothing crashed, but a broken save costs all progress, see WARNING above")
		return 0
	print("BOTCROWD %d of the parts above have a problem" % bad if bad else "BOTCROWD all parts passed")
	return 1 if bad else 0

## What is different in the game with this save and without one: {variable: its value in a new game}. Two starts each, so that
## what is different at every start, like a random number or the time, does not count.
func _progress(data: String, whole: Dictionary) -> Dictionary:
	var seen := []
	for fresh: bool in [true, true, false, false]:
		var folder := data + "_new" if fresh else data
		if fresh and DirAccess.dir_exists_absolute(folder):
			Alone.clear(folder)
		if not fresh:
			_put(whole)
		_state = {}
		_run("state", folder, "")
		seen.append(_state)
	if DirAccess.dir_exists_absolute(data + "_new"):
		Alone.clear(data + "_new")
	var out := {}
	for k: String in seen[0]:
		if seen[1].get(k) == seen[0][k] and seen[2].has(k) and seen[2][k] == seen[3].get(k) and seen[2][k] != seen[0][k]:
			out[k] = seen[0][k]
	return out

func _put(files: Dictionary) -> void:
	for file: String in files:
		var f := FileAccess.open(file, FileAccess.WRITE)
		f.store_buffer(files[file])
		f.close()

var _state := {}      # what the last started game had in its variables

func _run(part: String, data: String, broken: String) -> Array:
	var result := Alone.start("res://addons/botcrowd/survive.gd", data, PackedStringArray(["part=" + part, "broken=" + broken, "seconds=" + o.seconds, "seed=" + o.seed, "scene=" + o.scene, "restarts=" + o.restarts]), ["--fixed-fps", "60", "--audio-driver", "Dummy"] + Array(Alone.window_args()) if o.window == "yes" else ["--headless", "--fixed-fps", "60"], float(o.patience))
	for line: String in result[1].split("\n"):
		if line.begins_with("state {"):
			_state = JSON.parse_string(line.trim_prefix("state "))
	return result

func _part(part: String, title: String, data: String, broken := "") -> int:
	_state = {}
	var result := _run(part, data, broken)
	var text: String = result[1]
	var bad := "BOTCROWD   PROBLEM" in text
	if result[0] == Alone.HANG:
		print("BOTCROWD PROBLEM  ", title, "\nBOTCROWD   PROBLEM the game froze: not one frame in %s seconds. Look for a loop that never ends. What it said last:\n" % o.patience, text.replace("alive\n", "").strip_edges().right(400))
		crashed = part == "play"
		return 1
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

func _process(_delta: float) -> bool:
	if Alone.is_child() and Time.get_ticks_msec() - told > 2000:
		told = Time.get_ticks_msec()
		print("alive")   # or the parent takes the game for frozen
	return false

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
			player.act()
		var t := Time.get_ticks_usec()
		await process_frame
		times.append((Time.get_ticks_usec() - t) / 1000.0)
		most = maxi(most, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
		if current_scene == null and i % 60 == 0:
			await _open()
	player.release()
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
			player.act()
			await _wait(0.1)
		player.release()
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
			player.act()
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
	player.release()
	var text := "\n".join(Alone.code().values())
	if ProjectSettings.get_setting("application/config/quit_on_go_back", true) and not "WM_GO_BACK_REQUEST" in text:
		print("BOTCROWD   note: Android's back button closes this game at once, from anywhere")
	if not "APPLICATION_PAUSED" in text and not "APPLICATION_FOCUS_OUT" in text:
		print("BOTCROWD   note: the game does nothing when a call comes in. On a phone the system stops it, but check that progress is saved and that a fight does not go on at once")
	_end()

func _second() -> void:
	await _open()
	_tell()
	for j in 50:
		player.act()
		await _wait(0.1)
	player.release()
	_end()

func _state_() -> void:
	await _open()
	_tell()
	print("BOTCROWD   end")
	quit()

## Every variable of the game's own scripts, as a short number.
func _tell() -> void:
	var out := {}
	for child in root.get_children():
		_values(child, str(child.name), 0, out)
	print("state ", JSON.stringify(out))

func _values(x: Object, path: String, deep: int, out: Dictionary) -> void:
	if x.get_script() != null and not str(x.get_script().resource_path).begins_with("res://addons/"):
		for p: Dictionary in x.get_property_list():
			if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and out.size() < 5000:
				var value: Variant = x.get(p.name)
				if value is Object:
					if is_instance_valid(value) and not value is Node and not value is Resource and deep < 3:
						_values(value, path + "." + p.name, deep + 1, out)
				elif not value is Callable and not value is Signal and not value is RID:
					out[path + "." + p.name] = "%x" % hash(var_to_str(value) if value is Array or value is Dictionary else str(value))
	if x is Label or x is Button or x is RichTextLabel:
		out[path + ":text"] = "%x" % hash(x.text)
	if x is Node:
		for child in x.get_children():
			_values(child, path + "/" + str(child.name), 0, out)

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

static func _middle(list: Array) -> int:
	var sorted := list.duplicate()
	sorted.sort()
	return sorted[sorted.size() / 2]
