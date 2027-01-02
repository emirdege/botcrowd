extends SceneTree
## After a change in the game: did it break something? Plays the tests of this game again and compares them with the last good state.
## No AI and no network, one command, always the same.
##
## Once, when the adapters work (this also plays the good state):
##   godot --headless --path GAME --script res://addons/botcrowd/again.gd -- "tests=goals.gd adapter=res://botcrowd_goals.gd; run.gd adapter=res://botcrowd_adapter.gd; survive.gd"
## After every change:
##   godot --headless --path GAME --script res://addons/botcrowd/again.gd
## When you wanted what has changed, the last results become the good state, without playing again:
##   godot --headless --path GAME --script res://addons/botcrowd/again.gd -- accept=yes
## Does it notice a mistake? One try in a copy, the game itself stays as it is. Name a file, a text that stands there once, and the text instead of it:
##   godot --headless --path GAME --script res://addons/botcrowd/again.gd -- try=botcrowd_try.json
##   [{"file": "data/shop.json", "old": "\"price\": 40", "new": "\"price\": 400"}]      a file, because every command line treats quotes in its own way
##
## How many players fit: leave n= out. The first time it measures how slow this game is, and writes the number into the list. minutes=1.5 is
## about how long the run after each change may take on this computer.
##
## The tests stand in res://botcrowd_tests.txt, one in each line. A test of your own may stand there too: any script of the game that
## extends SceneTree, for example res://tests/save.gd. It has failed when it ends with another code than 0.
## WORSE is a problem that was not there before. CHANGED is different, and only you know whether you wanted that.
## NOT TESTED is new in the game (a level, a product, a rule), and the adapters do not reach it. It stays on the list until they do.
## Ends with 0 when nothing got worse, 1 when something did, 2 when a test could not be played, 3 when only something new is not tested.

const Alone := preload("alone.gd")
const Report := preload("report.gd")
const Covers := preload("covers.gd")
const LIST := "res://botcrowd_tests.txt"
const FEWER := 0.25       # so much smaller a share of the players gets to a level
const TIMES := 1.6        # so many times the work for a stretch of levels, or money in the hand
const STRETCH := 5        # levels
const FEW := 4            # players of each kind. With less the comparison of the levels is only noise
const MANY := 8

var worse: Array[String] = []
var changed: Array[String] = []
var missing: Array[String] = []

func _initialize() -> void:
	quit(_go())

