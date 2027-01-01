extends SceneTree
## Does a choice in the game matter? Lets the same players take each option and compares how much trouble every level gives them.
## Finds two kinds of false choice: options that change nothing, and an option that is never worse than another.
## The adapter names what players choose in choices() and sets it in choose(). See the end of adapter.gd or realtime_adapter.gd.
## godot --headless --path GAME --script res://addons/botcrowd/choice.gd -- adapter=res://botcrowd_adapter.gd
##   only=hero     only this choice. Default: all that the adapter names, up to six options each
##   n=16          players of each kind on each level   losses=8   seed=1   workers=   from= to=   as in run.gd
##   out=          folder for the results (default: botcrowd_out/choice in the project)
## Writes choice.md and choice.json. Only difficulty is compared, and "reward" if the adapter tells it: in outcome() in real-time games,
## in what commit() returns in the others. An option that looks better, is faster or is more fun has a use that nobody here sees.

const Advice := preload("advice.gd")
const Alone := preload("alone.gd")
const Report := preload("report.gd")
const Personas := preload("personas.gd")
const SAME := 0.1        # a difference this small, in octaves or losses, is none
const CLEAR := 0.15      # an option has to be better by this much over all levels before the other one is called useless
const SURE := 3.0
const TURN := 2.0        # on one level this is enough to say that the other option has its use
var o := {"adapter": "res://botcrowd_adapter.gd", "only": "", "n": "16", "losses": "8", "seed": "1", "out": "res://botcrowd_out/choice", "import": ""}

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	quit(_run())

func _run() -> int:
	if not FileAccess.file_exists(o.adapter):
		printerr("BOTCROWD needs adapter=res://your_adapter.gd")
		return 1
	var wrong: String = Alone.import(ProjectSettings.globalize_path("res://")) if o.import != "no" else ""
	if wrong != "":
		printerr("BOTCROWD ", wrong)
		return 1
	var out: String = Alone.folder(o.out)
	var realtime := Alone.realtime(o.adapter)
	for old: String in ["choice.md", "choice.json"]:      # nothing old may pass for a new answer
		if FileAccess.file_exists(out.path_join(old)):
			DirAccess.remove_absolute(out.path_join(old))
	if _play(out.path_join("ask"), "", true).is_empty():      # a very short run, only to hear what the adapter names
		printerr("BOTCROWD the game does not run, see ", out.path_join("ask/worker_0.log"))
		return 1
	var file := out.path_join("ask/choices.json")
	var choices: Array = JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else []
	choices = choices.filter(func(c: Dictionary) -> bool: return o.only in ["", c.id])
	if choices.is_empty():
		printerr("BOTCROWD the adapter names no choice%s. Write choices() and choose() first" % (" called " + o.only if o.only else ""))
		return 1
	var all := []
	for c: Dictionary in choices:
		var options: Array = c.options.slice(0, 6)
		var runs := {}
		for option: String in options:
			runs[option] = _play(out.path_join(("%s_%s" % [c.id, option]).validate_filename()), "%s:%s" % [c.id, option], false)
		var found := {"kind": "not_measured", "text": "One of the options hangs, has script errors or did not end."} if runs.values().any(func(r: Array) -> bool: return r.is_empty()) else verdict(runs, realtime)
		all.append({"id": c.id, "what": c.get("what", c.id), "options": options, "kind": found.kind, "best": found.get("best", ""), "text": found.text, "pairs": found.get("pairs", [])})
	var text := "# Do the choices matter?\n\nThe same simulated players took each option. A difference counts in losses, or in how unsteady, slow or late a player may be (1 = half as much).\n"
	for c: Dictionary in all:
		text += "\n## %s: %s\n\n%s%s\n" % [str(c.what).left(1).to_upper() + str(c.what).substr(1), ", ".join(c.options), "" if c.kind in ["matters", "unclear", "not_measured"] else "**False choice.** ", c.text]
		if c.pairs:
			text += "\n| | easier over all levels by | easier on levels | harder on levels |\n|---|---|---|---|\n"
			for p: Dictionary in c.pairs:
				text += "| %s instead of %s | %+.2f | %s | %s |\n" % [p.a, p.b, p.over, _levels(p.better), _levels(p.worse)]
	var paid := all.any(func(c: Dictionary) -> bool: return c.pairs.any(func(p: Dictionary) -> bool: return p.has("reward")))
	text += "\nOnly difficulty%s was compared. An option can still be worth it because it %sis faster, looks better or is more fun.\n" % [" and the reward" if paid else "", "" if paid else "pays more, "]
	_save(out.path_join("choice.md"), text)
	_save(out.path_join("choice.json"), JSON.stringify(all, "\t"))
	print(text)
	Alone.played("choice.gd", "%d choices compared by simulated players" % all.size())
	print("BOTCROWD written to ", out.path_join("choice.md"))
	return 0

