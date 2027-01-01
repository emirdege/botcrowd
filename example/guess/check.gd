extends SceneTree
## Does one number that the author of an adapter guessed hide a mistake in the game? Ten small games, each healthy and with one
## sudden jump in difficulty, each with five distances from danger in its adapter. The rules are in README.md beside this file.
## godot --headless --path . --script res://example/guess/check.gd               two games, narrowest and widest distance
##   full=yes      all twenty games and all five distances, very long      set=4   only the games of the fourth set

const Alone := preload("res://addons/botcrowd/alone.gd")
const Advice := preload("res://addons/botcrowd/advice.gd")
const Personas := preload("res://addons/botcrowd/personas.gd")
const HERE := "res://example/guess/"
const SHORT := ["orchard", "bastion"]
var o := {"full": "", "set": "", "n": "8"}
var tried := 0
var bad := 0

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	_counting()
	var full: bool = o.full == "yes"
	var out: String = Alone.folder("res://botcrowd_out/guess")
	var cases := []
	for g: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(HERE + "games.json")):
		if not full and not g.name in SHORT or o.set != "" and int(o.set) != int(g.set):
			continue
		for margin: float in (g.margins if full else [g.margins[0], g.margins[-1]]):
			for fault: String in ["yes", "no"]:
				cases.append({"game": g, "margin": margin, "fault": fault, "out": out.path_join("%s_%s_%s" % [g.name, margin, fault])})
	var running := []
	for c: Dictionary in cases:
		while running.size() >= maxi(1, OS.get_processor_count() / 2):
			OS.delay_msec(50)
			running = running.filter(func(pid: int) -> bool: return OS.is_process_running(pid))
		if DirAccess.dir_exists_absolute(c.out):
			Alone.clear(c.out)
		running.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/run.gd", "--",
			"adapter=%s%s/adapter.gd" % [HERE, c.game.name], "import=no", "workers=1", "n=" + o.n, "margin=%s" % c.margin, "fault=" + c.fault, "out=" + c.out]))
	while running.any(func(pid: int) -> bool: return OS.is_process_running(pid)):
		OS.delay_msec(50)
	var found := 0
	var broken := 0
	var wrong := 0
	print("| game | broken level | distance | broken game | healthy twin |\n|---|---|---|---|---|")
	for i in range(0, cases.size(), 2):
		var c: Dictionary = cases[i]
		var said := _jumps(c.out)
		var twin := _jumps(cases[i + 1].out)
		var right := said.has(int(c.game.level))
		var others := said.filter(func(l: int) -> bool: return l != int(c.game.level))
		broken += 1
		found += int(right)
		wrong += others.size() + twin.size()
		print("| %s | %d | %s | %s%s | %s |" % [c.game.name, c.game.level, c.margin, "found" if right else "MISSED", "" if others.is_empty() else ", WRONG: %s" % [others], "nothing said" if twin.is_empty() else "WRONG: %s" % [twin]])
		for one: Dictionary in [c, cases[i + 1]]:
			if _unfinished(one.out):
				print("BOTCROWD note: %s workers did not finish in %s, so this line says nothing about the measure" % [_unfinished(one.out), one.out])
		if not full:
			_is("%s with distance %s: the jump is found" % [c.game.name, c.margin], right)
			_is("%s with distance %s: no other level is blamed" % [c.game.name, c.margin], others.is_empty() and twin.is_empty())
	print("BOTCROWD %d of %d jumps found, %d levels wrongly blamed. %d checks, %d wrong" % [found, broken, wrong, tried, bad])
	quit(1 if bad or broken == 0 else 0)

## The levels that the report calls a sudden jump. -1: there is no report.
func _jumps(folder: String) -> Array:
	var file := folder.path_join("findings.json")
	if not FileAccess.file_exists(file):
		return [-1]
	return (JSON.parse_string(FileAccess.get_file_as_string(file)) as Array).filter(func(f: Dictionary) -> bool: return f.kind == "jump").map(func(f: Dictionary) -> int: return int(f.level))

## Workers that stopped before their last line: Godot itself now and then crashes at the start.
func _unfinished(folder: String) -> int:
	return Array(DirAccess.get_files_at(folder)).filter(func(f: String) -> bool: return f.begins_with("worker_") and f.ends_with(".log") and not "BOTCROWD attempts=" in FileAccess.get_file_as_string(folder.path_join(f))).size()

