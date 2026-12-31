extends SceneTree
## touch.gd finds a touch that is swallowed, goes to the neighbour, counts twice or counts although it should not, and says nothing about
## healthy games. walk.gd plays two different games with nothing but other steps.
## godot --headless --path . --script res://example/touch/check.gd     pictures=yes  also with pictures (opens windows out of sight)

const Alone := preload("res://addons/botcrowd/alone.gd")
const WORK := "res://botcrowd_out/touch_check"
var tried := 0
var bad := 0
var pictures := "yes" if "pictures=yes" in OS.get_cmdline_user_args() else "no"

func _initialize() -> void:
	const Touch := preload("res://addons/botcrowd/touch.gd")
	var two := [{"name": "a", "changes": {"x": 1}}, {"name": "b", "changes": {"y": 1}}]
	for test: Array in [[{"x": 1, "y": 0}, []], [{"x": 0, "y": 0}, ["is swallowed"]], [{"x": 0, "y": 1}, ["goes to b"]], [{"x": 2, "y": 0}, ["counts twice"]], [{"x": 1, "y": 1}, ["goes to b"]]]:
		var said := Touch.judge({"x": 0, "y": 0}, test[0], {"x": 1}, two, "a").map(func(x: Array) -> String: return x[0])
		_is("%s means %s, not %s" % [test[0], test[1], said], said == test[1])
	_is("something that is gone has changed", Touch.judge({"piece": 1}, {}, {}, [], "a").size() == 1)

	var tiles := ["--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/touch.gd", "--", "areas=res://example/touch/touch_areas.gd", "times=4", "pictures=" + pictures]
	for test: Array in [["", ""], ["swallowed", "\"tile 1\" is swallowed"], ["neighbour", "\"tile 1\" goes to tile 2"], ["twice", "\"tile 5\" counts twice"]]:
		var said := _godot(tiles + ["mistake=" + test[0], "out=%s/tiles_%s" % [WORK, test[0]]])
		_is("tiles, mistake \"%s\": %s" % [test[0], said[1].right(600)], (said[0] == 0 and " 0 problems" in said[1]) if test[0] == "" else (said[0] == 1 and test[1] in said[1]))
		if test[0] == "twice":
			_is("only the tile with the mistake is named", " 1 problems" in said[1])

	var quilt := _copy_game("scrap-quilt")
	for repaired: String in ["no", "yes"]:
		var said := _godot(["--path", quilt, "--script", "res://addons/botcrowd/touch.gd", "--", "repaired=" + repaired, "times=8", "pictures=" + pictures])
		_is("scrap-quilt, repaired=%s: %s" % [repaired, said[1].right(600)], _ways(quilt, "counts although a tap should change nothing", "tap") and said[0] == 1 if repaired == "no" else said[0] == 0 and " 0 problems" in said[1])

	var garden := _copy_game("coin-garden")
	for test: Array in [[quilt, "shot start; tap Repaired; wait 0.5; drag 110,746 > 270,500 in 0.4; wait 0.3; shot moved; tap New quilt; tap Really?; shot asked", 3],
			[garden, "shot start; tap Play; wait 0.5; tap II; shot after", 2]]:
		var said := _godot(["--path", test[0], "--script", "res://addons/botcrowd/walk.gd", "--", "steps=" + test[1], "pictures=" + pictures])
		_is("walk through %s: %s" % [test[0].get_file(), said[1].right(600)], said[0] == 0 and "%d pictures" % (test[2] if pictures == "yes" else 0) in said[1])
	var wrong := _godot(["--path", quilt, "--script", "res://addons/botcrowd/walk.gd", "--", "steps=fly 1,2; drag 3; wait x", "pictures=no", "out=res://botcrowd_out/wrong"])
	_is("steps that make no sense are named: %s" % wrong[1].right(400), wrong[0] == 1 and " 3 problems" in wrong[1])
	wrong = _godot(["--path", quilt, "--script", "res://addons/botcrowd/walk.gd", "--", "steps=fly 0 problems", "pictures=no", "out=res://botcrowd_out/wrong"])
	_is("a step cannot talk its way out", wrong[0] == 1)
	print("BOTCROWD %d checks, %d wrong" % [tried, bad])
	quit(1 if bad or tried < 12 else 0)

## Was this found with an ordinary tap, not only with a finger that slips?
func _ways(project: String, what: String, way: String) -> bool:
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string(project.path_join("botcrowd_out/touch.json")))
	return list.any(func(f: Dictionary) -> bool: return f.what == what and way in f.ways)

func _copy_game(name_: String) -> String:
	var to := ProjectSettings.globalize_path(WORK.path_join(name_))
	_copy("res://showcase/" + name_, to)
	_copy("res://addons/botcrowd", to.path_join("addons/botcrowd"))
	_is("%s can be imported" % name_, Alone.import(to) == "")
	return to

func _godot(args: Array) -> Array:
	var said := []
	var code := OS.execute(OS.get_executable_path(), ["--headless"] + args, said, true)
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
