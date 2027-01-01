extends SceneTree
## Does again.gd see what a change broke, and does it keep quiet when nothing broke?
## godot --headless --path . --script res://example/again/check.gd        jobs=3   at once
## It copies the small harbour game and the flying game into a project of its own, plays the good state once, and then tries each change in a copy.

const Alone := preload("res://addons/botcrowd/alone.gd")
const HARBOUR := "example/goals/harbour.gd"
const GAME := "example/game.gd"
const TESTS := "goals.gd adapter=res://example/goals/adapter.gd n=4; run.gd adapter=res://example/botcrowd_adapter.gd n=6 losses=4 climb=no shaky=no workers=2; res://own_test.gd"
## name: [file, old, new, how it ends, what it has to say, or what it must not say]
const CHANGES := {
	"nothing": ["", "", "", 0, "nothing got worse"],
	"tidier": [HARBOUR, "func fish_worth() -> float:", "func worth() -> float:\n\treturn fish_worth()\n\nfunc fish_worth() -> float:", 0, "nothing got worse"],
	"dearer": [HARBOUR, "\"compass_help\": 0.09", "\"compass_help\": 0.1", 0, "nothing got worse"],
	"loop": [HARBOUR, "\"fish_back\": 0.6", "\"fish_back\": 1.3", 1, "WORSE    goals.gd: money comes from nothing: buy:fish + sell:fish"],
	"twice": [HARBOUR, "fault = fault_\n", "fault = \"again\"\n", 1, "WORSE    goals.gd: a reward can be had again: gift"],
	"door": [HARBOUR, "r.randf_range(90.0, 130.0)", "r.randf_range(90.0, 130.0) * 60.0", 1, "WORSE    goals.gd: money is short"],
	"wall": [GAME, "[1100, 330, 160]", "[960, 330, 60]", 1, "WORSE    run.gd: Level 4"],
	"own": ["own_test.gd", "quit(0)", "quit(3)", 1, "WORSE    res://own_test.gd ended with 3"],
	"typo": [HARBOUR, "func fish_worth() -> float:", "func fish_worth( -> float:", 2, "NOT PLAYED  goals.gd"],
}
var place := ""

func _initialize() -> void:
	var jobs := 3
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("jobs="):
			jobs = int(arg.get_slice("=", 1))
	place = Alone.folder("res://botcrowd_out/again_check")
	var base := place.path_join("base")
	Alone.clear(base)
	for folder: String in ["addons/botcrowd", "example/goals"]:
		_copy(ProjectSettings.globalize_path("res://" + folder), base.path_join(folder))
	for file: String in ["project.godot", "example/game.gd", "example/game.tscn", "example/flight.gd", "example/botcrowd_adapter.gd"]:
		DirAccess.copy_absolute(ProjectSettings.globalize_path("res://" + file), base.path_join(file))
	_write(base.path_join("own_test.gd"), "extends SceneTree\nfunc _initialize() -> void:\n\tquit(0)\n")
	var wrong := 0
	var first := _again(base, ["tests=" + TESTS])
	if first[0] != 0:
		print("WRONG  the good state was not kept\n", first[1])
		quit(1)
		return
	var names := CHANGES.keys()
	for i in range(0, names.size(), jobs):
		var threads := {}
		for what: String in names.slice(i, i + jobs):
			threads[what] = Thread.new()
			threads[what].start(_change.bind(what))
		for what: String in threads:
			var r: Array = threads[what].wait_to_finish()
			var right: bool = r[0] == CHANGES[what][3] and CHANGES[what][4] in r[1]
			wrong += int(not right)
			print("%s %s: ended with %d" % ["ok    " if right else "WRONG ", what, r[0]])
			if not right:
				print(r[1].right(2500))
	# What was accepted is the good state from then on.
	var loop := place.path_join("loop")
	var accepted := _again(loop, ["accept=yes"])
	var after := _again(loop, [])
	var fine: bool = accepted[0] == 0 and after[0] == 0
	wrong += int(not fine)
	print("%s accepted, then played again: ended with %d" % ["ok    " if fine else "WRONG ", after[0]])
	print("BOTCROWD %d changes, %d wrong" % [CHANGES.size() + 1, wrong])
	quit(1 if wrong else 0)

func _change(what: String) -> Array:
	var c: Array = CHANGES[what]
	var to := place.path_join(what)
	Alone.clear(to)
	_copy(place.path_join("base"), to)
	if c[0] != "":
		var text := FileAccess.get_file_as_string(to.path_join(c[0])).replace("\r\n", "\n")
		if text.count(c[1]) != 1:
			return [-1, "the text to change is there %d times" % text.count(c[1])]
		_write(to.path_join(c[0]), text.replace(c[1], c[2]))
	return _again(to, [])

func _again(project: String, args: Array) -> Array:
	var said := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", project, "--script", "res://addons/botcrowd/again.gd", "--"] + args, said, true)
	return [code, "".join(said).replace("\r", "")]

func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _copy(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for file in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(file), to.path_join(file))
	var inside := DirAccess.open(from)
	inside.include_hidden = true
	for sub in inside.get_directories():
		if sub != "goals_userdata" and sub != "userdata":
			_copy(from.path_join(sub), to.path_join(sub))
