extends SceneTree
## Do the players with goals find what is wrong with the money of a game, and do they leave healthy games alone?
## godot --headless --path . --script res://example/goals/check.gd               one game for each mistake, and two healthy ones
##   full=yes   3 strengths x 3 seeds for each mistake, each with its healthy twin      first=1   the first seed      jobs=4   at once

const Alone := preload("res://addons/botcrowd/alone.gd")
const WHERE := {"loop": "buy:fish + sell:fish", "again": "gift", "skipped": "ticket", "piles": "coins", "short": "trip", "wall": "trip", "useless": "buy:compass", "lost": ["coins", "state[2]", "state[1]"]}
const MENDED := ["loop", "piles", "short"]      # one value of the adapter repairs these. The others are broken rules
var o := {"full": "", "first": "1", "jobs": str(maxi(1, OS.get_processor_count() / 4))}
var tried := 0
var bad := 0

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	var out: String = Alone.folder("res://botcrowd_out/goals_check")
	var cases := []
	var seed_ := int(o.first)
	for kind: String in WHERE:
		for hard: int in ([1, 1, 1, 2, 2, 2, 3, 3, 3] if o.full == "yes" else [2]):
			cases.append({"kind": kind, "hard": hard, "game": seed_})
			if o.full == "yes" or kind in ["loop", "wall"]:
				cases.append({"kind": "", "hard": hard, "game": seed_})
			seed_ += 1
	# The exploiters alone: they must do the same as with everybody else.
	cases.append({"kind": "loop", "hard": 2, "game": int(o.first) + (3 if o.full == "yes" else 0), "goals": "exploiter"})
	for dish: String in ["never", "nothing", "good"]:      # a recipe that opens a dish: never cooked, worth nothing, or earning
		cases.append({"kind": "", "hard": 3, "game": int(o.first), "dish": dish})
	var running := []
	for c: Dictionary in cases:
		while running.size() >= int(o.jobs):
			OS.delay_msec(50)
			running = running.filter(func(pid: int) -> bool: return OS.is_process_running(pid))
		c.out = out.path_join("%s_%d_%d%s" % [c.kind if c.kind else "healthy", c.hard, c.game, "_alone" if c.has("goals") else "_" + c.dish if c.has("dish") else ""])
		if DirAccess.dir_exists_absolute(c.out):
			Alone.clear(c.out)
		running.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/goals.gd", "--",
			"adapter=res://example/goals/%s.gd" % ("recipe" if c.has("dish") else "adapter"), "dish=" + c.get("dish", ""), "fault=" + c.kind, "hard=%d" % c.hard, "game=%d" % c.game, "out=" + c.out] + (["goals=" + c.goals] if c.has("goals") else [])))
	while running.any(func(pid: int) -> bool: return OS.is_process_running(pid)):
		OS.delay_msec(50)
	var found := {}
	var alarms := 0
	var healthy := 0
	for c: Dictionary in cases:
		var file: String = c.out.path_join("goals.json")
		var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else {}
		_is("%s: there is a result" % c.out.get_file(), not all.is_empty())
		if all.is_empty():
			continue
		if c.has("goals"):
			continue
		var said: Array = all.findings
		if c.has("dish"):
			_is("a recipe whose dish is %s: %s" % [c.dish, said.map(func(f: Dictionary) -> String: return f.kind + " " + f.where)],
				said.map(func(f: Dictionary) -> String: return f.kind + " " + f.where) == (["useless buy:recipe"] if c.dish == "nothing" else []) and all.get("unused", {}).has("buy:recipe") == (c.dish == "never"))
			continue
		if c.kind == "":
			healthy += 1
			alarms += said.size()
			_is("healthy game %d: nothing is found: %s" % [c.game, said.map(func(f: Dictionary) -> String: return f.kind + " " + f.where)], said.is_empty())
			continue
		var right := said.filter(func(f: Dictionary) -> bool: return f.kind == c.kind and f.where.begins_with(WHERE[c.kind][c.hard - 1] if WHERE[c.kind] is Array else WHERE[c.kind]))
		# Who swims in money needs nothing that earns more. The report says that this may only be a consequence.
		var more := said.filter(func(f: Dictionary) -> bool: return not (c.kind == "piles" and f.kind == "useless"))
		var ok: bool = right.size() == 1 and more.size() == 1
		found[c.kind] = found.get(c.kind, 0) + int(ok)
		_is("%s, strength %d, game %d: found, and nothing else: %s" % [c.kind, c.hard, c.game, said.map(func(f: Dictionary) -> String: return f.kind + " " + f.where)], ok)
		if right.is_empty():
			continue
		var f: Dictionary = right[0]
		_is("%s, game %d: the steps show it in a new process" % [c.kind, c.game], f.get("again", false))
		_is("%s, game %d: no step can be left out" % [c.kind, c.game], f.get("least", false))
		if c.kind in MENDED:
			_is("%s, game %d: a value that repairs it" % [c.kind, c.game], f.has("change"))
		if c.kind in ["loop", "again"]:
			_is("%s, game %d: who looks for it finds it, and more often than who just plays" % [c.kind, c.game], f.by.get("exploiter", 0) > f.by.get("player", 0) or c.kind == "again" and f.by.get("exploiter", 0) > 0)      # everybody closes the game now and then, and a gift forgotten by that shows to all
	var with: Array = _of(out.path_join("loop_2_%d" % (int(o.first) + (3 if o.full == "yes" else 0))))
	_is("exploiters do the same alone and among others", not with.is_empty() and with == _of(out.path_join("loop_2_%d_alone" % (int(o.first) + (3 if o.full == "yes" else 0)))))
	print("BOTCROWD found %s, false alarms in %d healthy games: %d. %d checks, %d wrong" % [found, healthy, alarms, tried, bad])
	quit(1 if bad else 0)

## What each exploiter did, as one number for each.
func _of(folder: String) -> Array:
	var file := folder.path_join("goals.json")
	return JSON.parse_string(FileAccess.get_file_as_string(file)).get("did", {}).get("exploiter", []) if FileAccess.file_exists(file) else []

func _is(what: String, ok: bool) -> void:
	tried += 1
	if not ok:
		bad += 1
		print("BOTCROWD PROBLEM not true: ", what)