func _go() -> int:
	var o := {"tests": "", "accept": "", "try": "", "minutes": "1.5"}
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() < 2 or not o.has(kv[0]):
			printerr("BOTCROWD unknown option ", arg)
			return 2
		o[kv[0]] = kv[1]
	var base := Alone.folder("res://botcrowd_out/again")
	var good := base.path_join("good")
	var now := base.path_join("now")
	if o.accept == "yes":
		if not FileAccess.file_exists(now.path_join("tests.txt")):
			printerr("BOTCROWD there are no finished results to accept. Play the tests first")
			return 2
		Alone.clear(good)
		DirAccess.rename_absolute(now, good)
		print("BOTCROWD the last results are the good state now")
		return 0
	if o.try != "":
		return _try(o.try, base, good)
	if o.tests != "":
		_list(Array(o.tests.split(";", false)).map(func(t: String) -> String: return t.strip_edges()))
		Alone.clear(good)
	var tests := Array(FileAccess.get_file_as_string(LIST).split("\n", false)).map(func(t: String) -> String: return t.strip_edges()).filter(func(t: String) -> bool: return t != "" and not t.begins_with("#"))
	if tests.is_empty():
		printerr("BOTCROWD no tests in %s. Name them once with tests=, see the top of again.gd" % LIST)
		return 2
	var first := not FileAccess.file_exists(good.path_join("tests.txt"))
	if not first and FileAccess.get_file_as_string(good.path_join("tests.txt")) != "\n".join(tests):
		printerr("BOTCROWD the tests are not those of the good state. Go back to the good state of the game and begin again with tests=")
		return 2
	Alone.clear(now)
	DirAccess.make_dir_recursive_absolute(now)
	var t0 := Time.get_ticks_msec()
	var wrong := Alone.import(ProjectSettings.globalize_path("res://"))      # a change may have brought new classes and pictures
	if wrong != "":
		missing.append(wrong.left(600))
	# All at the same time: each has a folder of its own.
	var threads: Array[Thread] = []
	for i in tests.size():
		threads.append(Thread.new())
		threads[i].start(_sized.bind(tests[i], now.path_join(str(i)), float(o.minutes)) if first else _play.bind(tests[i], now.path_join(str(i))))
	var codes := threads.map(func(t: Thread) -> Variant: return t.wait_to_finish())
	if first:
		tests = codes.map(func(c: Array) -> String: return c[1])      # from now on always with so many players
		codes = codes.map(func(c: Array) -> int: return c[0])
		_list(tests)
	for i in tests.size():
		_compare(tests[i], now.path_join(str(i)), good.path_join(str(i)), first, codes[i])
	var done := FileAccess.open(now.path_join("tests.txt"), FileAccess.WRITE)
	done.store_string("\n".join(tests))
	done.close()
	# Is everything new in the game played at all?
	var things := Covers.things()
	var open := []
	if not first:
		var known: Variant = JSON.parse_string(FileAccess.get_file_as_string(good.path_join("things.json"))) if FileAccess.file_exists(good.path_join("things.json")) else null
		if known is Dictionary:
			var adapters := []
			for t: String in tests:
				for w in t.split(" "):
					if w.begins_with("adapter="):
						adapters.append(w.trim_prefix("adapter="))
			open = Covers.missing(things, known, Covers.met(tests, now, good), adapters)
		else:
			open = [{"what": "anything new", "why": "the good state is from an older botcrowd. Begin again with tests= from a good state", "table": "", "names": []}]
	var list := FileAccess.open(now.path_join("things.json"), FileAccess.WRITE)
	list.store_string(JSON.stringify(Covers.without(things, open)))
	list.close()
	for t in missing:
		print("BOTCROWD NOT PLAYED  ", t)
	if first:
		if missing:
			print("BOTCROWD this cannot be the good state yet. Repair what was not played and begin again with tests=")
			return 2
		DirAccess.rename_absolute(now, good)
		print("BOTCROWD %d tests kept as the good state in %d seconds. After a change run the same command without tests=" % [tests.size(), (Time.get_ticks_msec() - t0) / 1000])
		return 0
	for t in worse:
		print("BOTCROWD WORSE    ", t)
	for t in changed:
		print("BOTCROWD CHANGED  ", t)
	for x: Dictionary in open:
		print("BOTCROWD NOT TESTED  new: %s: %s" % [x.what, x.why])
	print("BOTCROWD %s. %d tests in %d seconds.%s" % [("%d things got worse" % worse.size() if worse else "the old parts are as they were" if open else "nothing got worse that these tests can see") + (", and %d new things were NOT tested: the adapter has to learn them" % open.size() if open else ""), tests.size(), (Time.get_ticks_msec() - t0) / 1000,
		" If you wanted this: accept=yes" if worse or changed else ""])
	Alone.played("again.gd", "%d tests after a change, %d worse, %d changed, %d not played, %d new things not tested" % [tests.size(), worse.size(), changed.size(), missing.size(), open.size()])
	return 2 if missing else 1 if worse else 3 if open else 0

func _list(tests: Array) -> void:
	var f := FileAccess.open(LIST, FileAccess.WRITE)
	f.store_string("\n".join(tests) + "\n")
	f.close()

## The first time: finds out how many players fit into the time, and plays with them. Gives back how it ended and the line with the number in it.
func _sized(test: String, out: String, minutes: float) -> Array:
	var words := Array(test.split(" ", false))
	if not words[0] in ["goals.gd", "run.gd"] or words.any(func(w: String) -> bool: return w.begins_with("n=")):
		return [_play(test, out), test]
	if words[0] == "goals.gd":
		# It measures by itself. Later the number is fixed, so the clock may no longer change it.
		var code := _play(test, out, ["minutes=%s" % minutes])
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(out.path_join("goals.json"))) if FileAccess.file_exists(out.path_join("goals.json")) else null
		var slow: Array = read.get("slow", []) if read is Dictionary else []
		return [code, "%s n=%d minutes=%d" % [test, int(slow[0]) if slow else MANY, ceili(minutes * 4.0)]]
	var t0 := Time.get_ticks_msec()
	var probe := out + "_probe"
	_play(test, probe, ["n=2"])
	Alone.clear(probe)
	DirAccess.remove_absolute(probe)
	var n := clampi(int(2.0 * minutes * 60000.0 / maxf(1.0, Time.get_ticks_msec() - t0)), FEW, MANY)
	return [_play("%s n=%d" % [test, n], out), "%s n=%d" % [test, n]]

