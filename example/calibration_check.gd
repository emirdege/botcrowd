extends SceneTree
## Can calibrate.gd be trusted? Artificial players have a hidden setting, and the tool has to find it.
## This proves the tool, not that the bots are like people.
## godot --headless --path . --script res://example/calibration_check.gd            the short check
##   full=yes   they play the example game: 10, 30 and 200 players, 0, 5 and 15% of all results turned around, some minutes. ladder=12: other levels
##   again=yes  only count again, with the games that were played before

const Calibration := preload("res://addons/botcrowd/calibration.gd")
const Calibrate := preload("res://addons/botcrowd/calibrate.gd")
const Report := preload("res://addons/botcrowd/report.gd")
const Personas := preload("res://addons/botcrowd/personas.gd")
const Alone := preload("res://addons/botcrowd/alone.gd")
const OUT := "res://botcrowd_out/calibration_check"
const FACTORS: Array[float] = [0.5, 0.7, 1.0, 1.4, 2.0]
const PEOPLE := ["novice", "impatient", "expert"]
var bad := 0
var tried := 0

func _initialize() -> void:
	_table()
	_arithmetic()
	if "full=yes" in OS.get_cmdline_user_args():
		_full()
	else:
		_short()
	print("BOTCROWD %d checks, %d wrong" % [tried, bad])
	quit(1 if bad or tried < 20 else 0)   # a script error ends a function early, and that must not look like success

func _table() -> void:
	var t := Calibration.read("Level;started;finished;losses;seconds;country\r\n1;100;90;20;3000;TR\n2;100;x;20;;TR\n3;10;20;5;;TR\n1;50;40;3;;TR\n0;5;5;5;;TR\n4;5;0;0;;TR\n5;5;5;5\n\n6;\"40\";30;-1;;TR\n7;40;30;12;;TR\n8;0;0;15;;TR\n")
	_is("good lines are read", t.levels.keys() == [1, 7] and t.levels[1].seconds == 3000.0 and is_equal_approx(Calibration.rate(t.levels[7]), 30.0 / 42.0))
	for start: String in ["line 3: finished is \"x\"", "line 4: more people finished", "line 5: level 1 is there twice", "line 6: the first level is 1", "line 7: nobody won", "line 8: 4 values instead of 6", "line 10: losses is \"-1\"", "line 12: nobody started it"]:
		_is("said: " + start, t.problems.any(func(p: String) -> bool: return p.begins_with(start)))
	_is("nothing else is said", t.problems.size() == 8)
	_is("a missing column is named", "called \"losses\"" in Calibration.read("level,started,finished\n1,2,2").problems[0])

func _arithmetic() -> void:
	_is("same order is 1", is_equal_approx(Calibration.spearman([1, 2, 3, 9], [2, 4, 6, 7]), 1.0))
	_is("opposite order is -1", is_equal_approx(Calibration.spearman([1, 2, 3, 9], [7, 6, 4, 2]), -1.0))
	_is("ties share their rank", Calibration.ranks([5, 1, 5, 0]) == [3.5, 2.0, 3.5, 1.0])
	_is("a known value with ties", absf(Calibration.spearman([1, 2, 2, 3, 4], [1, 3, 2, 5, 4]) - 0.8720816) < 0.00001)
	_is("all the same cannot be said", is_nan(Calibration.spearman([1, 1, 1], [1, 2, 3])))
	var played := {1: {"weak": [20, 100], "good": [80, 100]}, 2: {"weak": [20, 100], "good": [80, 100]}}
	var all_stay := Calibration.expected({1: {"started": 100, "finished": 100}, 2: {"started": 100, "finished": 100}}, played)
	var half_go := Calibration.expected({1: {"started": 100, "finished": 50}, 2: {"started": 50, "finished": 50}}, played)
	_is("if nobody leaves, equal levels look equal", is_equal_approx(all_stay[1], all_stay[2]))
	_is("if weak players leave, the next level looks easier", half_go[2] > all_stay[2] + 0.05)
	var strained := []
	Calibration.expected({1: {"started": 100, "finished": 10}}, {1: {"good": [90, 100]}}, [], strained)
	_is("more people left than the bots lose: said", strained == [1])
	var three := {1: {"weak": [20, 100], "good": [80, 100]}, 2: {"weak": [20, 100], "good": [80, 100]}, 3: {"weak": [20, 100], "good": [80, 100]}}
	var gap := Calibration.expected({1: {"started": 100, "finished": 100}, 3: {"started": 50, "finished": 50}}, three)
	_is("a missing level costs players too", gap.keys() == [1, 3] and gap[3] > all_stay[2] + 0.05)
	_is("a level that is left out says nothing", Calibration.expected({1: {"started": 100, "finished": 100}, 2: {"started": 100, "finished": 60}, 3: {"started": 60, "finished": 60}}, three, [2]) == Calibration.expected({1: {"started": 100, "finished": 100}, 2: {"started": 100, "finished": 99}, 3: {"started": 60, "finished": 60}}, three, [2]))
	_is("a frozen game is not a loss", Calibration.bots([{"level": 0, "persona": "novice", "attempt": 1, "result": "won"}, {"level": 0, "persona": "novice", "attempt": 1, "result": "frozen in ready"}]) == {1: {"novice": [1, 1]}})
	var few := crowd(_pool(_formula(2.0, 60, 900).filter(func(r: Dictionary) -> bool: return r.level < 9)), 200, 0.0, false, 1)
	_is("nine levels give no new value", Calibration.fit(few, {1.0: Calibration.bots(_formula(1.0, 60, 1)), 2.0: Calibration.bots(_formula(2.0, 60, 1))}).take == 1.0)
	_is("an unknown setting is refused", Personas.wrong_option(Personas.REALTIME, "eror:1.2") != "" and Personas.wrong_option(Personas.REALTIME, "error:1.2") == "")
	_is("scale changes each kind by its own value", is_equal_approx(Personas.tuned(Personas.REALTIME, "expert", "", "error:2").error, 0.14))
	_is("an adapter of an adapter is recognised", Alone.realtime("res://example/ladder_adapter.gd"))

