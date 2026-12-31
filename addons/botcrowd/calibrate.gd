extends SceneTree
## Do the bots find the same levels hard as real players? Give it a table, one line for each level:
##   level,started,finished,losses        people who started it, people who finished it, all lost tries together
##   1,850,820,95                         the first level is 1. A column called seconds (all play time) may be there too
## godot --headless --path GAME --script res://addons/botcrowd/calibrate.gd -- data=res://levels.csv
##   results=res://botcrowd_out   compare with this run of run.gd. Without it the bots play now
##   fit=error                    also look for a better value of this setting (see personas.gd). Tries each factor of
##   factors=0.5,0.7,1,1.4,2      and says if one of them also does better on levels that it was not chosen with
##   n=20  seed=1  adapter= workers= minutes= losses=   as for run.gd
##   artificial=yes               says everywhere in the result that the table does not come from people
##   out=                         folder for calibration.md (default: botcrowd_out/calibration in the project)
## Nothing is sent anywhere and personas.gd is never changed. The table has no names in it; keep it like that.

const Calibration := preload("calibration.gd")
const Report := preload("report.gd")
const Personas := preload("personas.gd")
const Alone := preload("alone.gd")
var o := {"data": "", "results": "", "fit": "", "factors": "0.5,0.7,1,1.4,2", "out": "res://botcrowd_out/calibration", "adapter": "res://botcrowd_adapter.gd", "n": "20", "seed": "1"}
var stuck := 0

func _initialize() -> void:
	quit(_run())

func _run() -> int:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	if not FileAccess.file_exists(o.adapter):
		if o.adapter != "res://botcrowd_adapter.gd" or not FileAccess.file_exists("res://example/botcrowd_adapter.gd"):
			return _wrong("no adapter at %s. See skills/test/SKILL.md" % o.adapter)
		o.adapter = "res://example/botcrowd_adapter.gd"   # this repo itself
	if o.data == "" or not FileAccess.file_exists(o.data):
		return _wrong("no table. Give data=res://levels.csv with the columns level, started, finished, losses")
	var table := Calibration.read(FileAccess.get_file_as_string(o.data))
	for p: String in table.problems:
		print("BOTCROWD left out, ", p)
	if table.levels.is_empty():
		return _wrong("no line of the table can be used")
	var factors: Array[float] = [1.0]
	if o.fit != "":
		if o.results != "":
			return _wrong("fit= lets the bots play again for every factor, so it cannot use results=")
		var realtime := Alone.realtime(o.adapter)
		var said := Personas.wrong_option(Personas.REALTIME if realtime else Personas.ALL, o.fit + ":1")
		if said:
			return _wrong(said)
		for f: String in o.factors.split(",", false):
			if not f.is_valid_float() or float(f) <= 0.0:
				return _wrong("factors= needs numbers above 0")
			if not float(f) in factors:
				factors.append(float(f))
	var tries := {}
	if o.results != "":
		tries[1.0] = _bots(o.results)
	else:
		var said := Alone.import(ProjectSettings.globalize_path("res://"))
		if said:
			return _wrong(said)
		for f in factors:
			tries[f] = _play(f)
	if tries.values().any(func(t: Dictionary) -> bool: return t.is_empty()):
		return _wrong("the bots have no results. Try run.gd first")
	if stuck > 0:
		table.problems.append("%d tries of the bots got stuck. Repair that first, see summary.md of the run" % stuck)
	var text := page(table, tries, o.fit, o.get("artificial", "") == "yes")
	var out := Alone.folder(o.out)
	Report._save(out.path_join("calibration.md"), text)
	print(text)
	print("BOTCROWD written to ", out.path_join("calibration.md"))
	return 0

func _wrong(what: String) -> int:
	printerr("BOTCROWD ", what)
	return 1

func _play(factor: float) -> Dictionary:
	var out: String = o.out.path_join("factor_%s" % factor)
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/run.gd", "--", "import=no", "shaky=no", "out=" + out]
	for k: String in ["adapter", "n", "seed", "workers", "minutes", "losses"]:
		if o.has(k):
			args.append("%s=%s" % [k, o[k]])
	if factor != 1.0:
		args.append("scale=%s:%s" % [o.fit, factor])
	var said := []
	if OS.execute(OS.get_executable_path(), args, said, true) != 0:
		printerr("".join(said).right(2000))
		return {}
	return _bots(out)

func _bots(folder: String) -> Dictionary:
	var rows := Report._read(ProjectSettings.globalize_path(folder))
	stuck += rows.filter(Calibration.stuck).size()
	return Calibration.bots(rows)

