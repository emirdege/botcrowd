extends SceneTree
## How many mistakes do the tools find, and how often do they complain about a healthy game? Makes games with one mistake
## each and a healthy twin of every one, runs the tools and counts. The rules are in README.md beside this file.
## godot --headless --path . --script res://example/exam/exam.gd                 the short exam, for every change
##   full=yes      27 games for each mistake: 3 severities x 3 places x 3 seeds. Some minutes
##   set=test      the games that are kept for the end. Default: tune, the ones to work with. test was opened for 0.3.0, second and third after it
##   only=jump     one kind of mistake   n=8   players of each kind on each level
##   repair=yes    instead: do the repairs help that try.gd finds for the 9 sudden jumps of severity 3?
##   again=yes     only count again, from the results that are there

const Alone := preload("res://addons/botcrowd/alone.gd")
const Choice := preload("res://addons/botcrowd/choice.gd")
const OUT := "res://botcrowd_out/exam"
const PHONE := "res://example/exam/phone"
const PLACES := [1, 4, 6]       # of eight levels, the first is 0
const FLIGHT := {"impossible": "nobody_finishes", "jump": "jump", "too_easy": "too_easy", "stuck": "stuck", "pay_wall": "pay_wall"}
const BUTTONS := ["Shop", "Album", "Daily"]
const FILES := ["count", "album", "daily"]
const OTHER := ["script_error", "incomplete", "one_spot", "why"]
const SAID_BY := {"nobody_finishes": ["sweep"], "jump": ["sweep"], "too_easy": ["sweep"], "pay_wall": ["journey"], "off_screen": ["phone"], "save": ["phone"], "fake_choice": ["choice"]}    # only these runs can say it
const REMARKS := ["one_spot", "why"]    # they describe losses and do not say that something is broken. Counted, but no alarm
const NOT_YET := []      # mistakes that are not found today even when they are obvious
## What else may truly be said about the broken level. Any other kind of trouble named there is a wrong answer.
const ALSO := {"impossible": ["jump"], "jump": ["nobody_finishes"], "too_easy": [], "stuck": ["nobody_finishes", "jump"], "pay_wall": ["jump", "nobody_finishes"]}
const NO_TOOL := {}
const FIRST := {"tune": 1000, "test": 101000, "second": 201000, "third": 301000}      # the first seed of each set

var o := {"full": "", "set": "tune", "only": "", "n": "8", "again": "", "repair": ""}
var bad := 0
var tried := 0
var took := {}      # kind of mistake: seconds

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	_counting()
	if o.repair == "yes":
		_repairs()
		return
	var cases := _cases()
	_the_games_are_what_they_say(cases)
	if o.full != "yes":
		_advice()
	if o.again != "yes":
		_play(cases)
	for c: Dictionary in cases:
		c.found = _found(c)
	var text := page(cases)
	var f := FileAccess.open(Alone.folder(OUT).path_join("exam_%s_n%s.md" % [o.set if o.full == "yes" else "short", o.n]), FileAccess.WRITE)
	f.store_string(text)
	f.close()
	print(text)
	if o.full != "yes":
		for c: Dictionary in cases:
			var alarms: Array = c.found.wrong.filter(func(kind: String) -> bool: return not kind in REMARKS)
			_is("%s: no false alarm" % c.id, c.found.ran and alarms.is_empty())
			if c.fault != "" and not c.fault in NOT_YET:
				_is("%s: found" % c.id, c.found.right)
	print("BOTCROWD %d checks, %d wrong" % [tried, bad])
	quit(1 if bad or tried < 8 else 0)

## Every case: {id, fault, severity, place, game, kind of run}. game is the seed: no two cases of one kind share a game.
func _cases() -> Array:
	var out := []
	var first: int = FIRST[o.set]
	var faults := (FLIGHT.keys() + ["fake_choice", "off_screen", "save"]).filter(func(f: String) -> bool: return o.only in ["", f])
	for i in 27:
		if o.full != "yes" and i != 14:    # severity 3, a place in the middle
			continue
		var severity: int = i / 9 + 1 if o.full == "yes" else 3
		var place: int = i / 3 % 3
		for fault: String in faults:
			out.append({"fault": fault, "severity": severity, "place": place, "game": first + i})
		for tool_: String in ["sweep", "journey", "choice", "phone"]:
			if faults.any(func(f: String) -> bool: return _tool(f) == tool_):
				out.append({"fault": "", "severity": 0, "place": place, "game": first + i, "tool": tool_})
	for c: Dictionary in out:
		if not c.has("tool"):
			c.tool = _tool(c.fault)
		c.id = "%s_%s_%d_%d_%d" % [c.tool, c.fault if c.fault else "healthy", c.severity, c.place, c.game]
	return out