## The players come from a formula here, which takes no time: the chance to win falls with the level and with the factor.
func _short() -> void:
	var bots := {}
	var pools := {}
	for f in FACTORS:
		bots[f] = Calibration.bots(_formula(f, 60, 1))
		pools[f] = _pool(_formula(f, 60, 900))
	for leaving: bool in [false, true]:
		for f: float in [0.5, 1.0, 2.0]:   # one step (0.7, 1.4) is often too small to be told from chance: see full=yes
			var right := 0
			for i in 9:
				var take: float = Calibration.fit(crowd(pools[f], 200, 0.0, leaving, i), bots, i).take
				right += int(take == 1.0) if f == 1.0 else int(take != 1.0 and _steps(take, f) <= 1)
			_is("artificial players, %s, hidden factor %s: the advice is right in %d of 9" % ["leaving" if leaving else "staying", f, right], right >= 8)
	var table := {"levels": crowd(pools[2.0], 20, 0.0, true, 1), "problems": []}
	var text := Calibrate.page(table, bots, "error", true)
	_is("artificial players are called that", "The table is artificial" in text and not "real players" in text)
	_is("few players are said", "Fewer than 30 people started" in text)

func _formula(factor: float, n: int, seed_: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([factor, seed_])
	var rows := []
	for l in 16:
		for i in n:
			var chance := 1.0 / (1.0 + exp(l * 0.3 - 3.5 + 1.5 * log(factor) + [1.0, 0.0, -1.5][i % 3]))
			for t in 8:
				var won := rng.randf() < chance
				rows.append({"level": l, "persona": PEOPLE[i % 3], "player": i, "attempt": t + 1, "result": "won" if won else "lost"})
				if won:
					break
	return rows

## Prints a table: how often the hidden factor was found, was one step off, was missed. One set of levels for each process:
## ladder=11, ladder=12 and so on can run side by side. None of them was used while the tool was written.
func _full() -> void:
	var ladder := 11
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("ladder="):
			ladder = int(arg.trim_prefix("ladder="))
	var rows := {}
	var pools := {}
	if not "again=yes" in OS.get_cmdline_user_args():
		_play(FACTORS.map(func(f: float) -> Array: return [ladder, f, 1, 60]) + FACTORS.map(func(f: float) -> Array: return [ladder, f, 900, 60]))
	for f in FACTORS:
		rows[f] = _rows(ladder, f, 1)
		pools[f] = _pool(_rows(ladder, f, 900))
	for n: int in [20, 60]:
		var bots := {}
		for f in FACTORS:
			bots[f] = Calibration.bots(rows[f].filter(func(r: Dictionary) -> bool: return r.player < n))
		for leaving: bool in [false, true]:
			for noise: float in [0.0, 0.05, 0.15]:
				for people: int in [10, 30, 200]:
					for f in FACTORS:
						var got := [0, 0, 0, 0]
						for i in 5:
							var take: float = Calibration.fit(crowd(pools[f], people, noise, leaving, i), bots, i).take
							got[0 if take == f else (2 if take == 1.0 else (1 if _steps(take, f) == 1 else 3))] += 1
						if n == 60 and people == 200 and noise == 0.0 and f in [1.0, 2.0]:   # steadier hands than today change these levels by less than 3 points
							var right := 0
							for i in 9:
								var take: float = Calibration.fit(crowd(pools[f], people, noise, leaving, i), bots, i).take
								right += int(take == 1.0) if f == 1.0 else int(take != 1.0 and _steps(take, f) <= 1)
							_is("artificial players, ladder %d, %s, hidden factor %s: right in %d of 9" % [ladder, "leaving" if leaving else "staying", f, right], right >= 8)
						print("ARTIFICIAL ladder=%d bots=%d leaving=%s noise=%s people=%d hidden=%s right=%d near=%d kept=%d wrong=%d" % ([ladder, n, leaving, noise, people, f] + got))

func _steps(a: float, b: float) -> int:
	return absi(FACTORS.find(a) - FACTORS.find(b))

## Lets the bots play all these [ladder, factor, seed, n], one game for each, as many at once as half of the CPU cores.
func _play(jobs: Array) -> void:
	var running := []
	for job: Array in jobs:
		while running.size() >= maxi(1, OS.get_processor_count() / 2):
			OS.delay_msec(50)
			running = running.filter(func(pid: int) -> bool: return OS.is_process_running(pid))
		running.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/run.gd", "--",
			"adapter=res://example/ladder_adapter.gd", "import=no", "climb=no", "workers=1", "ladder=%d" % job[0], "scale=error:%s" % job[1], "seed=%d" % job[2], "n=%d" % job[3], "out=" + _folder(job[0], job[1], job[2])]))
	while running.any(func(pid: int) -> bool: return OS.is_process_running(pid)):
		OS.delay_msec(50)