func _counting() -> void:
	var climbers := func(levels: Array) -> Array:
		var out := []
		for l in levels.size():
			for i in 8:
				out.append({"persona": "hands", "player": i, "level": l, "result": "measured", "octave": levels[l] + 0.1 * (i % 2), "care": true, "won": levels[l] >= 0.0})
		return out
	var at := func(levels: Array, l: int) -> Dictionary: return Advice.climbs(Advice.demands(climbers.call(levels)), l)[0]
	var c: Dictionary = at.call([4.0, 3.0, 4.0], 1)
	_is("half as forgiving is one octave: %s" % [c], absf(c.d[0] - 1.0) < 0.001 and c.d[1] > 3.0 and absf(c.alone - 1.0) < 0.001)
	c = at.call([6.0, 4.0, 4.0], 1)
	_is("hard from here on is no jump: %s" % [c], c.d[0] > 0.9 and c.alone < 0.001)
	_is("where bad hands change nothing, nothing was measured", at.call([8.0, 8.0, 8.0], 1).blind and not at.call([4.0, 4.0, 4.0], 1).blind)
	_is("a level that no climber finished cannot be passed", not Advice.passable(climbers.call([-0.1]), 0) and Advice.passable(climbers.call([0.0]), 0))
	# The usual players lose more on level 2 and 3 than on level 1. That alone is no jump.
	var rows := []
	for l in 3:
		for i in 12:
			for again in ([1, 2, 2][l] + 1):
				rows.append({"persona": "novice", "player": i, "level": l, "attempt": again + 1, "result": "won" if again == [1, 2, 2][l] else "lost"})
				if l > 0 and again < 2:
					rows.append({"persona": "novice", "player": i, "level": l, "attempt": 9, "result": "lost"})
	var kinds := func(levels: Array) -> Array: return Advice.findings(rows, [], climbers.call(levels) if levels else [], true, false, {}, func(l: int) -> String: return str(l), [], "").map(func(f: Dictionary) -> String: return "%s %d" % [f.kind, f.level])
	_is("difficulty that rises and stays is not called a jump: %s" % [kinds.call([4.0, 3.0, 3.0])], not "jump 2" in kinds.call([4.0, 3.0, 3.0]))
	var hung: Array = climbers.call([4.0, 3.0, 4.0]).map(func(r: Dictionary) -> Dictionary: return r.merged({"frozen": 3}) if r.level == 1 else r)
	_is("a level where the measurements hung is not called a jump", Advice.climbs(Advice.demands(hung), 1).is_empty() and not Advice.passable(hung, 1))
	_is("an adapter may call something octave too", not Advice.measured({"persona": "novice", "result": "won", "octave": 4}))
	_is("a level beside one that is far too easy is no jump", not "jump 1" in kinds.call([4.0, 5.0, 4.0, 4.0]) and not "jump 3" in kinds.call([4.0, 5.0, 4.0, 4.0]))
	_is("a level that forgives half as much is one", "jump 2" in kinds.call([4.0, 3.0, 4.0]))
	# The other way round: a level that forgives twice as much. And beside a level that is far too hard, none is too easy.
	_is("a level that forgives twice as much is too easy", "too_easy 2" in kinds.call([4.0, 5.0, 4.0]))
	_is("beside a level that is far too hard, none is too easy: %s" % [kinds.call([4.0, 4.0, 2.5, 4.0, 4.0])], not kinds.call([4.0, 4.0, 2.5, 4.0, 4.0]).any(func(k: String) -> bool: return k.begins_with("too_easy")))
	_is("where it gets easier and stays so, nothing is too easy", not kinds.call([3.0, 4.0, 4.0]).any(func(k: String) -> bool: return k.begins_with("too_easy")))
	# After the first few climbers the others only go where something may be wrong, and start between the level and those beside it.
	# As in a real run, two of each kind are the first.
	var two := func(levels: Array) -> Array: return climbers.call(levels).filter(func(r: Dictionary) -> bool: return r.player < 2)
	var few: Array = two.call([4.0, 4.0, 4.0, 3.0, 4.0, 4.0, 4.0])
	var people := []
	for l in 7:
		for i in 12:
			people.append({"persona": "novice", "player": i, "level": l, "attempt": 1, "result": "won"})
	var where: Dictionary = Advice.doubtful(people + few)
	_is("more climbers go to the level that stands out and those beside it: %s" % [where], where.keys() == ["hands"] and where.hands.has(3) and where.hands.has(2) and where.hands.has(4) and not where.hands.has(0) and not where.hands.has(6))
	_is("they start between the level and those beside it", where.get("hands", {}).get(3, 0.0) > 3.0 and where.get("hands", {}).get(3, 9.0) < 4.0)
	_is("levels that are compared start at the same place", where.get("hands", {}).values().all(func(x: float) -> bool: return x == where.hands[3]))
	# The first ones saw a jump on level 2, and those who looked again did not: then there is none. And the other way round.
	var again := func(levels: Array) -> Array: return climbers.call(levels).map(func(r: Dictionary) -> Dictionary: return r.merged({"again": true}))
	var told := func(first: Array, second: Array) -> Array: return Advice.clear(Advice.climbs(Advice.demands(climbers.call(first) + again.call(second)), 1))
	_is("only those who look again decide", told.call([4.0, 2.0, 4.0], [4.0, 4.0, 4.0]).is_empty() and told.call([4.0, 3.9, 4.0], [4.0, 3.0, 4.0]).size() == 1)
	# The second round went to levels 3 to 5 and shows that level 3 stands out. Level 2 was measured by the first few only: it is among them.
	var second: Array = people + two.call([4.0, 4.0, 4.0, 4.0, 4.0]) + again.call([4.0, 4.0, 3.0, 4.0, 4.0]).filter(func(r: Dictionary) -> bool: return r.level >= 2)
	_is("a doubt from the second round is measured to its end", Advice.doubtful(second).get("hands", {}).has(1))
	# Three who look again and see nothing end the doubt, and nobody else has to go.
	_is("where the doubt is gone, nobody follows", Advice.doubtful(people + two.call([4.0, 3.0, 4.0]) + again.call([4.0, 4.0, 4.0]).filter(func(r: Dictionary) -> bool: return r.player in [2, 4, 6])).is_empty())
	# Late eyes are measured without any luck. Levels that differ by a hair must not come out most of a step apart.
	var rounded := func(limit: float, n: int) -> float:
		var sum := 0.0
		for i in n:
			var at_ := 5.5 + Personas.spread(i, n)
			while at_ <= limit:
				at_ += Personas.STEP
			while at_ > limit:
				at_ -= Personas.STEP
			sum += (at_ + Personas.STEP / 2.0) / n      # the middle between the last win and the first loss
		return sum
	var off := range(100).map(func(x: int) -> float: return absf(rounded.call(4.5 + x * 0.02, 5) - (4.5 + x * 0.02)))
	_is("the starts are spread so that rounding cancels out: at most %.2f octaves off" % off.max(), off.max() <= 0.06)
	# At an end of the ladder too: a start beyond it would be cut off, and the starts would not be spread any more.
	for limit: float in [7.9, 0.1]:
		var end: Dictionary = Advice.doubtful(people + two.call([limit, limit, limit, 4.0, limit, limit, limit])).get("hands", {})
		_is("the starts stay on the ladder near its end: %s" % [end], not end.is_empty() and end.values().all(func(x: float) -> bool: return x + Personas.spread(0, 5) >= 0.0 and x + Personas.spread(4, 5) <= 8.0))
	_is("a difference of exactly the limit counts", Advice.clear([{"kind": "timing", "people": 5, "d": [2.3 - 2.0, 9.0], "alone": 2.3 - 2.0}]).size() == 1)
	_is("where enough have measured and agree, nobody else goes", Advice.doubtful(people + two.call([4.0, 3.0, 4.0]) + again.call([4.0, 3.0, 4.0])).is_empty())
	_is("nobody is sent into a game without a doubt", Advice.doubtful(people + two.call([4.0, 4.0, 4.0, 4.0])).is_empty())
	_tools()

