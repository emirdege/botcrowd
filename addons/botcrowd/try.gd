extends SceneTree
## Tries a repair before anybody changes the game: plays one level with other values and shows before and after.
## The adapter has to name the values in knobs() and set them in turn(). Nothing in the project is changed.
## godot --headless --path GAME --script res://addons/botcrowd/try.gd -- adapter=res://botcrowd_adapter.gd level=5
##   level=5       the level as the report calls it: the first is 1
##   knob=gap      only this value. Otherwise every one that is out of line with the levels before and after
##   goal=easier   or harder, for a level that is too easy
##   n=24          players of each kind   losses=8   seed=1   workers=
##   out=          folder for the results (default: botcrowd_out/try in the project)
## A level that only paying players get past is tried here with players who do not pay.
## Writes try.md and try.json. Values are chosen with one crowd and then checked with another.

const Advice := preload("advice.gd")
const Alone := preload("alone.gd")
const Report := preload("report.gd")
var o := {"adapter": "res://botcrowd_adapter.gd", "level": "", "knob": "", "goal": "easier", "n": "24", "losses": "8", "seed": "1", "out": "res://botcrowd_out/try", "import": ""}
var out := ""
var realtime := false
var by := ""        # "hands", "timing" or "reaction": the level stands out by what it forgives, not by how often the usual players lose. See personas.gd
var rows_: Array = []

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	quit(_run())