func _folder(ladder: int, factor: float, seed_: int) -> String:
	return OUT.path_join("%d_%s_%d" % [ladder, factor, seed_])

func _rows(ladder: int, factor: float, seed_: int) -> Array:
	var folder := ProjectSettings.globalize_path(_folder(ladder, factor, seed_))
	var rows := Report._read(folder).filter(func(r: Dictionary) -> bool: return r.result != "measured")
	_is("the bots finished with factor %s" % factor, not rows.is_empty() and "BOTCROWD attempts=" in FileAccess.get_file_as_string(folder.path_join("worker_0.log")))
	# The files of the workers come in any order, and the artificial crowd is drawn from this list.
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return [a.level, a.persona, a.player, a.attempt] < [b.level, b.persona, b.player, b.attempt])
	return rows

## {level: {kind of player: [won or not of each try]}}
static func _pool(rows: Array) -> Dictionary:
	var out := {}
	for r: Dictionary in rows:
		out.get_or_add(int(r.level) + 1, {}).get_or_add(r.persona, []).append(r.result == "won")
	return out

## Artificial players in the shape of the real table. leaving: they go for good after losing too often, so that only the
## better ones reach the late levels. noise: this share of all results is turned around.
static func crowd(pool: Dictionary, people: int, noise: float, leaving: bool, seed_: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_, people, noise, leaving])
	var out := {}
	for l: int in pool:
		out[l] = {"level": l, "started": 0, "finished": 0, "losses": 0, "seconds": -1.0}
	for i in people:
		var who: String = PEOPLE[rng.randi() % 3]
		var patience := maxi(1, roundi(Personas.ALL[who].patience * rng.randf_range(0.5, 1.5)))
		for l: int in out:
			out[l].started += 1
			var tries: Array = pool[l][who]
			var losses := 0
			while losses < (patience if leaving else 50):
				if tries[rng.randi() % tries.size()] != (rng.randf() < noise):
					out[l].finished += 1
					break
				losses += 1
			out[l].losses += losses
			if leaving and losses >= patience:
				break
	for l: int in out.keys():
		if out[l].finished + out[l].losses == 0:
			out.erase(l)
	return out

func _is(what: String, ok: bool) -> void:
	tried += 1
	if not ok:
		bad += 1
		print("BOTCROWD PROBLEM not true: ", what)