## A repair counts if, with players that did not choose it, at least half of the extra trouble is gone and the level is not
## easier than the ones beside it by more than half a loss for each player. No suggestion counts as a failure.
func _repairs() -> void:
	var out: String = Alone.folder(OUT + "/repair")
	var running := []
	var games := range(18, 27).map(func(i: int) -> Array: return [FIRST[o.set] + i, PLACES[i / 3 % 3]])
	for g: Array in games:
		while running.size() >= 3:
			running = _wait(running)
		if o.again != "yes":
			running.append([OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/try.gd", "--", "adapter=res://example/exam/adapter.gd", "import=no", "workers=2",
				"exam=%d" % g[0], "fault=jump", "severity=3", "place=%d" % g[1], "level=%d" % (g[1] + 1), "out=" + out.path_join(str(g[0]))]), Time.get_ticks_msec(), "repair"])
	while not running.is_empty():
		running = _wait(running)
	var good := 0
	print("| game | level | value | from | to | extra trouble before | after | |\n|---|---|---|---|---|---|---|---|")
	for g: Array in games:
		var file := out.path_join("%d/try.json" % g[0])
		var r: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else {}
		var ok: bool = r.has("check_after") and r.helped and r.check_after >= -0.5 and r.check_after <= r.check_before * 0.5
		good += int(ok)
		print("| %d | %d | %s | %.0f | %.0f | %+.1f | %+.1f | %s |" % [g[0], g[1] + 1, r.get("knob", "nothing"), r.get("from", 0.0), r.get("value", 0.0), r.get("check_before", 0.0), r.get("check_after", 0.0), "repaired" if ok else "NOT repaired"])
	print("BOTCROWD %d of %d repaired" % [good, games.size()])
	quit(0 if good >= 8 else 1)

static func _tool(fault: String) -> String:
	return "choice" if fault == "fake_choice" else "journey" if fault == "pay_wall" else ("sweep" if FLIGHT.has(fault) else "phone")

func _folder(c: Dictionary) -> String:
	return ProjectSettings.globalize_path(OUT.path_join("n%s" % o.n if c.tool != "phone" else "phone").path_join(c.id))

## As many games at once as half of the CPU cores. A tool that does not end in five minutes is stopped, and counts as not found.
func _play(cases: Array) -> void:
	Alone.folder(OUT)
	var me := ProjectSettings.globalize_path("res://")
	var raw := ProjectSettings.globalize_path(OUT.path_join("phone_raw"))
	if cases.any(func(c: Dictionary) -> bool: return c.tool == "phone"):
		_copy(ProjectSettings.globalize_path(PHONE), raw)
		DirAccess.rename_absolute(raw.path_join("project.txt"), raw.path_join("project.godot"))
		_copy(me.path_join("addons/botcrowd"), raw.path_join("addons/botcrowd"))
		_is("the phone game can be imported", Alone.import(raw) == "")
	var running := []
	for c: Dictionary in cases:
		var out := _folder(c)
		if DirAccess.dir_exists_absolute(out):
			Alone.clear(out)
		DirAccess.make_dir_recursive_absolute(out)
		if c.tool != "phone":
			var args := ["--headless", "--log-file", out.path_join("log.txt"), "--path", me, "--script", "res://addons/botcrowd/%s.gd" % ("choice" if c.tool == "choice" else "run"), "--", "adapter=res://example/exam/adapter.gd", "import=no", "workers=1", "n=" + o.n,
				"mode=" + c.tool, "exam=%d" % c.game, "fault=" + c.fault, "severity=%d" % c.severity, "place=%d" % PLACES[c.place], "shop=%s" % ("closed" if c.tool == "journey" else ""), "out=" + out]
			running = _start(running, args, c.fault)
			continue
		_copy(raw, out)
		var code := FileAccess.get_file_as_string(out.path_join("main.gd"))
		code = code.replace("const FAULT := \"\"", "const FAULT := \"%s\"" % c.fault).replace("const SEVERITY := 0", "const SEVERITY := %d" % maxi(0, c.severity - 1)).replace("const PLACE := 0", "const PLACE := %d" % c.place).replace("const SEED := 1", "const SEED := %d" % c.game)
		var f := FileAccess.open(out.path_join("main.gd"), FileAccess.WRITE)
		f.store_string(code)
		f.close()
		if c.fault != "save":
			running = _start(running, ["--headless", "--log-file", out.path_join("screens.txt"), "--path", out, "--script", "res://addons/botcrowd/screens.gd", "--", "pictures=no", "out=res://botcrowd_out/screens"], c.fault)
		if c.fault != "off_screen":
			running = _start(running, ["--headless", "--log-file", out.path_join("survive.txt"), "--path", out, "--script", "res://addons/botcrowd/survive.gd", "--", "seconds=5", "out=res://botcrowd_out/survive"], c.fault)
	while not running.is_empty():
		running = _wait(running)

