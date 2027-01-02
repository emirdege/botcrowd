extends SceneTree
## Does goals_draft.gd find all the money of a small game, does its draft run, and are broken adapters found?
## godot --headless --path . --script res://example/goals/draft_check.gd

const Alone := preload("res://addons/botcrowd/alone.gd")
const TOOL := "res://addons/botcrowd/goals_draft.gd"
var tried := 0
var bad := 0

func _initialize() -> void:
	var out: String = Alone.folder("res://botcrowd_out/draft_check")
	var to := out.path_join("draft.gd")
	for old in DirAccess.get_files_at(out):
		if old.ends_with(".gd"):
			DirAccess.remove_absolute(out.path_join(old))
	var said := _run(["from=res://example/goals/kiosk/", "to=" + to])
	var draft := FileAccess.get_file_as_string(to)
	_say("the draft is made from the script that holds the game", "const Game := preload(\"res://example/goals/kiosk/kiosk.gd\")" in draft, said)
	_say("money is found by its price, whatever its name", "sparks (because a price is taken from it)" in said and "coins (by its name)" in said, said)
	_say("a comment and a counter of this name are no money", "5 places" in said and not "coins_seen" in said, said)
	_say("money in a dictionary is reached", "\"sparks\": float(game.data[\"sparks\"])" in draft, draft)
	_say("a product list becomes one action for each product", "shelf.gd\").GOODS.keys()" in draft, draft)
	_say("the words of a match become actions", "[\"red\",\"blue\"]" in draft, draft)
	_say("numbers come from where the game calls it", "[\"1\",\"2\"]" in draft, draft)
	_say("the function that begins a round is named", "begin(number)" in draft, draft)
	_say("money that no action reaches is in left_out()", "menu.gd:8 changes coins in _on_secret_code()" in draft, draft)
	said = _run(["from=res://example/goals/kiosk/", "to=" + to])
	_say("a file that exists is not written over", FileAccess.get_file_as_string(to) == draft and FileAccess.file_exists(out.path_join("draft_draft.gd")), said)
	said = _run(["check=" + to])
	_say("the draft runs as it is, and the questions left are named", not "SCRIPT ERROR" in said and "PROBLEM order()" in said and "the game took 9.0 sparks" in said, said)
	said = _run(["check=res://example/goals/kiosk/adapter.gd"])
	_say("nothing is wrong with the finished adapter", "The adapter works" in said and not "PROBLEM" in said, said)
	for spoil: Array in [["order", "PROBLEM order()"], ["price", "the adapter says it costs 10.0, the game took 9.0"], ["give", "PROBLEM give()"], ["refused", "always refused them: decorate:green."], ["leftover", "PROBLEM new_player()"]]:
		said = _run(["check=res://example/goals/kiosk/adapter.gd", "spoil=" + spoil[0]])
		_say("found in a broken adapter: %s" % spoil[0], spoil[1] in said and said.count("PROBLEM") == (2 if spoil[0] == "price" else 1), said)      # two products cost something
	said = _run(["check=res://example/goals/kiosk/adapter.gd", "spoil=slow"])
	_say("a slow adapter is named, with the slow function", "most of it in state()" in said and not "PROBLEM" in said, said)
	var t0 := Time.get_ticks_msec()
	said = _run(["adapter=res://example/goals/kiosk/adapter.gd", "spoil=slow", "minutes=0.05", "out=" + out.path_join("slow")], "res://addons/botcrowd/goals.gd")
	_say("with a slow adapter fewer players play, and the report says so", "instead of 8 players of each kind played" in said and Time.get_ticks_msec() - t0 < 240000, said)
	print("BOTCROWD %d of %d right" % [tried - bad, tried])
	quit(1 if bad else 0)

func _run(args: Array, tool := TOOL) -> String:
	var said := []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", tool, "--"] + args, said, true)
	return str(said[0])

func _say(what: String, right: bool, more: String) -> void:
	tried += 1
	print("ok     " if right else "WRONG  ", what)
	if not right:
		bad += 1
		print(more.left(3000))