static func _levels(list: Array) -> String:
	return ", ".join(list.map(func(l: int) -> String: return str(l + 1))) if list else "none"

## runs: {option: rows}. {"kind": "changes_nothing", "always_best", "matters", "unclear", "text", "pairs"}
static func verdict(runs: Dictionary, realtime: bool) -> Dictionary:
	var names: Array = runs.keys()
	if names.size() < 2:
		return {"kind": "unclear", "text": "There is only one option."}
	var pairs := []
	for i in names.size():
		for j in range(i + 1, names.size()):
			pairs.append(compare(names[i], runs[names[i]], names[j], runs[names[j]], realtime))
	if pairs.all(func(p: Dictionary) -> bool: return p.twins):
		return {"kind": "changes_nothing", "pairs": pairs, "text": "Every player had exactly the same game with each option, down to the last number. Either the choice does nothing, or choose() in the adapter does not reach the game: look there first."}
	if pairs.all(func(p: Dictionary) -> bool: return p.same):
		return {"kind": "changes_nothing", "pairs": pairs, "text": "The options play the same: no level is clearly easier or harder with any of them."}
	# a beats b: better over all levels, and on no level is b the better one
	var beaten := {}
	for p: Dictionary in pairs:
		if p.beats != "":
			beaten.get_or_add(p.beats, []).append(p.b if p.beats == p.a else p.a)
	for name_: String in beaten:
		if beaten[name_].size() == names.size() - 1:
			return {"kind": "always_best", "best": name_, "pairs": pairs, "text": "%s is the best choice: easier over all levels, and on no level is another option clearly better. Whoever knows that has no choice left." % name_}
	if beaten:
		var lost := []
		for name_: String in beaten:
			lost += beaten[name_].filter(func(x: String) -> bool: return not x in lost)
		return {"kind": "never_worth_it", "pairs": pairs, "text": "Never worth taking: %s. Another option is easier over all levels and on none clearly worse." % ", ".join(lost)}
	if pairs.any(func(p: Dictionary) -> bool: return p.better and p.worse or p.has("reward")):
		return {"kind": "matters", "pairs": pairs, "text": "The choice matters: which option is better depends on the level, or one pays more and is harder."}
	return {"kind": "unclear", "pairs": pairs, "text": "Not clear with so few players. Try again with a larger n."}

