extends SceneTree
## Walks through any game with a finger and takes full-size pictures on the way. The same script for every game: only steps= changes.
## godot --headless --path GAME --script res://addons/botcrowd/walk.gd -- steps="shot home; tap Play; wait 1; drag 360,900 > 200,500 in 0.4; shot"
##   steps=     one after another, separated by ";":
##                tap Play              a visible button, by its text or node name. Waits up to 10 seconds for it
##                tap 360,900           a place, in the game's own coordinates. 50%,80% works too
##                hold 360,900 for 1.5  a long press
##                drag 360,900 > 200,500 > 300,400 in 0.4      a finger that moves, in seconds
##                key jump for 0.3      an action from the project's input map
##                back                  Android's back button
##                wait 1                seconds in the game
##                shot name             a picture, name.png
##   file=      the steps from a text file instead, one in each line, # for remarks
##   size=402x874   size of the window. Default: the size the project asks for
##   save=keep  go on with the save of the last run (default: a new player)
##   out=       folder for the pictures (default: botcrowd_out/walk in the project)
## Pictures need a window; it opens outside the visible screen. With pictures=no everything is done but no picture is taken.

const Alone := preload("alone.gd")

class Errors extends Logger:
	var seen := {}
	func _log_error(fn: String, file: String, line: int, code: String, why: String, _ed: bool, type: int, _bt: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_WARNING and not Alone.harmless(fn, code):
			seen["%s:%d %s" % [file, line, why if why != "" else code]] = true

var o := {"steps": "", "file": "", "size": "", "save": "new", "pictures": "yes", "out": "res://botcrowd_out/walk"}
var errors := Errors.new()
var shots := 0
var problems := 0

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2 and o.has(kv[0]):
			o[kv[0]] = kv[1]
		else:
			printerr("BOTCROWD unknown option ", arg)
	if not Alone.is_child():
		quit(_start())
		return
	OS.add_logger(errors)
	_run.call_deferred()

func _start() -> int:
	var data := Alone.folder(o.out).path_join("userdata")
	if o.save != "keep" and DirAccess.dir_exists_absolute(data):
		Alone.clear(data)
	var list := data.get_base_dir().path_join("walk.txt")      # what the last walk took. An old picture must not pass for a new one
	if FileAccess.file_exists(list):
		for old in FileAccess.get_file_as_string(list).split("\n", false):
			if old == old.get_file() and FileAccess.file_exists(data.get_base_dir().path_join(old)):
				DirAccess.remove_absolute(data.get_base_dir().path_join(old))
		DirAccess.remove_absolute(list)
	var how: PackedStringArray = ["--fixed-fps", "60", "--audio-driver", "Dummy"]
	how.append_array(Alone.window_args() if o.pictures == "yes" else PackedStringArray(["--headless"]))
	var result := Alone.start("res://addons/botcrowd/walk.gd", data, OS.get_cmdline_user_args(), how)
	Alone.pass_on(result[1])
	if not "BOTCROWD walked" in result[1]:
		printerr("BOTCROWD the game stopped before the end:\n", result[1].right(1500))
		return 1
	return 0 if result[0] == 0 else 1

func _run() -> void:
	await Alone.hide_window(self)
	Alone.stop_drawing()
	var size: PackedStringArray = o.size.split("x")
	if size.size() == 2:
		root.min_size = Vector2i.ZERO
		root.size = Vector2i(int(size[0]), int(size[1]))
	change_scene_to_file(ResourceUID.ensure_path(ProjectSettings.get_setting("application/run/main_scene", "")))
	await _wait(0.5)
	var text: String = FileAccess.get_file_as_string(o.file).replace("\n", ";") if o.file != "" else o.steps
	var done := 0
	for step: String in text.split(";", false):
		step = step.strip_edges()
		if step == "" or step.begins_with("#"):
			continue
		done += 1
		var said: String = await _step(step)
		if said != "":
			problems += 1
			print("BOTCROWD PROBLEM  step %d, \"%s\": %s" % [done, step, said])
	for e: String in errors.seen:
		problems += 1
		print("BOTCROWD ERROR  ", e)
	if done == 0:
		problems += 1
		print("BOTCROWD PROBLEM  no steps. Write steps=\"tap Play; wait 1; shot game\"")
	print("BOTCROWD walked %d steps, %d pictures in %s, %d problems" % [done, shots, ProjectSettings.globalize_path(o.out), problems])
	quit(1 if problems else 0)

## "" or what went wrong
func _step(step: String) -> String:
	var word := step.get_slice(" ", 0)
	var rest := step.trim_prefix(word).strip_edges()
	match word:
		"wait":
			if not rest.is_valid_float():
				return "say how many seconds"
			await _wait(float(rest))
		"shot":
			await _shot(rest if rest != "" else "shot_%d" % (shots + 1))
		"back":
			root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
			await _wait(0.1)
		"key":
			var action := rest.get_slice(" for ", 0).strip_edges()
			if not InputMap.has_action(action):
				return "there is no action called that"
			for down: bool in [true, false]:
				var event := InputEventAction.new()
				event.action = action
				event.pressed = down
				_send(event)
				await _wait(float(rest.get_slice(" for ", 1)) if " for " in rest and down else 0.1)
		"tap", "hold":
			var place := rest.get_slice(" for ", 0) if word == "hold" else rest
			var at: Variant = _place(place)
			if at == null:
				var button := await _button(place)
				if button == null:
					return "no visible button and no place called that"
				if button.disabled:
					return "the button is switched off"
				at = button.get_global_transform_with_canvas() * (button.size / 2.0)
			_finger(at, true)
			await _wait(float(rest.get_slice(" for ", 1)) if word == "hold" and " for " in rest else (1.0 if word == "hold" else 0.06))
			_finger(at, false)
			await _wait(0.1)
		"drag":
			var points := []
			for part in rest.get_slice(" in ", 0).split(">"):
				points.append(_place(part.strip_edges()))
			if points.size() < 2 or null in points:
				return "write it like this: drag 360,900 > 200,500 in 0.4"
			await _drag(points, float(rest.get_slice(" in ", 1)) if " in " in rest else 0.3)
		_:
			return "unknown step. There are: tap, hold, drag, key, back, wait, shot"
	return ""

func _drag(points: Array, seconds: float) -> void:
	_finger(points[0], true)
	await process_frame
	var now: Vector2 = points[0]
	var frames := maxi(1, roundi(seconds * 60.0 / (points.size() - 1)))
	for i in range(1, points.size()):
		for f in frames:
			var next: Vector2 = points[i - 1].lerp(points[i], float(f + 1) / frames)
			var event := InputEventScreenDrag.new()
			event.position = root.get_screen_transform() * next
			event.relative = root.get_screen_transform().basis_xform(next - now)
			event.velocity = event.relative * 60.0
			_send(event)
			now = next
			await process_frame
	_finger(now, false)
	await _wait(0.1)

## "360,900" or "50%,80%" in the game's coordinates, or null
func _place(text: String) -> Variant:
	var parts := text.split(",")
	if parts.size() != 2:
		return null
	var out := Vector2.ZERO
	for i in 2:
		var one := parts[i].strip_edges()
		if not one.trim_suffix("%").is_valid_float():
			return null
		out[i] = float(one.trim_suffix("%")) * (root.get_visible_rect().size[i] / 100.0 if one.ends_with("%") else 1.0)
	return out

func _button(called: String) -> BaseButton:
	for i in 600:
		for b: BaseButton in root.find_children("*", "BaseButton", true, false):
			if b.is_visible_in_tree() and (str(b.name) == called or b is Button and b.tr(b.text).strip_edges().to_lower() == called.to_lower()):
				return b
		await process_frame
	return null

func _wait(seconds: float) -> void:
	for i in maxi(1, roundi(seconds * 60.0)):
		await process_frame

func _shot(name_: String) -> void:
	if o.pictures != "yes":
		return
	(await Alone.drawn_now(self) as Image).save_png(ProjectSettings.globalize_path(o.out).path_join(name_.validate_filename() + ".png"))
	shots += 1
	var list := ProjectSettings.globalize_path(o.out).path_join("walk.txt")
	var f := FileAccess.open(list, FileAccess.READ_WRITE if FileAccess.file_exists(list) else FileAccess.WRITE)
	f.seek_end()
	f.store_line(name_.validate_filename() + ".png")
	f.close()

func _finger(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = root.get_screen_transform() * at
	event.pressed = down
	_send(event)

func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