## One mistake on purpose, in a copy: does the command notice it? The copy is taken away again.
func _try(what: String, base: String, good: String) -> int:
	if not FileAccess.file_exists(good.path_join("tests.txt")):
		printerr("BOTCROWD play the good state first, with tests=")
		return 2
	var from := ProjectSettings.globalize_path("res://")
	var to := base.path_join("try")
	_gone(to)
	_copy(from, to, ["botcrowd_out", ".git", ".godot"])
	_copy(from.path_join(".godot"), to.path_join(".godot"), [])      # saves importing everything again
	_copy(good, to.path_join("botcrowd_out/again/good"), [])
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(what))
	var parts: Array = read if read is Array and not read.is_empty() else [{}]
	for p: Variant in parts:
		var whole: bool = p is Dictionary and p.has_all(["file", "old", "new"]) and str(p.old) != ""
		var file := to.path_join(str(p.file).trim_prefix("res://")) if whole else ""
		var text := FileAccess.get_file_as_string(file).replace("\r\n", "\n") if whole else ""
		if not whole or text.count(str(p.old)) != 1:
			printerr("BOTCROWD try= wants a file with [{\"file\": ..., \"old\": ..., \"new\": ...}], and the old text has to stand there exactly once. Here: %s" % ["%s, %d times" % [p.file, text.count(str(p.old))] if whole else what])
			_gone(to)
			return 2
		var f := FileAccess.open(file, FileAccess.WRITE)
		f.store_string(text.replace(str(p.old), str(p.new)))
		f.close()
	var said := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", to, "--script", "res://addons/botcrowd/again.gd"], said, true)
	for line in "".join(said).replace("\r", "").split("\n"):
		if line.begins_with("BOTCROWD "):
			print(line.trim_prefix("BOTCROWD ").left(400))
	_gone(to)
	print("BOTCROWD the try: %s. The game itself was not changed" % ["the command did not notice it", "the command noticed it", "a test could not be played with it, which also shows", "the command did not notice it, it only saw that something new is not tested"][clampi(code, 0, 3)])
	return 0 if code in [1, 2] else 1

func _gone(copy: String) -> void:
	Alone.clear(copy.path_join(".godot"))      # hidden on Linux and macOS, so clear() does not see it
	Alone.clear(copy)

func _copy(from: String, to: String, without: Array) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for file in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(file), to.path_join(file))
	for folder in DirAccess.get_directories_at(from):
		if not folder in without:
			_copy(from.path_join(folder), to.path_join(folder), without)

## Plays one line of the list. Its words go to out/said.txt, its results to out.
func _play(test: String, out: String, more: PackedStringArray = []) -> int:
	DirAccess.make_dir_recursive_absolute(out)
	var words := test.split(" ", false)
	var tool := words[0]
	var args := words.slice(1)
	if tool in ["goals.gd", "run.gd"]:
		args.append("out=" + out)
		if tool == "goals.gd":
			args.append("repairs=no")      # which value would help is a question for later
		else:
			args.append("import=no")       # done once for all. A second import beside the other tests made one of them fall over
	args.append_array(more)
	var script := tool if tool.begins_with("res://") else "res://addons/botcrowd/" + tool
	var ran := Alone.run(script, out.path_join("said.txt"), args, ["--headless"], 900.0)
	if ran[0] != 0 and str(ran[1]).strip_edges() == "":      # not one word: Godot itself fell over while it started, the test never began
		print("BOTCROWD Godot did not start for %s (code %d), once more" % [tool, ran[0]])
		ran = Alone.run(script, out.path_join("said.txt"), args, ["--headless"], 900.0)
	return ran[0]