## The whole answer as text.
static func page(table: Dictionary, played: Dictionary, fit: String, artificial: bool) -> String:
	var tries := {}
	var strained := []
	for f: float in played:
		tries[f] = Calibration.expected(table.levels, played[f], [], strained if f == 1.0 else [])
	var bots: Dictionary = tries[1.0]
	var real := {}
	for l: int in bots:
		real[l] = Calibration.rate(table.levels[l])
	var levels := real.keys()
	levels.sort()
	var a := levels.map(func(l: int) -> float: return real[l])
	var b := levels.map(func(l: int) -> float: return bots[l])
	var who := "artificial players" if artificial else "real players"
	var t: Array[String] = ["# Bots and " + who, ""]
	if artificial:
		t += ["**The table is artificial. This says something about the tool and nothing about people.**", ""]
	t += ["%d levels compared by the share of tries that were won." % levels.size()]
	for p: String in table.problems:
		t.append("- Left out, " + p)
	var missing: Array = table.levels.keys().filter(func(l: int) -> bool: return not real.has(l))
	if missing:
		t.append("- The bots did not play level %s" % ", ".join(missing.map(str)))
	var few := levels.filter(func(l: int) -> bool: return table.levels[l].started < Calibration.FEW_PLAYERS)
	if few:
		t.append("- Fewer than %d people started level %s. Those numbers are mostly luck." % [Calibration.FEW_PLAYERS, ", ".join(few.map(str))])
	if strained:
		t.append("- On level %s more people left than the bots lose at all. People leave for other reasons too, so the numbers from there on are less certain." % ", ".join(strained.map(str)))
	t += ["", "## Same order of difficulty?", ""]
	var r := Calibration.spearman(a, b)
	var range_: Array = Calibration.interval(levels.size(), func(pick: Array) -> float: return Calibration.spearman(Calibration._picked(a, pick), Calibration._picked(b, pick)))
	if is_nan(r):
		t.append("Cannot be said: on one side all levels are equally hard.")
	elif levels.size() < Calibration.FEW_LEVELS:
		t.append("Rank correlation %.2f, but fewer than %d levels do not allow an answer." % [r, Calibration.FEW_LEVELS])
	else:
		t.append("Rank correlation (Spearman) **%.2f**, 95%% interval %.2f to %.2f. 1 is the same order, 0 is no connection, -1 is the opposite order." % [r, range_[0], range_[1]])
		if is_nan(range_[0]) or range_[0] <= 0.0:
			t.append("The interval reaches 0: this table does not show that the bots know which levels are hard.")
	if levels.size() > 1:
		var x := Calibration.ranks(a)
		var y := Calibration.ranks(b)
		var order := range(levels.size())
		order.sort_custom(func(i: int, j: int) -> bool: return absf(x[i] - y[i]) > absf(x[j] - y[j]) or (absf(x[i] - y[i]) == absf(x[j] - y[j]) and i < j))
		t += ["", "## Where the bots are most wrong", "", "Place 1 is the hardest level. The share of the bots is what they would leave in your table if as many of them gave up on each level.", "", "| level | tries won, %s | place | tries won, bots | place | the bots find it |" % who, "|---|---|---|---|---|---|"]
		for i: int in order.slice(0, 5):
			t.append("| %d | %.0f%% | %.1f | %.0f%% | %.1f | %s |" % [levels[i], a[i] * 100.0, x[i], b[i] * 100.0, y[i], "too easy" if y[i] > x[i] else ("too hard" if y[i] < x[i] else "right")])
	if fit != "":
		t += ["", "## A better value for %s?" % fit, ""]
		t += _fit(Calibration.fit(table.levels, played), tries, fit)
	var most := 0
	var last := 0
	for l: int in levels:
		most = maxi(most, table.levels[l].started)
		last = table.levels[l].started
	t += ["", "## Read this with it", "",
		"- **Who is still there.** Level %d was started by %d people, the busiest level by %d. Whoever leaves early is missing later, so late levels look easier in the table than they are for everybody. The bots are thinned out in the same way before they are compared. That assumes that a loss makes every kind of player leave equally often, which nobody has measured." % [levels[-1] if levels else 0, last, most],
		"- Each level counts the same, and the three kinds of bots are mixed in equal parts. The real mix is not known.",
		"- The interval only covers which levels happen to be in the table, not who your players were.",
		"- Two settings can explain the same table. A better value for one of them does not prove that people are like that."]
	return "\n".join(t) + "\n"

static func _fit(f: Dictionary, tries: Dictionary, name_: String) -> Array[String]:
	var t: Array[String] = []
	if f.levels < Calibration.FEW_LEVELS:
		return ["Needs at least %d levels." % Calibration.FEW_LEVELS] as Array[String]
	t.append("Tried with factors %s. On levels that a factor was not chosen with, the bots are off by %.1f points with the values of today and by %.1f points with a chosen factor. 95%% interval of the gain: %.1f to %.1f points." % [", ".join(_sorted(tries.keys()).map(str)), f.old * 100.0, f.new * 100.0, f.gain[0] * 100.0, f.gain[1] * 100.0])
	if f.take == 1.0:
		t.append("**Keep the values of today.** No other factor is better by more than chance and by at least %.0f points." % (Calibration.LEAST_GAIN * 100.0))
	else:
		t.append("**Try `scale=%s:%s` with run.gd.**" % [name_, f.take])
		if f.best in [tries.keys().min(), tries.keys().max()]:
			t.append("It is the last factor on that side. A more extreme one may fit better: try more with factors=.")
	var alike := Calibration.alike(f)
	if alike.size() > 1:
		t.append("This table cannot tell these factors apart: %s." % ", ".join(alike.map(str)))
	return t

static func _sorted(list: Array) -> Array:
	list.sort()
	return list