func _run() -> int:
	if not FileAccess.file_exists(o.adapter) or int(o.level) < 1 or not o.goal in ["easier", "harder"]:
		printerr("BOTCROWD needs adapter= and level= (the first is 1), and goal= is easier or harder")
		return 1
	var wrong: String = Alone.import(ProjectSettings.globalize_path("res://")) if o.import != "no" else ""
	if wrong != "":
		printerr("BOTCROWD ", wrong)
		return 1
	out = ProjectSettings.globalize_path(o.out)
	realtime = Alone.realtime(o.adapter)
	var l := int(o.level) - 1
	var before := _play("before", "", int(o.seed), true)
	var knobs: Dictionary = Advice.read_knobs(out.path_join("before"))
	if knobs.get(l, []).is_empty():
		printerr("BOTCROWD the adapter names no values for this level. Write knobs() and turn() first, see the top of realtime_adapter.gd")
		return 1
	var start: Array = Advice.against(before, l, 8)
	var way := 1 if o.goal == "easier" else -1
	if realtime and (start.is_empty() or start[0] * way < Advice.JUMP):
		var asked := Advice.demands(rows_.filter(Advice.measured))
		var steps := Advice.clear(Advice.climbs(asked, l, way))      # as in the report
		if steps:
			by = steps[0].kind
			before = asked[by]
			start = [steps[0].d[0] * way, steps[0].d[1] * way]
	if start.is_empty():
		printerr("BOTCROWD not enough players on the level or beside it, see ", out.path_join("before/summary.md"))
		return 1
	var easier: bool = o.goal == "easier"
	var list: Array = Advice.suspects(knobs, l, easier).filter(func(s: Dictionary) -> bool: return o.knob in ["", s.id])
	var known := not list.is_empty()
	if not known:    # nothing is out of line: try each value by up to a half, and say that this is a guess
		for k: Dictionary in knobs[l]:
			if o.knob in ["", k.id]:
				var to: float = Advice.fit(k, float(k.value) * (1.0 + 0.375 * float(k.get("easier", 1)) * (1.0 if easier else -1.0)))
				if to != float(k.value):
					list.append({"id": k.id, "what": k.get("what", k.id), "unit": k.get("unit", ""), "now": float(k.value), "to": to})
	var tries := []
	for s: Dictionary in list:
		var k: Dictionary = knobs[l].filter(func(x: Dictionary) -> bool: return x.id == s.id)[0]
		var seen := [s.now]
		var mine := []
		for part: float in [1.0 / 3.0, 2.0 / 3.0, 1.0, 4.0 / 3.0]:
			var over := _test(before, l, s, Advice.fit(k, lerpf(s.now, s.to, part)), seen, mine)
			if over * start[0] < 0.0:
				break      # past the levels beside it already: going further only overdoes it
		mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(a.value - s.now) < absf(b.value - s.now))
		for i in mine.size():      # one value is not enough and the next is too much: what about the middle?
			if mine[i].over * start[0] < 0.0:
				_test(before, l, s, Advice.fit(k, (mine[i].value + (mine[i - 1].value if i > 0 else s.now)) / 2.0), seen, mine)
				break
		tries += mine
	# The smallest change that is good enough, else the one that comes closest. Few climbers measure each value, so with them it is
	# always the closest: the smallest that looks good enough was often just lucky.
	var good := 0.5 if by == "" else Advice.OCTAVE / 2.0
	var enough := good if by == "" else 0.0
	var best := {}
	for t: Dictionary in tries:
		if absf(t.over) <= enough and (best.is_empty() or absf(best.over) > enough or absf(t.value - t.knob.now) / absf(t.knob.now) < absf(best.value - best.knob.now) / absf(best.knob.now)):
			best = t
		elif best.is_empty() or absf(best.over) > enough and absf(t.over) < absf(best.over):
			best = t
	var result := {"level": int(o.level), "by": by, "known": known, "before": start[0], "tries": tries.map(func(t: Dictionary) -> Dictionary: return {"knob": t.knob.id, "value": t.value, "over": t.over}), "helped": false}
	var text := "# Level %s: what would make it %s?\n\nSimulated players. Difference to the levels beside it, in %s: **%+.1f** before.\n\n| value | from | to | difference now |\n|---|---|---|---|\n" % [o.level, o.goal, "losses for each player" if by == "" else "what it forgives (+1 is only half as %s)" % {"hands": "unsteady", "timing": "slow to decide again", "reaction": "late to see"}[by], start[0]]
	for t: Dictionary in tries:
		text += "| %s | %s | %s %s | %+.1f |\n" % [t.knob.what, Advice.number(t.knob.now), Advice.number(t.value), t.knob.unit, t.over]
	if best:
		# Whoever picks the best of several is lucky too. So the choice has to prove itself with other players.
		var fresh := _play("check_before", "", int(o.seed) + 1000, true)
		var mended := fresh.duplicate()
		mended[l] = _play("check_after", "%s:%d:%s" % [best.knob.id, l, best.value], int(o.seed) + 1000, false).get(l, [])
		var was: Array = Advice.against(fresh, l, 8 if by == "" else 5)
		var after: Array = Advice.against(mended, l, 8 if by == "" else 5)
		if was and after:
			result.merge({"knob": best.knob.id, "from": best.knob.now, "value": best.value, "check_before": was[0], "check_after": after[0]})
			result.helped = absf(was[0]) >= (0.5 if by == "" else good) and absf(after[0]) <= maxf(good, absf(was[0]) * 0.5) and absf(after[0]) < absf(was[0]) * 0.75
			var pair: String = "%+.1f before, %+.1f after" % [was[0], after[0]]
			if result.helped:
				text += "\n**Change %s from %s to %s %s.** Checked with other players: %s.\n" % [best.knob.what, Advice.number(best.knob.now), Advice.number(best.value), best.knob.unit, pair]
				text += "\n%s Play it yourself before you keep it: this says nothing about whether it is still fun.\n" % ("It was out of line with the levels beside it, and changing it helps." if known else "The cause is unclear: no value was out of line with the levels beside it. This one only happened to help.")
			else:
				text += "\n**None of these values is the answer.** The best one, %s %s, did not hold with other players: %s. The cause is unclear. Watch the level: play it, or read the diaries in before/report.html.\n" % [best.knob.what, Advice.number(best.value), pair]
	else:
		text += "\n**Nothing to go by.** The adapter allows no other value here, turn() does not change what knobs() says, or the game hangs with every other value.\n"
	_save("try.md", text)
	_save("try.json", JSON.stringify(result, "\t"))
	print(text)
	Alone.played("try.gd", "other values for level %s" % o.get("level", "?"))
	print("BOTCROWD written to ", out.path_join("try.md"))
	return 0