## Positive numbers: a is easier than b. Everybody plays with both, so each player is compared with themselves.
static func compare(a: String, rows_a: Array, b: String, rows_b: Array, realtime: bool) -> Dictionary:
	var out := {"a": a, "b": b, "over": 0.0, "better": [], "worse": [], "twins": _prints(rows_a) == _prints(rows_b), "same": false, "beats": ""}
	var x := _hurt(rows_a, realtime)
	var y := _hurt(rows_b, realtime)
	var strongest := 0.0
	var quiet := true
	var enough := false
	for kind: String in x:
		var levels := {}
		var each := []
		for who: Array in x[kind]:
			if y.get(kind, {}).has(who):
				var d: float = y[kind][who] - x[kind][who]
				levels.get_or_add(who[0], []).append(d)
				each.append(d)
		if each.size() < 5:
			continue
		enough = true
		var whole := _sure(each)
		quiet = quiet and absf(whole[0]) + 2.0 * whole[2] <= SAME
		if absf(whole[1]) >= SURE and absf(whole[0]) > absf(strongest):
			strongest = whole[0]
		for l: int in levels:
			var one := _sure(levels[l])
			if absf(one[0]) >= SAME * 2.0 and absf(one[1]) >= SURE:
				quiet = false
			if absf(one[0]) >= SAME and absf(one[1]) >= TURN:
				var list: Array = out.better if one[0] > 0.0 else out.worse
				if not l in list:
					list.append(l)
	out.better.sort()
	out.worse.sort()
	out.over = strongest
	out.same = out.twins or quiet and enough
	var pay_a := _reward(rows_a)
	var pay_b := _reward(rows_b)
	var more := pay_a.keys().filter(func(who: Array) -> bool: return pay_b.has(who)).map(func(who: Array) -> float: return pay_a[who] - pay_b[who])
	var paid := 0.0
	if more.size() >= 5:
		var m: Array = Advice._mean(more)
		if absf(m[0]) / sqrt(maxf(m[1], 0.0000001)) >= SURE:
			paid = m[0]
			out.reward = paid
			out.same = false
	if strongest >= CLEAR and out.worse.is_empty() and paid >= 0.0:
		out.beats = a
	elif strongest <= -CLEAR and out.better.is_empty() and paid <= 0.0:
		out.beats = b
	return out

## kind of measure -> [level, player] -> how hard it was. In real-time games also what the climbers measured.
static func _hurt(rows: Array, realtime: bool) -> Dictionary:
	var out := {"losses": {}}
	for r: Dictionary in rows:
		if Advice.measured(r):
			out.get_or_add(r.persona, {})[[int(r.level), r.player]] = Personas.CLIMBERS[r.persona].octaves - float(r.octave)
		elif r.persona != "shaky":
			var who := [int(r.level), "%s/%s" % [r.persona, r.player]]
			out.losses[who] = out.losses.get(who, 0.0) + ((float(r.result == "lost") + 0.25 * float(r.get("scares", 0))) if realtime else float(r.losses))
	return out

static func _prints(rows: Array) -> Array:
	var out := rows.map(func(r: Dictionary) -> String: return JSON.stringify(r))
	out.sort()
	return out

## [level, player] -> what the level paid them, on average for each attempt that says so.
static func _reward(rows: Array) -> Dictionary:
	var all := {}
	for r: Dictionary in rows:
		if r.has("reward"):
			all.get_or_add([int(r.level), "%s/%s" % [r.persona, r.player]], []).append(float(r.reward))
	for who: Array in all:
		all[who] = Advice._mean(all[who])[0]
	return all

## [middle, how sure, standard error]
static func _sure(v: Array) -> Array:
	var m: Array = Advice._mean(v)
	var error := sqrt(maxf(m[1], 0.0001))
	return [m[0], m[0] / error, error]

## Everybody's results with this option, or nothing if the game does not work with it.
func _play(dir: String, choose: String, short: bool) -> Array:
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/run.gd", "--"]
	for k: String in o:
		if not k in ["only", "out", "import", "mode", "before", "choose"] and not (short and k in ["n", "to", "losses", "climb"]):
			args.append("%s=%s" % [k, o[k]])
	if short:
		args += ["n=1", "losses=1", "climb=no", "shaky=no", "personas=expert", "to=%d" % (int(o.get("from", "0")) + 1)]
	else:
		args += ["shaky=no", "climb=yes", "climbers=0"]
	args += ["import=no", "choose=" + choose, "out=" + dir]
	if FileAccess.file_exists(dir.path_join("choices.json")):
		DirAccess.remove_absolute(dir.path_join("choices.json"))
	var ended := OS.execute(OS.get_executable_path(), args)
	var rows: Array = Report._read(dir)
	if ended != 0 or rows.any(func(r: Dictionary) -> bool: return r.has("errors") or r.has("frozen") or str(r.get("quit", "")) == "no_end" or r.has("attempt") and not r.result in ["won", "lost"]):
		return []
	return rows

func _save(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()
