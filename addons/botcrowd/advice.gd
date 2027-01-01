extends RefCounted
## Finds levels that stand out from their neighbours, and says which value of the game to change, by how much and why.
## Everything here compares levels with each other. Whether a level SHOULD be harder than its neighbours only its maker knows.

const Personas := preload("personas.gd")
const SURE := 3.0          # so many standard errors apart. Many levels are looked at, so 2 would find something in every game
const JUMP := 1.0          # losses for each player more than the levels around it
const OCTAVE := 0.4        # a neighbour this far from the level behind it is itself out of line: it forgives only three quarters. 1 would be only half
## How much less a level has to forgive before it is called a jump, or more to be far too easy, in octaves. In healthy games the time between
## two decisions hardly differs from level to level, but how late a player may see something does, because of how each level is laid out.
const LIMITS := {"hands": 0.4, "timing": 0.3, "reaction": 0.6}
const FEW := 2             # so many climbers of each kind measure every level. The others come only where the first ones see a difference
const HAIR := 0.001        # 2.3 - 2.0 is a hair less than 0.3 for a computer, and must still reach that limit
const DOUBT := 0.75        # a difference of this share of LIMITS is enough for that
const PEOPLE := 12         # with fewer players on a level nothing is said about it
const MEASURES := {"hands": "unsteadiness", "timing": "time between two decisions", "reaction": "delay in seeing what happens"}
const GAP := 0.05          # the pay wall: the real difference is at least this large, with 95% certainty

## level -> [one number for each player: how much trouble the level gave them]
## A loss counts 1. In real-time games a danger that was seen and escaped counts a quarter, so that easy levels differ too.
static func trouble(rows: Array, realtime: bool) -> Dictionary:
	var by := {}
	for r: Dictionary in rows:
		if r.get("result", "") in ["stuck"] or str(r.get("result", "")).begins_with("frozen"):
			continue
		var who := "%s/%s/%s" % [r.persona, r.get("spender", ""), r.player]
		var one: Dictionary = by.get_or_add(int(r.level), {})
		var add := (float(r.result == "lost") + 0.25 * float(r.get("scares", 0))) if realtime else float(r.losses)
		one[who] = float(one.get(who, 0.0)) + add
	var out := {}
	for l: int in by:
		out[l] = by[l].values()
	return out

## Is this what a climber measured, and not an attempt of a player? An adapter may use any name in outcome(), so both must fit.
static func measured(r: Dictionary) -> bool:
	return str(r.get("result", "")) == "measured" and Personas.CLIMBERS.has(r.persona)

## Nothing can be learned from a climber whose game hung or had a script error. The report names those as problems.
static func _sound(climbers: Array) -> Array:
	return climbers.filter(func(r: Dictionary) -> bool: return not r.has("errors") and not r.has("frozen"))

## Where more climbers were sent to look again, only what they found counts. The first ones chose the place because it looked odd by
## chance or not, so counting them once more would let the same chance confirm itself.
## What the climbers found: {"hands": {level: [one number for each climber]}, "timing": ...}. More means that the level forgives less.
static func demands(climbers: Array) -> Dictionary:
	var out := {}
	var again := {}
	for r: Dictionary in climbers:
		if r.get("again", false):
			again["%s %d" % [r.persona, r.level]] = true
	for r: Dictionary in _sound(climbers):
		if again.has("%s %d" % [r.persona, r.level]) and not r.get("again", false):
			continue
		out.get_or_add(r.persona, {}).get_or_add(int(r.level), []).append(Personas.CLIMBERS[r.persona].octaves - float(r.octave))
	return out

## Did any climber finish the level at all?
static func passable(climbers: Array, l: int) -> bool:
	return _sound(climbers).any(func(r: Dictionary) -> bool: return int(r.level) == l and r.won)

## Those of climbs() that are large and sure enough to call the level a jump, or far too easy with way=-1.
static func clear(steps: Array) -> Array:
	return steps.filter(func(c: Dictionary) -> bool: return c.people >= 5 and c.d[0] >= LIMITS[c.kind] - HAIR and c.d[1] >= SURE and c.alone >= LIMITS[c.kind] / 2.0 - HAIR)