## Plays the level, with its neighbours if they are needed too, and gives everybody's trouble. See advice.gd
func _play(name_: String, turn: String, seed_: int, beside: bool) -> Dictionary:
	var l := int(o.level) - 1
	var dir := out.path_join(name_)
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/run.gd", "--"]
	for k: String in o:
		if not k in ["level", "knob", "goal", "out", "import", "seed", "from", "to", "turn", "before", "mode"]:
			args.append("%s=%s" % [k, o[k]])
	args += ["import=no", "seed=%d" % seed_, "from=%d" % maxi(0, l - 1 if beside else l), "to=%d" % (l + 2 if beside else l + 1), "turn=" + turn, "out=" + dir]
	if by != "":      # only who measures that
		args = args.filter(func(x: String) -> bool: return not x.begins_with("n="))
		args += ["personas=" + by, "n=8"]
	elif name_ != "before":
		args.append("climb=no")
	else:
		args += ["shaky=yes", "climbers=0"]
	if DirAccess.dir_exists_absolute(dir):
		for file in DirAccess.get_files_at(dir):      # nothing old may pass for a new result
			if file.begins_with("worker_") or file == "knobs.json":
				DirAccess.remove_absolute(dir.path_join(file))
	var ended := OS.execute(OS.get_executable_path(), args)
	var rows: Array = Report._read(dir)
	# A repair after which the game hangs is no repair, and those who hung must not simply be left out.
	rows_ = []
	if ended != 0 or rows.any(func(r: Dictionary) -> bool: return r.has("errors") or r.has("frozen") or realtime and not r.result in ["won", "lost", "measured"]):
		print("BOTCROWD with %s the game hangs, has script errors or did not end. This value does not count" % (turn if turn else "its own values"))
		return {}
	rows_ = rows
	if by != "":
		return Advice.demands(rows.filter(Advice.measured)).get(by, {})
	rows = rows.filter(func(r: Dictionary) -> bool: return not Advice.measured(r))
	# The very unsteady players show how forgiving an easy level is. For all else they are not people.
	return Advice.trouble(rows.filter(func(r: Dictionary) -> bool: return (r.persona == "shaky") == (o.goal == "harder" and realtime)), realtime)

## Plays the level with this value and adds the result to list. Gives the difference to the levels beside it, 0 if there is none.
func _test(before: Dictionary, l: int, s: Dictionary, value: float, seen: Array, list: Array) -> float:
	if value in seen:
		return 0.0
	seen.append(value)
	var now := before.duplicate()
	now[l] = _play(name_of(s.id, value), "%s:%d:%s" % [s.id, l, value], int(o.seed), false).get(l, [])
	var after: Array = Advice.against(now, l, 8 if by == "" else 5)
	if after.is_empty() or not _changed(name_of(s.id, value), l, s.id, value):
		return 0.0
	list.append({"knob": s, "value": value, "over": after[0]})
	return after[0]

func name_of(id: String, value: float) -> String:
	return "%s_%s" % [id, Advice.number(value)]

## Did turn() do anything? Asks the adapter, after the change, what the value is now.
func _changed(name_: String, l: int, id: String, value: float) -> bool:
	for k: Dictionary in Advice.read_knobs(out.path_join(name_)).get(l, []):
		if k.id == id:
			return absf(float(k.value) - value) <= maxf(float(k.get("step", 0.0)) * 0.5, absf(value) * 0.02)
	return false

func _save(name_: String, text: String) -> void:
	var f := FileAccess.open(out.path_join(name_), FileAccess.WRITE)
	f.store_string(text)
	f.close()
