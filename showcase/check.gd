extends SceneTree
## Sends the test and ui tools through both versions of Coin Garden: the mistakes made on purpose must be found,
## and nothing may be found in the repaired one.
## godot --headless --path . --script res://showcase/check.gd

const Alone := preload("res://addons/botcrowd/alone.gd")
const WORK := "res://botcrowd_out/showcase"
var bad := 0
var tried := 0

func _initialize() -> void:
	var before := _tool("coin-garden", "survive.gd", 1)
	for mistake: String in ["the first save was written only when the game was closed", "nodes taken out of the tree but never freed", "PROBLEM  start with garden.json empty", "PROBLEM  start with garden.json cut in half", "res://save.gd:8"]:
		_is("found in coin-garden: " + mistake, mistake in before)
	_is("coin-garden-repaired survives everything", "BOTCROWD all parts passed" in _tool("coin-garden-repaired", "survive.gd", 0))
	_is("nothing wrong on the screens of coin-garden-repaired", "BOTCROWD 0 problems" in _tool("coin-garden-repaired", "screens.gd", 0))
	print("BOTCROWD %d checks, %d wrong" % [tried, bad])
	quit(1 if bad else 0)

## Runs one tool in a copy of the game, as if the addon had been installed there.
func _tool(game: String, tool_: String, expected: int) -> String:
	var start := Time.get_ticks_msec()
	var copy := WORK.path_join(game)
	_copy("res://showcase/" + game, copy)
	_copy("res://addons/botcrowd", copy.path_join("addons/botcrowd"))
	var wrong := Alone.import(ProjectSettings.globalize_path(copy))
	_is("%s can be imported" % game, wrong == "")
	if wrong != "":
		print(wrong)
	var result := _godot(copy, ["--script", "res://addons/botcrowd/" + tool_])
	print("== %s in %s, %d s" % [tool_, game, (Time.get_ticks_msec() - start) / 1000])
	_is("%s in %s ends with %d" % [tool_, game, expected], result[0] == expected)
	if result[0] != expected:
		print(result[1].right(4000))
	return result[1]

func _godot(project: String, args: Array) -> Array:
	var said := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path(project)] + args, said, true)
	return [code, "".join(said)]

func _copy(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for file in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(file), to.path_join(file))
	for folder in DirAccess.get_directories_at(from):
		_copy(from.path_join(folder), to.path_join(folder))

func _is(what: String, ok: bool) -> void:
	tried += 1
	if not ok:
		bad += 1
		print("BOTCROWD PROBLEM not true: ", what)