## Which levels are worth measuring by more climbers, after the first FEW of each kind? {kind: [levels]}. A level that stands out at
## all, up or down, or where the usual players lose more, with all levels it is compared with, by every kind of
## climber that sees it: the largest difference is often only the noise of unsteady hands.
## {kind: {level: octave to start at}}. Levels that are compared with each other start at the same octave, the middle of them all: whoever
## measures more closely must not begin with the difference that made a level doubtful.
static func doubtful(rows: Array, doubt := DOUBT) -> Dictionary:
	var out := {}
	var asked := demands(rows.filter(measured))
	var all := trouble(rows.filter(func(r: Dictionary) -> bool: return not measured(r) and r.persona != "shaky"), true)
	for l: int in all:
		for way: int in [1, -1]:
			var steps := climbs(asked, l, way).filter(func(c: Dictionary) -> bool: return not c.blind)
			var d := against(all, l)
			var odd := steps.filter(func(c: Dictionary) -> bool: return c.d[0] >= LIMITS[c.kind] * doubt - HAIR and c.alone >= -HAIR)
			if odd.is_empty() and steps and way == 1 and d and d[0] >= JUMP and d[1] >= SURE:      # people lose more here, but no kind shows why
				odd = [steps[0]]
			# One kind after the other, the clearest first. If enough of them agree, the level is settled and the other kinds need not go.
			odd.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.d[0] / LIMITS[x.kind] > y.d[0] / LIMITS[y.kind])
			if odd.any(func(c: Dictionary) -> bool: return not clear([c]).is_empty()):
				continue
			odd = odd.filter(func(c: Dictionary) -> bool: return c.people < 5).slice(0, 1)
			for c: Dictionary in odd:
				var mine: Dictionary = asked[c.kind]
				for n in range(l - 2, l + 3):
					if mine.has(n) and (absi(n - l) < 2 or stands_in(mine, l, signi(n - l))):
						out.get_or_add(c.kind, {})[n] = 0.0
	for kind: String in out:
		var levels: Array = out[kind].keys()
		levels.sort()
		var group := []
		for l: int in levels:
			group.append(l)
			if not l + 1 in levels:
				var middle: float = _mean(group.map(func(n: int) -> float: return _mean(asked[kind][n])[0]))[0]
				for n: int in group:
					out[kind][n] = snappedf(clampf(Personas.CLIMBERS[kind].octaves - middle, Personas.STEP / 2.0, Personas.CLIMBERS[kind].octaves - Personas.STEP / 2.0), 0.01)      # room for spread() at both ends
				group = []
	return out

## Is the neighbour on this side of a level so far out of line that the one behind it is a better measure?
static func stands_in(all: Dictionary, l: int, side: int, way := 0) -> bool:
	if not all.has(l + side) or not all.has(l + 2 * side):
		return false
	var more: float = _mean(all[l + 2 * side])[0] - _mean(all[l + side])[0]
	return absf(more) >= OCTAVE if way == 0 else more * way >= OCTAVE

## How a level stands out for the climbers: {"kind", "d": [difference in octaves, how sure, ...], "alone": the smaller difference to one
## neighbour}, the clearest kind first. Where difficulty rises fast and then stays, the middle of the rise is above the mean of its
## neighbours too. That is no jump, so "alone" counts as well. And beside a level that is far too easy every other level looks hard:
## such a neighbour is replaced by the one behind it. way=-1 looks for levels that forgive more than those beside them, in the same way.
static func climbs(asked: Dictionary, l: int, way := 1) -> Array:
	var out := []
	for kind: String in asked:
		var all: Dictionary = asked[kind].duplicate()
		for side: int in [-1, 1]:
			if stands_in(asked[kind], l, side, way):
				all[l + side] = all[l + 2 * side]
		var d := against(all, l, 2)
		if d.is_empty():
			continue
		d[0] *= way
		d[1] *= way
		var most: float = Personas.CLIMBERS[kind].octaves
		var around: Array = [l - 1, l, l + 1].filter(func(n: int) -> bool: return all.has(n)).map(func(n: int) -> float: return _mean(all[n])[0])
		var alone := INF
		for n: int in [l - 1, l + 1]:
			if all.has(n):
				alone = minf(alone, way * (_mean(all[l])[0] - _mean(all[n])[0]))
		out.append({"kind": kind, "d": d, "alone": alone, "people": [l - 1, l, l + 1].filter(func(n: int) -> bool: return all.has(n)).map(func(n: int) -> int: return all[n].size()).min(), "blind": around.max() < 0.25 or around.min() > most - 0.25})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.d[0] > b.d[0] if a.d[0] != b.d[0] else a.kind < b.kind)
	return out

