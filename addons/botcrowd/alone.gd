extends RefCounted
## Starts one of these scripts again as a process of its own: with BOTCROWD=1, so that a game can switch off
## analytics and ads, and with a folder of its own for saves, so that the player's real save is never touched.

const MARK := "BOTCROWD_ALONE"
const HANG := -99

## Engine arguments for a window that nobody sees. Windows puts a window with a far position back on the
## screen at first, so there it starts as a small one in a corner.
static func window_args() -> PackedStringArray:
	return ["--resolution", "64x64", "--position", "99999,99999"] if OS.get_name() == "Windows" else ["--position", "-8000,0"]

## Moves the window out of sight and gives the keyboard back to whoever had it.
static func hide_window(tree: SceneTree) -> void:
	var root := tree.root
	if DisplayServer.get_name() == "headless":
		full_size(root)
		return
	root.unfocusable = true
	if OS.get_name() == "Windows":
		root.mode = Window.MODE_MINIMIZED   # only this gives the focus back
		await tree.process_frame
		root.mode = Window.MODE_WINDOWED
		await tree.process_frame
		full_size(root)
	root.position = Vector2i(-8000, 0)

## Waits until a frame is drawn. macOS draws nothing for a window that nobody can see, so there it has to be asked for.
static func drawn() -> void:
	if OS.get_name() == "macOS":
		RenderingServer.force_draw(false)
	else:
		await RenderingServer.frame_post_draw

## Plays on without drawing, as fast as the computer can. drawn_now() takes a picture in between.
static func stop_drawing() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		RenderingServer.render_loop_enabled = false

static func drawn_now(tree: SceneTree) -> Image:
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await tree.process_frame
	await drawn()
	var picture := tree.root.get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	return picture

## The size the project asks for. Without a screen Godot would run the game in a square of 100 x 100.
static func full_size(root: Window) -> void:
	var size := Vector2i(_window("window_width_override"), _window("window_height_override"))
	root.size = size if size.x > 0 and size.y > 0 else Vector2i(_window("viewport_width"), _window("viewport_height"))

static func _window(what: String) -> int:
	return ProjectSettings.get_setting_with_override("display/window/size/" + what)

## Godot 4.5 complains about itself when a touched button changes the scene. The game did nothing wrong.
static func harmless(function: String, code: String) -> bool:
	return function == "can_process" and "is_inside_tree" in code

static func is_child() -> bool:
	return OS.has_environment(MARK)

## Returns [exit code, output]. If nothing is printed for `silent` seconds, the game hangs and is stopped: then the code is HANG.
static func start(script: String, data: String, args: PackedStringArray, engine_args: PackedStringArray = ["--headless"], silent := 300.0) -> Array:
	DirAccess.make_dir_recursive_absolute(data)
	OS.set_environment("BOTCROWD", "1")
	OS.set_environment(MARK, "1")
	for key: String in ["XDG_DATA_HOME", "APPDATA"] + (["HOME"] if OS.get_name() == "macOS" else []):
		OS.set_environment(key, data)
	var result := run(script, data.path_join("child.log"), args, engine_args, silent)
	OS.unset_environment(MARK)
	return result

## The same without a save folder of its own, for scripts that make one themselves.
static func run(script: String, log_: String, args: PackedStringArray, engine_args: PackedStringArray, silent: float) -> Array:
	if FileAccess.file_exists(log_):
		DirAccess.remove_absolute(log_)
	var all: PackedStringArray = engine_args + PackedStringArray(["--log-file", log_, "--path", ProjectSettings.globalize_path("res://"), "--script", script, "--"]) + args
	var child := OS.execute_with_pipe(OS.get_executable_path(), all, false)
	if child.is_empty():
		return [ERR_CANT_FORK, "Godot could not be started a second time"]
	var pid: int = child.pid
	var length := 0
	var last := Time.get_ticks_msec()
	while OS.is_process_running(pid):
		OS.delay_msec(20)
		# The log file has all of it. The pipes only have to be emptied, or a full one would stop the child.
		for pipe: FileAccess in [child.stdio, child.stderr]:
			while not pipe.get_buffer(65536).is_empty():
				pass
		var file := FileAccess.open(log_, FileAccess.READ)
		if file != null and file.get_length() != length:
			length = file.get_length()
			last = Time.get_ticks_msec()
		if Time.get_ticks_msec() - last > silent * 1000.0:
			OS.kill(pid)
			return [HANG, FileAccess.get_file_as_string(log_)]
	return [OS.get_process_exit_code(pid), FileAccess.get_file_as_string(log_)]