func _compare(test: String, now: String, good: String, first: bool, code: int) -> void:
	var tool := test.get_slice(" ", 0)
	var said := FileAccess.get_file_as_string(now.path_join("said.txt"))
	match tool:
		"goals.gd":
			var a: Variant = JSON.parse_string(FileAccess.get_file_as_string(now.path_join("goals.json"))) if FileAccess.file_exists(now.path_join("goals.json")) else null
			if not a is Dictionary:
				missing.append(test + _why(said))
			elif not first:
				_money(test, a, JSON.parse_string(FileAccess.get_file_as_string(good.path_join("goals.json"))), now)
		"run.gd":
			if not FileAccess.file_exists(now.path_join("findings.json")):
				missing.append(test + _why(said))
			elif not first:
				_levels(now, good)
		"survive.gd":
			if not "BOTCROWD all parts passed" in said and _problems(said).is_empty():
				missing.append(test + _why(said))
			elif not first:
				var old := _problems(FileAccess.get_file_as_string(good.path_join("said.txt")))
				var had := old.map(_shape)
				for p: String in _problems(said):
					if not _shape(p) in had:
						worse.append("survive.gd: " + p)
		_:
			if code != 0:
				var text := "%s ended with %d%s" % [test, code, _why(said)]
				if first:
					missing.append(text)
				else:
					worse.append(text)

func _why(said: String) -> String:
	for line in said.split("\n"):
		if "ERROR" in line or "BOTCROWD needs" in line or "stopped" in line:
			return ": " + line.strip_edges().left(240)
	return ""

func _problems(said: String) -> Array:
	var out := []
	for line in said.split("\n"):
		for word: String in ["PROBLEM ", "CRASH ", "WARNING "]:
			if line.begins_with("BOTCROWD") and word in line:
				out.append(line.trim_prefix("BOTCROWD").strip_edges().left(300))
				break
	return out

## The same problem with other numbers is the same problem.
func _shape(text: String) -> String:
	return RegEx.create_from_string("[0-9.]+").sub(text, "#", true)

const MEANS := {"loop": "money comes from nothing", "again": "a reward can be had again", "skipped": "a level can be skipped", "piles": "money piles up", "short": "money is short", "wall": "only those who pay get on", "useless": "a product helps nobody", "lost": "lost when the game is closed and opened again"}

func _money(test: String, now: Dictionary, was: Dictionary, out: String) -> void:
	var key := func(f: Dictionary) -> String: return "%s/%s" % [f.kind, f.where]
	var old: Array = was.findings.map(key)
	var fresh: Array = now.findings.filter(func(f: Dictionary) -> bool: return not key.call(f) in old and not (f.kind == "useless" and f.where in was.get("unchecked", [])))
	var drop := _drop(now, was)
	# A finding about many players has to show with others too, or it was this one group.
	var other := {}
	if drop != "" or fresh.any(func(f: Dictionary) -> bool: return f.kind in ["piles", "short", "wall", "useless"]):
		other = _others(test, out)
	for f: Dictionary in fresh:
		var text := "goals.gd: %s: %s (%d of %d players)" % [MEANS.get(f.kind, f.kind), f.where, f.bots, f.of]
		if f.kind in ["piles", "short", "wall", "useless"] and not other.get("findings", []).map(key).has(key.call(f)):
			changed.append(text + ". Other players did not meet it")
		else:
			worse.append(text + _steps(f))
	if drop != "":
		if other.is_empty() or _drop(other, was) != "":
			worse.append("goals.gd: " + drop)
		else:
			changed.append("goals.gd: %s. Other players did not meet it" % drop)
	# A reward that many had and nobody gets any more, neither these players nor others.
	var all_gone: Array = was.get("claims", {}).keys().filter(func(id: String) -> bool: return was.claims[id] >= FEWER * was.lives and not now.get("claims", {}).has(id))
	if all_gone and now.has("claims"):
		if other.is_empty():
			other = _others(test, out)
		all_gone = all_gone.filter(func(id: String) -> bool: return not other.get("claims", {}).has(id))
		if all_gone:
			worse.append("goals.gd: nobody gets this any more: %s (before: %d of %d players)" % [", ".join(all_gone.slice(0, 6)) + (" and %d more" % (all_gone.size() - 6) if all_gone.size() > 6 else ""), was.claims[all_gone[0]], was.lives])
	var each := [1.0, ""]
	for k: String in was.get("pays", {}):
		if not now.get("pays", {}).has(k) or mini(was.pays[k][1], now.pays[k][1]) < 10:
			continue
		var x: float = now.pays[k][0] / now.pays[k][1]
		var y: float = was.pays[k][0] / was.pays[k][1]
		if maxf(x / y, y / x) > each[0]:
			each = [maxf(x / y, y / x), "%s brings %s %s each time in the %s half of the game, before %s" % [k.get_slice(" ", 2), String.num(x, 0), k.get_slice(" ", 1), "second" if k.begins_with("late") else "first", String.num(y, 0)]]
	if each[0] >= TIMES:
		changed.append("goals.gd: " + each[1])
	var far := [1.0, ""]
	var rich := {}
	var a := _by_level(now)
	var b := _by_level(was)
	var names: Array = was.order.map(func(x: Variant) -> String: return str(x)).filter(func(x: String) -> bool: return a.has(x) and b.has(x))
	for i in names.size():
		var x: Dictionary = a[names[i]]
		var y: Dictionary = b[names[i]]
		if i >= STRETCH:
			var from: String = names[i - STRETCH]
			var n: float = maxf(1.0, x.effort - a[from].effort) / maxf(1.0, y.effort - b[from].effort)
			if maxf(n, 1.0 / n) > maxf(far[0], 1.0 / far[0]):
				far = [n, "from %s to %s: %d rounds before, %d now" % [from, names[i], y.effort - b[from].effort, x.effort - a[from].effort]]
		for c: String in x.purse:
			var n: float = (x.purse[c] + 1.0) / (y.purse.get(c, 0.0) + 1.0)
			var most: Array = rich.get(c, [1.0, ""])
			if i >= 3 and absf(x.purse[c] - y.purse.get(c, 0.0)) >= 10.0 and maxf(n, 1.0 / n) > maxf(most[0], 1.0 / most[0]):
				rich[c] = [n, "%s in the hand at %s: %s before, %s now" % [c, names[i], String.num(y.purse.get(c, 0.0), 0), String.num(x.purse[c], 0)]]
	if maxf(far[0], 1.0 / far[0]) >= TIMES:
		changed.append("goals.gd: the way " + far[1])
	for c: String in rich:
		if maxf(rich[c][0], 1.0 / rich[c][0]) >= TIMES:
			changed.append("goals.gd: " + rich[c][1])
	for f: Dictionary in was.findings:
		if not key.call(f) in now.findings.map(key):
			changed.append("goals.gd: gone: %s: %s" % [MEANS.get(f.kind, f.kind), f.where])