func _start(running: Array, args: Array, fault: String) -> Array:
	while running.size() >= maxi(1, OS.get_processor_count() / 2):
		running = _wait(running)
	running.append([OS.create_process(OS.get_executable_path(), args), Time.get_ticks_msec(), fault])
	return running

func _wait(running: Array) -> Array:
	OS.delay_msec(50)
	return running.filter(func(r: Array) -> bool:
		if OS.is_process_running(r[0]):
			if Time.get_ticks_msec() - r[1] < 300000:
				return true
			OS.kill(r[0])
		took[r[2]] = took.get(r[2], 0.0) + (Time.get_ticks_msec() - r[1]) / 1000.0
		return false)

## {"right": the mistake was named, with its kind and place, "wrong": [kinds that were named somewhere they are not]}
func _found(c: Dictionary) -> Dictionary:
	var out := {"right": false, "wrong": [], "ran": false}
	if c.tool == "choice":
		var said := _folder(c).path_join("choice.json")
		var one: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(said))[0] if FileAccess.file_exists(said) else {"kind": "not_measured"}
		out.ran = one.kind != "not_measured"
		var false_: bool = one.kind in ["changes_nothing", "always_best", "never_worth_it"]
		# What adapter.gd makes for this seed, see low_road(). The right answer names the kind, and which road is better.
		var truth: Array = [["changes_nothing", ""], ["always_best", "low"], ["always_best", "high"]][c.game % 3]
		out.right = c.fault != "" and one.kind == truth[0] and one.get("best", "") == truth[1]
		out.wrong = ["fake_choice"] if false_ and c.fault == "" else []
		return out
	if c.tool != "phone":
		var file := _folder(c).path_join("findings.json")
		out.ran = FileAccess.file_exists(file)
		return _judge(c, JSON.parse_string(FileAccess.get_file_as_string(file)) if out.ran else [], out)
	var screens := FileAccess.get_file_as_string(_folder(c).path_join("screens.txt")) if c.fault != "save" else ""
	var survive := FileAccess.get_file_as_string(_folder(c).path_join("survive.txt")) if c.fault != "off_screen" else ""
	out.ran = (c.fault == "save" or "BOTCROWD " in screens) and (c.fault == "off_screen" or "BOTCROWD " in survive)
	for i in 3:
		if RegEx.create_from_string("PROBLEM.*\"?%s\"? is partly outside the screen" % BUTTONS[i]).search(screens):
			if c.fault == "off_screen" and c.place == i:
				out.right = true
			else:
				out.wrong.append("off_screen")
	for i in 3:
		if "PROBLEM  start with %s.json" % FILES[i] in survive:
			if c.fault == "save" and c.place == i:
				out.right = true
			else:
				out.wrong.append("save")
	return out

static func _judge(c: Dictionary, list: Array, out: Dictionary) -> Dictionary:
	for x: Dictionary in list:
		var here: bool = c.fault != "" and int(x.level) == PLACES[c.place] + 1
		if here and x.kind == FLIGHT[c.fault]:
			out.right = true
		elif (not here or not x.kind in ALSO[c.fault] + OTHER) and x.kind in FLIGHT.values() + OTHER and not x.kind in out.wrong:
			out.wrong.append(x.kind)
	return out