## Does this adapter steer all the time, or plan and commit? Also when it extends another adapter.
static func realtime(adapter: String) -> bool:
	for i in 10:
		var text := FileAccess.get_file_as_string(adapter)
		if "extends BotcrowdRealtimeAdapter" in text:
			return true
		var parent := RegEx.create_from_string("(?m)^extends \"([^\"]+)\"").search(text)
		if parent == null:
			return false
		adapter = parent.get_string(1) if parent.get_string(1).is_absolute_path() else adapter.get_base_dir().path_join(parent.get_string(1))
	return false

## Lets Godot import a project. It returns "" or what went wrong. Godot itself crashes now and then
## while it imports several files at once, so it gets three tries.
static func import(project: String) -> String:
	var said := []
	for i in 3:
		said.clear()
		if OS.execute(OS.get_executable_path(), ["--headless", "--path", project, "--import"], said, true) == 0:
			return ""
	return "Godot could not import the project\n" + "".join(said).right(2000)

## Prints the lines meant for people and returns the errors of the engine that the child could not catch itself.
static func pass_on(output: String) -> void:
	for line in output.split("\n"):
		if line.begins_with("BOTCROWD") or line.begins_with("SCRIPT ERROR") or "Parse Error" in line:
			print(line.strip_edges())

## A folder for results that Godot and the export leave alone.
static func folder(path: String) -> String:
	var out := ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(out)
	FileAccess.open(out.path_join(".gdignore"), FileAccess.WRITE).close()
	return out

static func clear(folder_: String) -> void:   # only ever called with a folder made here
	if not DirAccess.dir_exists_absolute(folder_):      # Windows cannot open very long paths, such as those of a shader cache
		return
	for sub in DirAccess.get_directories_at(folder_):
		clear(folder_.path_join(sub))
	for file in DirAccess.get_files_at(folder_):
		DirAccess.remove_absolute(folder_.path_join(file))
	DirAccess.remove_absolute(folder_)

## Writes down that bots really played, in botcrowd_out/played.txt. A report says what played by this file, not from memory.
static func played(tool: String, what: String) -> void:
	var path := folder("res://botcrowd_out").path_join("played.txt")
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f == null:
		return
	f.seek_end()
	f.store_line("%s  %s: %s" % [Time.get_datetime_string_from_system(false, true), tool, what])
	f.close()

## All text files of the game that hold code, without addons and hidden folders.
static func code(path := "res://") -> Dictionary:
	var all := {}
	for file in DirAccess.get_files_at(path):
		if file.get_extension() in ["gd", "cs"]:
			all[path.path_join(file)] = FileAccess.get_file_as_string(path.path_join(file))
	for sub in DirAccess.get_directories_at(path):
		var there := path.path_join(sub)
		if not sub.begins_with(".") and there != "res://addons" and not FileAccess.file_exists(there.path_join(".gdignore")):
			all.merge(code(there))
	return all

## How many players of a worker are through, for the panel in the editor. Beside the worker's results, and gone after the run.
static func progress(results: String, done: int, all: int) -> void:
	var f := FileAccess.open(results.get_basename() + ".count", FileAccess.WRITE)
	if f:
		f.store_string("%d %d" % [done, all])
		f.close()