func _others(test: String, out: String) -> Dictionary:
	_play(test, out.path_join("others"), ["seed=7001"])
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(out.path_join("others/goals.json")))
	return read if read is Dictionary else {}

func _steps(f: Dictionary) -> String:
	return ". The way: " + " > ".join(f.steps.slice(-6)) if f.get("steps", []) else ""

func _by_level(r: Dictionary) -> Dictionary:
	var out := {}
	for p: Dictionary in r.get("pace", []):
		out[p.level] = p
	return out

## The first level that clearly fewer players get to, "" if there is none.
func _drop(now: Dictionary, was: Dictionary) -> String:
	var a := _by_level(now)
	for p: Dictionary in was.get("pace", []):
		var share: float = a[p.level].share if a.has(p.level) else 0.0 if str(p.level) in now.order.map(func(x: Variant) -> String: return str(x)) else 1.0
		if p.share - share >= FEWER:
			return "%d%% of the players got through %s before, %d%% now" % [roundi(p.share * 100), p.level, roundi(share * 100)]
	return ""

## Levels: a new finding counts where the play itself has changed as well. Otherwise it was close before, and only tipped over.
func _levels(now: String, good: String) -> void:
	var moved := Report.changed(now, good)
	var a: Variant = JSON.parse_string(FileAccess.get_file_as_string(now.path_join("findings.json")))
	var b: Variant = JSON.parse_string(FileAccess.get_file_as_string(good.path_join("findings.json")))
	var key := func(f: Dictionary) -> String: return "%s %d" % [f.kind, f.level]
	var old: Array = b.map(key)
	var told := {}
	for f: Dictionary in a:
		if f.kind in ["change", "why", "left", "one_spot", "unconfirmed"] or key.call(f) in old:
			continue
		var near: bool = [-1, 0, 1].any(func(d: int) -> bool: return moved.has(int(f.level) + d)) or f.level == 0
		(worse if near or f.kind in ["nobody_finishes", "incomplete"] else changed).append("run.gd: " + str(f.text).left(300))
		told[int(f.level)] = true
	for l: int in moved:
		if not told.has(l):
			changed.append("run.gd: " + moved[l].left(300))
