extends RefCounted
## Starts one of these scripts again as a process of its own: with BOTCROWD=1, so that a game can switch off
## analytics and ads, and with a folder of its own for saves, so that the player's real save is never touched.

const MARK := "BOTCROWD_ALONE"

static func is_child() -> bool:
	return OS.has_environment(MARK)

## Returns [exit code, output].
static func start(script: String, data: String, args: PackedStringArray, engine_args: PackedStringArray = ["--headless"]) -> Array:
	DirAccess.make_dir_recursive_absolute(data)
	OS.set_environment("BOTCROWD", "1")
	OS.set_environment(MARK, "1")
	for key: String in ["XDG_DATA_HOME", "APPDATA"] + (["HOME"] if OS.get_name() == "macOS" else []):
		OS.set_environment(key, data)
	var output := []
	var all: PackedStringArray = engine_args + PackedStringArray(["--path", ProjectSettings.globalize_path("res://"), "--script", script, "--"]) + args
	var code := OS.execute(OS.get_executable_path(), all, output, true)
	OS.unset_environment(MARK)
	return [code, "".join(output)]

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
	for sub in DirAccess.get_directories_at(folder_):
		clear(folder_.path_join(sub))
	for file in DirAccess.get_files_at(folder_):
		DirAccess.remove_absolute(folder_.path_join(file))
	DirAccess.remove_absolute(folder_)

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