func page(cases: Array) -> String:
	var t: Array[String] = ["# Exam: %s games, %s players of each kind on each level" % ["short set of" if o.full != "yes" else {"tune": "tuning", "test": "test", "second": "second test", "third": "third test"}[o.set], o.n], "",
		"| mistake | found | 95% interval | severity 1 / 2 / 3 | seconds for one game |", "|---|---|---|---|---|"]
	for fault: String in FLIGHT.keys() + ["fake_choice", "off_screen", "save"]:
		var mine := cases.filter(func(c: Dictionary) -> bool: return c.fault == fault)
		if mine.is_empty():
			continue
		var right := mine.filter(func(c: Dictionary) -> bool: return c.found.right).size()
		var steps := [1, 2, 3].map(func(s: int) -> String:
			var some := mine.filter(func(c: Dictionary) -> bool: return c.severity == s)
			return "%d of %d" % [some.filter(func(c: Dictionary) -> bool: return c.found.right).size(), some.size()])
		t.append("| %s%s | %d of %d | %s | %s | %.1f |" % [fault, "" if not fault in NOT_YET else " (not yet)", right, mine.size(), _percent(wilson(right, mine.size())), " / ".join(steps), took.get(fault, 0.0) / mine.size()])
	for fault: String in NO_TOOL:
		if o.only == "":
			t.append("| %s: %s | no tool looks for this | | | |" % [fault, NO_TOOL[fault]])
	t += ["", "| what was said | in healthy games | 95% interval | right, of all times it was said |", "|---|---|---|---|"]
	for kind: String in FLIGHT.values() + OTHER + ["fake_choice", "off_screen", "save"]:
		var healthy := cases.filter(func(c: Dictionary) -> bool: return c.fault == "" and c.tool in SAID_BY.get(kind, ["sweep", "journey"]))
		if healthy.is_empty():
			continue
		var wrong := healthy.filter(func(c: Dictionary) -> bool: return kind in c.found.wrong).size()
		var anywhere := cases.filter(func(c: Dictionary) -> bool: return kind in c.found.wrong).size()
		var right := cases.filter(func(c: Dictionary) -> bool: return c.found.right and FLIGHT.get(c.fault, c.fault) == kind).size()
		t.append("| %s | %d of %d | %s | %s |" % [kind + (" (a remark)" if kind in REMARKS else ""), wrong, healthy.size(), _percent(wilson(wrong, healthy.size())), "%d of %d, %s" % [right, right + anywhere, _percent(wilson(right, right + anywhere))] if right > 0 else ("never right to say here, said %d times" % anywhere if anywhere else "never said")])
	var not_run := cases.filter(func(c: Dictionary) -> bool: return not c.found.ran)
	if not_run:
		t += ["", "No result, counted as not found: " + ", ".join(not_run.map(func(c: Dictionary) -> String: return c.id))]
	var missed := cases.filter(func(c: Dictionary) -> bool: return c.fault != "" and not c.found.right)
	if missed:
		t += ["", "Missed: " + ", ".join(missed.map(func(c: Dictionary) -> String: return c.id))]
	var alarms := cases.filter(func(c: Dictionary) -> bool: return not c.found.wrong.is_empty())
	if alarms:
		t += ["", "False alarms: " + ", ".join(alarms.map(func(c: Dictionary) -> String: return "%s (%s)" % [c.id, ", ".join(c.found.wrong)]))]
	return "\n".join(t) + "\n"

## 95% interval for a share, after Wilson. Also right for 0 of 27, where the simple formula says 0% to 0%.
static func wilson(right: int, all: int) -> Array:
	if all == 0:
		return [0.0, 1.0]
	var z := 1.96
	var p := float(right) / all
	var middle := (p + z * z / (2.0 * all)) / (1.0 + z * z / all)
	var half := z / (1.0 + z * z / all) * sqrt(p * (1.0 - p) / all + z * z / (4.0 * all * all))
	return [maxf(0.0, middle - half), minf(1.0, middle + half)]

static func _percent(i: Array) -> String:
	return "%.0f to %.0f%%" % [i[0] * 100.0, i[1] * 100.0]