## [middle, square of the standard error]
static func _mean(v: Array) -> Array:
	var m := 0.0
	for x: float in v:
		m += x / v.size()
	var s := 0.0
	for x: float in v:
		s += (x - m) * (x - m)
	return [m, s / maxf(1.0, v.size() - 1.0) / v.size()]

## [difference in losses, how sure] between a level and the mean of its neighbours. Empty when there is too little to go by.
static func against(all: Dictionary, l: int, least := PEOPLE) -> Array:
	var near: Array = [l - 1, l + 1].filter(func(n: int) -> bool: return all.has(n) and all[n].size() >= least)
	if not all.has(l) or all[l].size() < least or near.is_empty():
		return []
	var me := _mean(all[l])
	var middle := 0.0
	var error: float = me[1]
	for n: int in near:
		var other := _mean(all[n])
		middle += other[0] / near.size()
		error += other[1] / near.size() / near.size()
	return [me[0] - middle, (me[0] - middle) / sqrt(maxf(error, 0.0001)), middle]

## Which values of the level are out of line? This gives suspects, not the cause: levels differ in many ways that do no harm. try.gd finds out. knobs: {level: [what the adapter's knobs() says]}, easier: the level has to get easier.
## Compares with the levels before and after. Gives the values that point the wrong way by a tenth or more, worst first:
## [{"id", "what", "unit", "now", "to", "off"}]. Empty: the numbers do not show the cause.
static func suspects(knobs: Dictionary, l: int, easier: bool) -> Array:
	var out := []
	for k: Dictionary in knobs.get(l, []):
		var near := []
		for n: int in [l - 1, l + 1]:
			for other: Dictionary in knobs.get(n, []):
				if other.id == k.id:
					near.append(float(other.value))
		if near.is_empty():
			continue
		var middle := 0.0
		for v: float in near:
			middle += v / near.size()
		var off: float = (middle - float(k.value)) * float(k.get("easier", 1)) * (1.0 if easier else -1.0) / maxf(absf(middle), 0.0001)
		if off >= 0.1 and number(fit(k, middle)) != number(float(k.value)):      # it may already be as far as the adapter allows
			out.append({"id": k.id, "what": k.get("what", k.id), "unit": k.get("unit", ""), "now": float(k.value), "to": fit(k, middle), "off": off})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.off > b.off)
	return out

