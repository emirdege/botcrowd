extends SceneTree
## Does story.gd find what is broken in a story, and does it leave a whole one alone?
## godot --headless --path . --script res://example/story/check.gd

const Alone := preload("res://addons/botcrowd/alone.gd")
const WHERE := {"unreachable": ["attic", "attic", "cellar"], "stuck": ["cellar_dark", "cellar_dark", "cellar_dark"], "same": ["song", "song", "song"]}
var tried := 0
var bad := 0

func _initialize() -> void:
	var whole := _play("", 3, [])
	_is("the whole story: nothing is found", whole.get("findings", [0]).is_empty() and whole.get("full", false))
	_is("the whole story: three endings", whole.get("endings", {}).size() == 3)
	_is("a choice that changes only the next lines is told and is no finding", "song" in whole.get("words", []))
	for kind: String in WHERE:
		for hard in [1, 2, 3]:
			var said: Array = _play(kind, hard, []).get("findings", []).map(func(f: Dictionary) -> String: return f.kind + " " + f.where)
			_is("%s, strength %d: found at %s: %s" % [kind, hard, WHERE[kind][hard - 1], said], "%s %s" % [kind, WHERE[kind][hard - 1]] in said)
	var ring: Array = _play("ring", 3, []).get("findings", []).filter(func(f: Dictionary) -> bool: return f.kind == "stuck")
	_is("round and round without an ending: one finding, %s" % [ring.map(func(f: Dictionary) -> String: return f.where)], ring.size() == 1 and ring[0].loop)
	var short := _play("unreachable", 2, ["minutes=0"])
	_is("no time: nothing is called unreachable, and the report says that it is not known", short.get("findings", [0]).is_empty() and not short.get("full", true) and not short.get("never", []).is_empty())
	print("BOTCROWD %d checks, %d wrong" % [tried, bad])
	quit(1 if bad else 0)

func _play(fault: String, hard: int, more: Array) -> Dictionary:
	var out: String = Alone.folder("res://botcrowd_out/story_check")
	OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/story.gd", "--",
		"adapter=res://example/story/inn.gd", "fault=" + fault, "hard=%d" % hard, "out=" + out] + more)
	var file := out.path_join("story.json")
	return JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else {}

func _is(what: String, ok: bool) -> void:
	tried += 1
	if not ok:
		bad += 1
		print("BOTCROWD PROBLEM not true: ", what)