## The truth must not come from the bots: is an impossible level impossible, and is every healthy one possible?
## Follows the lowest and the highest place that the plane can reach with every speed.
func _the_games_are_what_they_say(cases: Array) -> void:
	const Adapter := preload("res://example/exam/adapter.gd")
	var wrong: Array[String] = []
	for c: Dictionary in cases:
		if c.tool in ["phone", "choice"]:
			continue
		var fake := Fake.new()
		fake.levels = Adapter.levels(c.game)
		if c.fault:
			Adapter.break_it(fake, c.fault, c.severity - 1, PLACES[c.place])
		for l in fake.levels.size():
			var must: bool = not (c.fault == "impossible" and l == PLACES[c.place])
			if not (c.fault == "pay_wall" and l == PLACES[c.place]) and _can_be_flown(fake.levels[l][1]) != must:
				wrong.append("%s level %d" % [c.id, l + 1])
		fake.free()
	_is("impossible levels are impossible, all others are not %s" % ", ".join(wrong), wrong.is_empty())

class Fake extends Node:
	var levels: Array
	var price := 0
	var sticks_at := 0
	var sticks := 0.0

func _can_be_flown(walls: Array) -> bool:
	const Flight := preload("res://example/flight.gd")
	var most := ceili(Flight.MAX_CLIMB / (Flight.LIFT * Flight.STEP))
	var now := {0: [270.0, 270.0]}      # speed, counted in steps of holding or not: lowest and highest place with that speed
	var x := 0.0
	while x < Flight.length(walls):
		x += Flight.SPEED * Flight.STEP
		var top := Flight.RADIUS
		var bottom := Flight.HEIGHT - Flight.RADIUS
		for w: Array in walls:
			if absf(x - w[0]) < Flight.WALL * 0.5 + Flight.RADIUS:
				top = maxf(top, w[1] - w[2] * 0.5 + Flight.RADIUS)
				bottom = minf(bottom, w[1] + w[2] * 0.5 - Flight.RADIUS)
		var next := {}
		for speed: int in now:
			for push: int in [-1, 1]:
				var v := clampi(speed + push, -most, most)
				var move := clampf(v * Flight.LIFT * Flight.STEP, -Flight.MAX_CLIMB, Flight.MAX_CLIMB) * Flight.STEP
				var low := maxf(now[speed][0] + move, top)
				var high := minf(now[speed][1] + move, bottom)
				if low <= high:
					var there: Array = next.get_or_add(v, [low, high])
					there[0] = minf(there[0], low)
					there[1] = maxf(there[1], high)
		now = next
		if now.is_empty():
			return false
	return true

func _counting() -> void:
	_is("Wilson: 0 of 27 is 0 to 12%", _percent(wilson(0, 27)) == "0 to 12%")
	_is("Wilson: 8 of 10 is 49 to 94%", _percent(wilson(8, 10)) == "49 to 94%")
	_is("Wilson: 0 of 0 says nothing", _percent(wilson(0, 0)) == "0 to 100%")

	var c := {"fault": "stuck", "place": 1}      # the second place is level 5
	for test: Array in [[[], false, []], [[["stuck", 5]], true, []], [[["stuck", 4]], false, ["stuck"]], [[["stuck", 5], ["stuck", 5], ["stuck", 2], ["stuck", 3]], true, ["stuck"]], [[["nobody_finishes", 5], ["one_spot", 5]], false, []], [[["pay_wall", 5]], false, ["pay_wall"]]]:
		var got := _judge(c, test[0].map(func(x: Array) -> Dictionary: return {"kind": x[0], "level": x[1]}), {"right": false, "wrong": []})
		_is("counting %s" % [test], got.right == test[1] and got.wrong == test[2])