## Everything the report says about levels that are out of line. t: {level: {"title"}}, runs: the option adapter=.
## Every finding: kind, level, text, who, sure, evidence, change (or why there is none), expect.
static func findings(rows: Array, shaky: Array, climbers: Array, realtime: bool, journey: bool, knobs: Dictionary, title: Callable, broken: Array, adapter: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if journey:      # late levels are only seen by those who are left, so levels cannot be compared
		return out
	var all := trouble(rows, realtime)
	var probe := trouble(shaky, realtime)
	var asked := demands(climbers)
	var blind := []
	for l: int in all:
		if not all.has(l + 1):      # the last level is often meant to be the hardest
			continue
		var d := against(all, l)
		var steps := climbs(asked, l)
		if l in broken and not passable(climbers, l):
			continue
		var sudden := clear(steps)
		if steps and steps.all(func(c: Dictionary) -> bool: return c.blind):
			blind.append(str(l + 1))
		if sudden:
			var c: Dictionary = sudden[0]
			out.append(_say("jump", l, title.call(l) + ": a sudden jump in difficulty.", _who(rows, realtime, l), "a player can afford only %d%% of the %s that the levels beside it forgive%s" % [roundi(100.0 * pow(2.0, -c.d[0])), MEASURES[c.kind], ", and that with the best of several distances from danger" if climbers.any(func(r: Dictionary) -> bool: return r.care) else ""], knobs, true, adapter, "about as hard as the levels beside it"))
		elif d and d[0] >= JUMP and d[1] >= SURE and steps.any(func(c: Dictionary) -> bool: return not c.blind):
			out.append(_say("unconfirmed", l, title.call(l) + ": the usual players lose more here, but it does not clearly forgive less than each level beside it. Difficulty may rise here and stay, or it comes from how the adapter plays.", _who(rows, realtime, l), "%.1f losses and close calls for each player, %.1f on the levels beside it, %d players" % [d[0] + d[2], d[2], all[l].size()], knobs, true, adapter, "about as hard as the levels beside it"))
		elif d and d[0] >= JUMP and d[1] >= SURE:
			out.append(_say("jump", l, title.call(l) + ": a sudden jump in difficulty.", _who(rows, realtime, l), "%.1f losses and close calls for each player, %.1f on the levels beside it, %d players" % [d[0] + d[2], d[2], all[l].size()], knobs, true, adapter, "about as hard as the levels beside it"))
		if l in broken or sudden or not realtime or not all.has(l - 1):      # it may ask for steady hands and leave a lot of time. Two opposite repairs help nobody
			continue
		var gentle := clear(climbs(asked, l, -1))
		if gentle:
			var c: Dictionary = gentle[0]
			out.append(_say("too_easy", l, title.call(l) + ": much easier than the levels beside it.", "everybody", "it forgives %.1f times the %s that the levels beside it do" % [pow(2.0, c.d[0]), MEASURES[c.kind]], knobs, false, adapter, "about as hard as the levels beside it"))
			continue
		d = against(probe, l, 8)      # one kind of player only
		# Beside a level that is far too hard every level looks easy. So it also has to be easier than each of the two alone.
		var each := [l - 1, l + 1].filter(func(n: int) -> bool: return probe.has(n)).map(func(n: int) -> Array: return against({l: probe[l], l + 1: probe[n]}, l, 8) if probe.has(l) else [])
		var beside := each.all(func(x: Array) -> bool: return x and x[0] <= -JUMP and x[1] <= -2.0)
		if d and d[0] <= -JUMP and d[1] <= -SURE and all[l].max() == 0.0 and beside:
			out.append(_say("too_easy", l, title.call(l) + ": far easier than the levels beside it.", "everybody", "nobody came close to losing, and even very unsteady hands lost %.1f times each, %.1f on the levels beside it" % [d[0] + d[2], d[2]], knobs, false, adapter, "a few close calls, as on the levels beside it"))
	if blind:
		out.append({"kind": "not_measured", "level": 0, "text": "Could not measure how much level %s forgive%s: neither unsteady hands nor late ones make a difference there, or even the best ones lose. That nothing is said about a jump there means nothing." % [", ".join(blind), "s" if blind.size() == 1 else ""]})
	return out

## Who has more trouble here than beside it, the worst first.
static func _who(rows: Array, realtime: bool, l: int) -> String:
	var list := []
	for persona: String in ["novice", "impatient", "expert"]:
		var one := trouble(rows.filter(func(r: Dictionary) -> bool: return r.persona == persona), realtime)
		if one.has(l):
			list.append([_mean(one[l])[0], persona])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return ", ".join(list.filter(func(x: Array) -> bool: return x[0] >= list[0][0] * 0.5).map(func(x: Array) -> String: return x[1]))

static func _say(kind: String, l: int, what: String, who: String, evidence: String, knobs: Dictionary, easier: bool, adapter: String, expect: String) -> Dictionary:
	var f := {"kind": kind, "level": l + 1, "who": who, "sure": "sure for these bots, unknown for people", "evidence": evidence, "expect": expect, "change": change(knobs, l, easier)}
	var try_ := "" if f.change.is_empty() else " Which one helps, and how much of it: try.gd -- adapter=%s level=%d%s" % [adapter, l + 1, "" if easier else " goal=harder"]
	f.text = "%s %s (%s). %s%s" % [what, evidence.left(1).to_upper() + evidence.substr(1), who, advise(knobs, l, easier), try_]
	return f

static func change(knobs: Dictionary, l: int, easier: bool) -> Dictionary:
	var list := suspects(knobs, l, easier)
	return {"suspects": list.map(func(s: Dictionary) -> Dictionary: return {"knob": s.id, "from": s.now, "to": s.to}), "tested": false} if list else {}

static func advise(knobs: Dictionary, l: int, easier: bool) -> String:
	if knobs.get(l, []).is_empty():
		return "Cause not known: the adapter names no values of the level (knobs)."
	var list := suspects(knobs, l, easier)
	if list.is_empty():
		return "Cause unclear: none of the values that the adapter names is out of line here. Play it, or let try.gd test each value."
	return "Out of line with the levels beside it: %s." % "; ".join(list.map(func(s: Dictionary) -> String: return "%s, %s instead of about %s %s" % [s.what, number(s.now), number(s.to), s.unit]))

## Levels that people who paid finish and others do not: [[difference, level, paid and finished, paid, others who finished, others]]
## Somebody counts as paying from the moment they paid, not because of the kind of player they are. The same player exists with
## every kind of purse, so whole players are drawn again and again to see how far the difference could be luck.
static func walls(rows: Array, realtime: bool) -> Array:
	var by := {}      # level -> player and purse -> [paid, finished]
	for r: Dictionary in rows:
		if r.has("spender"):
			var one: Array = by.get_or_add(int(r.level), {}).get_or_add("%s/%s|%s" % [r.persona, r.player, r.spender], [false, false])
			one[0] = one[0] or float(r.spent) > 0.0
			one[1] = one[1] or (r.result == "won" if realtime else r.won)
	var out := []
	for l: int in by:
		var people := {}      # player -> [paid and finished, paid, others finished, others]
		var sum := [0, 0, 0, 0]
		for who: String in by[l]:
			var one: Array = by[l][who]
			var mine: Array = people.get_or_add(who.get_slice("|", 0), [0, 0, 0, 0])
			for i in [int(not one[0]) * 2, int(not one[0]) * 2 + 1]:
				var add := 1 if i % 2 == 1 or one[1] else 0
				mine[i] += add
				sum[i] += add
		if sum[1] < 6 or sum[3] < PEOPLE:
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = 1
		var list := people.values()
		var draws := []
		for i in 1000:
			var s := [0, 0, 0, 0]
			for j in list.size():
				var one: Array = list[rng.randi() % list.size()]
				for k in 4:
					s[k] += one[k]
			if s[1] > 0 and s[3] > 0:
				draws.append(float(s[0]) / s[1] - float(s[2]) / s[3])
		draws.sort()
		if draws.size() > 900 and draws[draws.size() / 40] > GAP:
			out.append([float(sum[0]) / sum[1] - float(sum[2]) / sum[3], l] + sum)
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return out

## Keeps a value inside what the adapter allows, in its steps.
static func fit(k: Dictionary, value: float) -> float:
	var step := float(k.get("step", 0.0))
	return clampf(snappedf(value, step) if step > 0.0 else value, float(k.get("min", -INF)), float(k.get("max", INF)))

static func number(v: float) -> String:
	return str(snappedf(v, 0.01 if absf(v) < 10.0 else 1.0)).trim_suffix(".0")

static func read_knobs(dir: String) -> Dictionary:
	var out := {}
	var file := dir.path_join("knobs.json")
	if FileAccess.file_exists(file):
		var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
		if got is Dictionary:
			for l: String in got:
				out[int(l)] = got[l]
	return out

## The runners call this once, when the game is ready: writes down the values that can be changed, and changes those of turn=.
static func prepare(a: Object, o: Dictionary) -> void:
	var read := func() -> Dictionary:
		var out := {}
		for l: int in a.level_count():
			var one: Array = a.knobs(l)
			if one:
				out[l] = one
		return out
	var all: Dictionary = read.call()
	for one: String in o.turn.split(",", false):
		var part := one.split(":")
		if part.size() == 3 and all.get(int(part[1]), []).any(func(k: Dictionary) -> bool: return k.id == part[0]):
			a.turn(int(part[1]), part[0], float(part[2]))
		else:
			printerr("BOTCROWD turn=%s: write name:level:value, with a name that knobs() gives for this level. The first level is 0" % one)
	all = read.call()      # what is really played, after turn=
	var choices: Array = a.choices()
	for one: String in o.get("choose", "").split(",", false):
		if choices.any(func(c: Dictionary) -> bool: return c.id == one.get_slice(":", 0) and one.get_slice(":", 1) in c.options):
			a.choose(one.get_slice(":", 0), one.get_slice(":", 1))
		else:
			printerr("BOTCROWD choose=%s: write name:option, as choices() gives them" % one)
	if choices and o.worker == "0":
		var c := FileAccess.open(o.out.get_base_dir().path_join("choices.json"), FileAccess.WRITE)
		c.store_string(JSON.stringify(choices))
		c.close()
	if all and o.worker == "0":
		var f := FileAccess.open(o.out.get_base_dir().path_join("knobs.json"), FileAccess.WRITE)
		f.store_string(JSON.stringify(all))
		f.close()
