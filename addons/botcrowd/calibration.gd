extends RefCounted
## The arithmetic behind calibrate.gd: reads a table of real players, compares two orders of difficulty, fits one setting.
## The measure is the share of tries that were won: finished / (finished + losses). Unlike finished / started it does not
## depend directly on how soon people give up. Late levels are still reached by better players: see expected().

const FEW_PLAYERS := 30     # below this a level says little
const FEW_LEVELS := 10      # below this there is no verdict
const DRAWS := 2000

## A CSV with the columns level, started, finished, losses and, if you have it, seconds. Any order, other columns are left alone.
## Returns {"levels": {number: {started, finished, losses, seconds}}, "problems": ["line 4: ..."]}. Level 1 is the first.
static func read(text: String) -> Dictionary:
	var out := {"levels": {}, "problems": [] as Array[String]}
	var lines := text.trim_prefix("\ufeff").replace("\r", "").split("\n")
	var cut := ";" if ";" in lines[0] else ("\t" if "\t" in lines[0] else ",")
	var head := Array(lines[0].split(cut)).map(func(h: String) -> String: return _bare(h).to_lower())
	for need: String in ["level", "started", "finished", "losses"]:
		if head.count(need) != 1:
			out.problems.append("line 1: there has to be one column called \"%s\"" % need)
	if out.problems:
		return out
	for i in range(1, lines.size()):
		if lines[i].strip_edges() == "":
			continue
		var cells := lines[i].split(cut)
		var row := {"seconds": -1.0}
		var wrong := "" if cells.size() == head.size() else "%d values instead of %d" % [cells.size(), head.size()]
		for need: String in ["level", "started", "finished", "losses"]:
			if wrong == "":
				var cell := _bare(cells[head.find(need)])
				if not cell.is_valid_int() or int(cell) < 0:
					wrong = "%s is \"%s\", not a whole number" % [need, cell]
				row[need] = int(cell)
		if wrong == "" and "seconds" in head and _bare(cells[head.find("seconds")]) != "":
			var cell := _bare(cells[head.find("seconds")])
			if not cell.is_valid_float() or float(cell) < 0.0:
				wrong = "seconds is \"%s\", not a number" % cell
			row.seconds = float(cell)
		if wrong == "":
			if row.level < 1:
				wrong = "the first level is 1, not 0"
			elif out.levels.has(row.level):
				wrong = "level %d is there twice" % row.level
			elif row.finished > row.started:
				wrong = "more people finished than started. Count people, not tries"
			elif row.finished + row.losses == 0:
				wrong = "nobody won or lost a try"
		if wrong:
			out.problems.append("line %d: %s" % [i + 1, wrong])
		else:
			out.levels[row.level] = row
	return out

static func _bare(cell: String) -> String:
	return cell.strip_edges().trim_prefix("\"").trim_suffix("\"").strip_edges()

static func rate(row: Dictionary) -> float:
	return float(row.finished) / (row.finished + row.losses)

## What the bots did, from the worker_*.jsonl files of a run: {level: {kind of player: [tries won, tries]}}
static func bots(rows: Array) -> Dictionary:
	var out := {}
	for r: Dictionary in rows:
		var one: Array = out.get_or_add(int(r.level) + 1, {}).get_or_add(r.persona, [0, 0])
		one[0] += int(r.result == "won") if r.has("attempt") else int(r.won)
		one[1] += 1 if r.has("attempt") else int(r.losses) + int(r.won)
	return out

## The table that these bots would leave behind if as many of them gave up on each level as in the real table.
## Weak players lose more often, so they are the ones who go, and those who reach a late level are better than the crowd at
## the start. How likely one loss makes somebody leave is found for each level from started and finished, and is the same for
## all kinds of bots: a simplification, because the table cannot say who left. Returns {level: share of tries won}.
static func expected(table: Dictionary, played: Dictionary) -> Dictionary:
	var out := {}
	var there := {}     # how many of each kind are still in the game
	var levels := table.keys().filter(func(l: int) -> bool: return played.has(l))
	levels.sort()
	for l: int in levels:
		var wins := {}
		for kind: String in played[l]:
			wins[kind] = (played[l][kind][0] + 0.5) / (played[l][kind][1] + 1.0)
			there.get_or_add(kind, 1.0)
		var share: float = float(table[l].finished) / table[l].started if table[l].started > 0 else 1.0
		var low := 0.0
		var high := 1.0
		for i in 30:   # the chance to leave after a loss that makes this share finish
			var leave := (low + high) / 2.0
			if _level(there, wins, leave)[0] > share:
				low = leave
			else:
				high = leave
		var end := _level(there, wins, low)
		out[l] = end[1]
		there = end[2]
	return out