## The same seed measures the same with one worker and with three, and try.gd can work with what climbers measure.
func _tools() -> void:
	var out: String = Alone.folder("res://botcrowd_out/guess")
	var seen := []
	var pids := []
	for workers in [1, 3]:
		pids.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/run.gd", "--", "adapter=%sorchard/adapter.gd" % HERE, "import=no", "n=8", "fault=yes", "workers=%d" % workers, "out=" + out.path_join("workers_%d" % workers)]))
	while pids.any(func(pid: int) -> bool: return OS.is_process_running(pid)):
		OS.delay_msec(50)
	for workers in [1, 3]:
		var rows: Array = load("res://addons/botcrowd/report.gd")._read(out.path_join("workers_%d" % workers)).map(func(r: Dictionary) -> String:
			if int(r.get("scares", 0)) == 0:      # whether a zero is written depends on what the worker saw before
				r.erase("scares")
			return JSON.stringify(r))
		rows.sort()
		seen.append(rows)
	_is("one worker and three measure the same, also in the second round", seen[0].size() > 100 and seen[0] == seen[1] and seen[0].any(func(r: String) -> bool: return "\"again\":true" in r))
	_is("and say the same", FileAccess.get_file_as_string(out.path_join("workers_1/findings.json")) == FileAccess.get_file_as_string(out.path_join("workers_3/findings.json")))
	var tried_ := out.path_join("try")
	if FileAccess.file_exists(tried_.path_join("try.json")):
		DirAccess.remove_absolute(tried_.path_join("try.json"))
	OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/try.gd", "--", "adapter=res://example/exam/adapter.gd", "import=no", "n=8", "knob=gap", "exam=1000", "fault=jump", "severity=1", "place=1", "level=2", "margin=25", "out=" + tried_])
	var r: Variant = JSON.parse_string(FileAccess.get_file_as_string(tried_.path_join("try.json"))) if FileAccess.file_exists(tried_.path_join("try.json")) else {}
	_is("try.gd finds a repair also when the usual players hardly lose: %s" % [r], r.get("by", "") != "" and r.get("tries", []).size() > 0 and r.get("helped", false))

func _is(what: String, ok: bool) -> void:
	tried += 1
	if not ok:
		bad += 1
		print("BOTCROWD PROBLEM not true: ", what)
