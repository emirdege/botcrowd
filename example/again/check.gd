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
	"stops": [HARBOUR, "if passed >= TRIPS or", "if passed >= 12 or", 1, "of the players got through"],
	"reward gone": [HARBOUR, "passed < (n + 1) * 5:", "passed < (n + 1) * 5 + 9 * int(n == 2):", 1, "nobody gets this any more: chest:2"],
	"pays more": [HARBOUR, "coins += v.chest", "coins += v.chest * 2.0", 0, "chest:"],
	"own": ["own_test.gd", "quit(0)", "quit(3)", 1, "WORSE    res://own_test.gd ended with 3"],
	"new product": [HARBOUR, "\"hat\": return 45.0", "\"hat\": return 45.0\n\t\t\"lamp\": return 60.0", 3, "NOT TESTED  new: lamp"],
	"new rule": [HARBOUR, "func sleep() -> void:", "func bottle_post() -> void:\n\tcoins += 5.0\n\nfunc sleep() -> void:", 3, "NOT TESTED  new: bottle_post()"],
	"new places": [GAME, "const SHIELD_PRICE := 30", "const CAVES := [\n\t[\"Deep cave\", [[500, 300, 200]]],\n\t[\"Wet cave\", [[500, 300, 190]]],\n]\nconst SHIELD_PRICE := 30", 3, "NOT TESTED  new: "],
	"new level, met": [GAME, "[1640, 270, 140]]],", "[1640, 270, 140]]],\n\t[\"Shore\", [[500, 270, 230], [850, 200, 220], [1200, 330, 220], [1550, 250, 210], [1900, 300, 210]]],", 0, "nothing got worse"],
	"table moved": [HARBOUR, "\"hat\": return 45.0\n\t\t\"ticket\": return roundf(v.ticket)\n\treturn 0.0", "\"ticket\": return roundf(v.ticket)\n\treturn more(what)\n\nfunc more(what: String) -> float:\n\tmatch what:\n\t\t\"hat\": return 45.0\n\treturn 0.0", 0, "nothing got worse"],
	"new number": [GAME, "const SHIELD_PRICE := 30", "const WAVE := {\"height\": 3, \"speed\": 2}\nconst SHIELD_PRICE := 30", 0, "nothing got worse"],
	"new button": [GAME, "var holding := false", "var holding := false\n\nfunc wave_flag() -> void:\n\tholding = false\n", 0, "nothing got worse"],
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
	# Milestones that are numbers come back from a file as 35.0. That once switched the whole comparison off.
	var adapter := base.path_join("example/goals/adapter.gd")
	_write(adapter, FileAccess.get_file_as_string(adapter).replace("-> String: return \"trip %d\" % (n + 1)", "-> int: return n + 1"))
	_write(base.path_join("own_test.gd"), "extends SceneTree\nfunc _initialize() -> void:\n\tquit(0)\n")
	var wrong := 0
	var first := _again(base, ["tests=" + TESTS])
	if first[0] != 0:
		print("WRONG  the good state was not kept\n", first[1])
		quit(1)
		return
	# Without n= it chooses the number itself and writes it down. A try leaves the game alone and takes its copy away.
	var sized := place.path_join("sized")
	Alone.clear(sized)
	_copy(base, sized)
	var chose := _again(sized, ["minutes=0.5", "tests=" + TESTS.replace(" n=4", "").replace(" n=6", "")])
	var lines := FileAccess.get_file_as_string(sized.path_join("botcrowd_tests.txt")).strip_edges().split("\n")
	var quiet := _again(sized, [])
	var chosen: bool = chose[0] == 0 and lines.size() == 3 and " n=" in lines[0] and " n=" in lines[1] and not " n=" in lines[2] and quiet[0] == 0
	wrong += int(not chosen)
	print("%s it chose the players itself: %s" % ["ok    " if chosen else "WRONG ", " / ".join(lines)])
	var was := FileAccess.get_file_as_string(sized.path_join(HARBOUR))
	var tries := [[HARBOUR, "\"fish_back\": 0.6", "\"fish_back\": 1.3"], ["own_test.gd", "quit(0)", "quit( 0)"], ["own_test.gd", "not there", "x"]].map(func(t: Array) -> Array:
		_write(sized.path_join("try.json"), JSON.stringify([{"file": t[0], "old": t[1], "new": t[2]}]))
		return _again(sized, ["try=try.json"]))
	var found: Array = tries[0]
	var missed: Array = tries[1]
	var nowhere: Array = tries[2]
	var tried: bool = found[0] == 0 and "money comes from nothing" in found[1] and missed[0] == 1 and nowhere[0] == 2 and FileAccess.get_file_as_string(sized.path_join(HARBOUR)) == was and not FileAccess.file_exists(sized.path_join("botcrowd_out/again/try/project.godot"))
	wrong += int(not tried)
	print("%s a try in a copy: ended with %d, %d, %d" % ["ok    " if tried else "WRONG ", found[0], missed[0], nowhere[0]])
	if not chosen or not tried:
		print((chose[1] + quiet[1] + found[1] + missed[1] + nowhere[1]).right(3000))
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
	# What no adapter reaches stays on the list, also when the change was accepted.
	var lamp := place.path_join("new product")
	_again(lamp, ["accept=yes"])
	var still := _again(lamp, [])
	var stays: bool = still[0] == 3 and "new: lamp" in still[1] and not "nothing got worse" in still[1]
	wrong += int(not stays)
	print("%s new and accepted, still not tested: ended with %d" % ["ok    " if stays else "WRONG ", still[0]])
	print("BOTCROWD %d changes, %d wrong" % [CHANGES.size() + 4, wrong])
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
	var code := -1
	for i in 2:
		said.clear()
		code = OS.execute(OS.get_executable_path(), ["--headless", "--path", project, "--script", "res://addons/botcrowd/again.gd", "--"] + args, said, true)
		if code == 0 or "".join(said).strip_edges() != "":
			break
		print("       Godot fell over without a word (%d), once more" % code)      # again.gd always says something, so it never began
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