## [share that finishes, share of tries won, how many of each kind finish]
static func _level(there: Dictionary, wins: Dictionary, leave: float) -> Array:
	var came := 0.0
	var finished := 0.0
	var tries := 0.0
	var next := there.duplicate()
	for kind: String in wins:
		var again: float = (1.0 - wins[kind]) * (1.0 - leave)
		came += there[kind]
		tries += there[kind] / (1.0 - again)
		next[kind] = there[kind] * wins[kind] / (1.0 - again)
		finished += next[kind]
	return [finished / came, finished / tries, next]

## Spearman's rank correlation, equal values share their middle rank. NAN if one side is all the same.
static func spearman(a: Array, b: Array) -> float:
	var x := ranks(a)
	var y := ranks(b)
	var middle := (a.size() + 1) / 2.0
	var both := 0.0
	var xx := 0.0
	var yy := 0.0
	for i in a.size():
		both += (x[i] - middle) * (y[i] - middle)
		xx += (x[i] - middle) ** 2
		yy += (y[i] - middle) ** 2
	return both / sqrt(xx * yy) if xx > 0.0 and yy > 0.0 else NAN

static func ranks(values: Array) -> Array:
	var order := range(values.size())
	order.sort_custom(func(i: int, j: int) -> bool: return values[i] < values[j])
	var out := []
	out.resize(values.size())
	var i := 0
	while i < order.size():
		var j := i
		while j + 1 < order.size() and values[order[j + 1]] == values[order[i]]:
			j += 1
		for k in range(i, j + 1):
			out[order[k]] = (i + j) / 2.0 + 1.0
		i = j + 1
	return out

## 95% bootstrap interval: draw as many levels again, with repeats, and look at the middle 95% of the answers.
static func interval(n: int, measure: Callable, seed_ := 1) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var found: Array[float] = []
	for d in DRAWS:
		var pick := []
		for i in n:
			pick.append(rng.randi() % n)
		var v: float = measure.call(pick)
		if not is_nan(v):
			found.append(v)
	found.sort()
	return [found[int(found.size() * 0.025)], found[int(found.size() * 0.975)]] if found.size() > DRAWS / 2 else [NAN, NAN]

static func _picked(list: Array, pick: Array) -> Array:
	return pick.map(func(i: int) -> Variant: return list[i])

static func _mean(list: Array) -> float:
	return list.reduce(func(s: float, v: float) -> float: return s + v, 0.0) / list.size()

## real: {level: share of tries won}, tries: {factor: {level: share of tries won}} and must hold 1.0, the setting as it is now.
## Every level is judged by a factor that was chosen without it (5 folds). The new factor is only taken if that beats
## the old one by more than chance.
static func fit(real: Dictionary, tries: Dictionary, seed_ := 1) -> Dictionary:
	var levels := real.keys().filter(func(l: int) -> bool: return tries.values().all(func(t: Dictionary) -> bool: return t.has(l)))
	levels.sort()
	var factors := tries.keys()
	factors.sort_custom(func(a: float, b: float) -> bool: return absf(log(a)) < absf(log(b)))   # in a tie the smaller change wins
	var off := {}
	for f: float in factors:
		off[f] = levels.map(func(l: int) -> float: return absf(tries[f][l] - real[l]))
	var best := func(use: Array) -> float:
		var chosen := 1.0
		var least := INF
		for f: float in factors:
			var m := _mean(_picked(off[f], use))
			if m < least - 0.000001:
				least = m
				chosen = f
		return chosen
	var all := range(levels.size())
	var out := {"levels": levels.size(), "off": off, "best": best.call(all), "take": 1.0, "old": NAN, "new": NAN, "gain": [NAN, NAN]}
	if levels.size() < FEW_LEVELS:
		return out
	var gain := []
	var held := []
	for i in all:
		var fold: int = i % 5
		var f: float = best.call(all.filter(func(k: int) -> bool: return k % 5 != fold))
		held.append(off[f][i])
		gain.append(off[1.0][i] - off[f][i])
	out.old = _mean(off[1.0])
	out.new = _mean(held)
	out.gain = interval(levels.size(), func(pick: Array) -> float: return _mean(_picked(gain, pick)), seed_)
	if out.gain[0] > 0.0:
		out.take = out.best
	return out

## The factors that this table cannot tell from the best one.
static func alike(f: Dictionary) -> Array:
	var out := []
	for one: float in f.off:
		var worse := range(f.levels).map(func(i: int) -> float: return f.off[one][i] - f.off[f.best][i])
		if one == f.best or interval(f.levels, func(pick: Array) -> float: return _mean(_picked(worse, pick)))[0] <= 0.0:
			out.append(one)
	out.sort()
	return out