func _advice() -> void:
	const Advice := preload("res://addons/botcrowd/advice.gd")
	var crowd := func(losses: float) -> Array: return range(24).map(func(i: int) -> float: return losses + float(i % 2))
	var d: Array = Advice.against({0: crowd.call(0), 1: crowd.call(3), 2: crowd.call(1)}, 1)
	_is("a level is compared with both beside it", absf(d[0] - 2.5) < 0.001 and d[1] > 3.0)
	_is("nothing is said about 11 players", Advice.against({0: range(11), 1: range(11)}, 1).is_empty())
	var knobs := {}
	for l in 3:
		knobs[l] = [{"id": "gap", "value": [100.0, 60.0, 100.0][l], "easier": 1, "step": 1.0}, {"id": "speed", "value": [5.0, 5.2, 5.0][l], "easier": -1}, {"id": "wind", "value": [4.0, 1.0, 4.0][l], "easier": -1}]
	var list: Array = Advice.suspects(knobs, 1, true)
	_is("only the value that points the wrong way is a suspect", list.size() == 1 and list[0].id == "gap" and list[0].to == 100.0)
	_is("without knobs the cause is not known", "not known" in Advice.advise({}, 1, true) and Advice.change({}, 1, true).is_empty())
	# 24 players with 4 purses. One purse buys half of the time, and only those who really bought get past.
	var rows := []
	for i in 24:
		for purse: String in ["free", "ads", "small", "big"]:
			var paid := purse == "big" and i % 2 == 0
			rows.append({"level": 4, "persona": "novice", "player": i, "spender": purse, "spent": 1.0 if paid else 0.0, "result": "won" if paid else "lost"})
	var w: Array = Advice.walls(rows, true)
	_is("only who paid counts as paying: %s" % [w], w.size() == 1 and w[0].slice(1) == [4, 12, 12, 0, 84])
	for r: Dictionary in rows:
		r.result = "won"
	_is("no pay wall where everybody passes", Advice.walls(rows, true).is_empty())
	_choices()
	var example: Object = load("res://example/botcrowd_adapter.gd").new()
	var game: Node = example.start_game()
	example.turn(1, "gap", 200.0)
	_is("the example game can be changed for a run", absf(example.knobs(1)[0].value - 200.0) < 0.1)
	game.free()
	# The tool that tries repairs, on a sudden jump. Once with an adapter that ignores what it is told.
	for adapter: String in ["adapter", "deaf_adapter"]:
		var out: String = Alone.folder(OUT + "/try_" + adapter)
		OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/try.gd", "--", "adapter=res://example/exam/%s.gd" % adapter, "import=no", "n=8", "knob=gap",
			"exam=1023", "fault=jump", "severity=3", "place=4", "level=5", "out=" + out])
		var r: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(out.path_join("try.json")))
		_is("try.gd with %s: %s" % [adapter, r], r.helped == (adapter == "adapter") and r.tries.is_empty() == (adapter != "adapter"))

## Two options, three levels, 16 players. hard: losses on each level with each option.
func _choices() -> void:
	var rows := func(hard: Array, reward: float) -> Array:
		var all := []
		for l in hard.size():
			for i in 16:
				for again in int(hard[l]) + (i % 2):
					all.append({"persona": "novice", "player": i, "level": l, "attempt": again + 1, "result": "lost", "scares": 0})
				all.append({"persona": "novice", "player": i, "level": l, "attempt": 9, "result": "won", "scares": 0}.merged({"reward": reward + 0.1 * (i % 2)} if reward else {}))
		return all
	var kind := func(a: Array, b: Array, pay_a := 0.0, pay_b := 0.0) -> String: return Choice.verdict({"a": rows.call(a, pay_a), "b": rows.call(b, pay_b)}, true).kind
	for test: Array in [["the same game twice", kind.call([1, 1, 1], [1, 1, 1]), "changes_nothing"], ["one is easier everywhere", kind.call([1, 1, 1], [2, 2, 2]), "always_best"],
			["one is easier here, the other there", kind.call([1, 2, 1], [2, 1, 1]), "matters"], ["the harder one pays more", kind.call([1, 1, 1], [2, 2, 2], 1.0, 3.0), "matters"],
			["the harder one pays less", kind.call([1, 1, 1], [2, 2, 2], 3.0, 1.0), "always_best"]]:
		_is("a choice, %s: %s" % [test[0], test[1]], test[1] == test[2])

func _copy(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	var dir := DirAccess.open(from)
	dir.include_hidden = true
	for file in dir.get_files():
		if file != ".gdignore":
			DirAccess.copy_absolute(from.path_join(file), to.path_join(file))
	for folder in dir.get_directories():
		_copy(from.path_join(folder), to.path_join(folder))

func _is(what: String, ok: bool) -> void:
	tried += 1
	if not ok:
		bad += 1
		print("BOTCROWD PROBLEM not true: ", what)
