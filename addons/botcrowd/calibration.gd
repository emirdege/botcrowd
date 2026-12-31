extends RefCounted
## The arithmetic behind calibrate.gd: reads a table of real players, compares two orders of difficulty, fits one setting.
## The measure is the share of tries that were won: finished / (finished + losses). Unlike finished / started it does not
## depend directly on how soon people give up. Late levels are still reached by better players: see expected().

const FEW_PLAYERS := 30     # below this a level says little
const FEW_LEVELS := 10      # below this there is no verdict
const DRAWS := 2000
const LEAST_GAIN := 0.02   # smaller gains are not advised: thinning out the bots can be wrong by that much itself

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
			elif row.started == 0:
				wrong = "nobody started it"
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

## What the bots did, from the worker_*.jsonl files of a run: {level: {kind of player: [tries won, tries]}}.
## Tries that neither won nor lost, because the game or the adapter got stuck, do not count.
static func bots(rows: Array) -> Dictionary:
	var out := {}
	for r: Dictionary in rows:
		if stuck(r) or r.get("result", "") == "measured" or r.persona in ["shaky", "machine"]:      # not people
			continue
		var one: Array = out.get_or_add(int(r.level) + 1, {}).get_or_add(r.persona, [0, 0])
		one[0] += int(r.result == "won") if r.has("attempt") else int(r.won)
		one[1] += 1 if r.has("attempt") else int(r.losses) + int(r.won)
	return out

static func stuck(r: Dictionary) -> bool:
	return r.has("attempt") and not r.result in ["won", "lost"]

## The table that these bots would leave behind if as many of them gave up on each level as in the real table.
## Weak players lose more often, so they are the ones who go, and those who reach a late level are better than the crowd at
## the start. How likely one loss makes somebody leave is found for each level from started and finished, and is the same for
## all kinds of bots: a simplification, because the table cannot say who left. Returns {level: share of tries won}.
## A level that is missing in the table, or named in `without`, still costs players: as many as are missing at the next one.
## `strained` gets the levels where more people left than the bots lose at all.
static func expected(table: Dictionary, played: Dictionary, without: Array = [], strained: Array = []) -> Dictionary:
	var out := {}
	var there := {}     # how many of each kind are still in the game
	var known := table.keys().filter(func(l: int) -> bool: return played.has(l) and not l in without)
	known.sort()
	if known.is_empty():
		return out
	var before := 0     # the last known level
	var levels := played.keys().filter(func(l: int) -> bool: return l <= known[-1])
	levels.sort()
	for l: int in levels:
		var wins := {}
		for kind: String in played[l]:
			wins[kind] = (played[l][kind][0] + 0.5) / (played[l][kind][1] + 1.0)
			there.get_or_add(kind, 1.0)
		var share := 1.0
		if l in known:
			share = float(table[l].finished) / table[l].started
		elif before > 0 and table[before].finished > 0:
			var next: int = known[known.find(before) + 1]
			var gap := levels.filter(func(k: int) -> bool: return k > before and k < next).size()
			share = minf(1.0, pow(float(table[next].started) / table[before].finished, 1.0 / gap))
		var low := 0.0
		var high := 1.0
		for i in 30:   # the chance to leave after a loss that makes this share finish
			var leave := (low + high) / 2.0
			if _level(there, wins, leave)[0] > share:
				low = leave
			else:
				high = leave
		var end := _level(there, wins, low)
		if l in known:
			out[l] = end[1]
			before = l
			if end[0] > share + 0.02:
				strained.append(l)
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

## table: what read() gives in "levels". played: {factor: what bots() gives}, and must hold 1.0, the setting as it is now.
## Every level is judged by a factor that was chosen without anything the table says about it (5 folds). The new factor is
## only taken if that beats the old one by more than chance and by at least LEAST_GAIN.
static func fit(table: Dictionary, played: Dictionary, seed_ := 1) -> Dictionary:
	var levels := table.keys().filter(func(l: int) -> bool: return played.values().all(func(t: Dictionary) -> bool: return t.has(l)))
	levels.sort()
	var factors := played.keys()
	factors.sort_custom(func(a: float, b: float) -> bool: return absf(log(a)) < absf(log(b)))   # in a tie the smaller change wins
	var out := {"levels": levels.size(), "off": _off(table, played, levels, []), "best": 1.0, "take": 1.0, "old": NAN, "new": NAN, "gain": [NAN, NAN]}
	out.best = _best(out.off, factors, range(levels.size()))
	if levels.size() < FEW_LEVELS:
		return out
	var gain := range(levels.size())
	var held := range(levels.size())
	for fold in 5:
		var inside := range(levels.size()).filter(func(i: int) -> bool: return i % 5 == fold)
		var others := range(levels.size()).filter(func(i: int) -> bool: return i % 5 != fold)
		var f := _best(_off(table, played, levels, inside.map(func(i: int) -> int: return levels[i])), factors, others)
		for i: int in inside:
			held[i] = out.off[f][i]
			gain[i] = out.off[1.0][i] - out.off[f][i]
	out.old = _mean(out.off[1.0])
	out.new = _mean(held)
	out.gain = interval(levels.size(), func(pick: Array) -> float: return _mean(_picked(gain, pick)), seed_)
	if out.gain[0] > 0.0 and out.old - out.new >= LEAST_GAIN:
		out.take = out.best
	return out

## How far the bots are off on each level, for each factor. INF for the levels in `without`.
static func _off(table: Dictionary, played: Dictionary, levels: Array, without: Array) -> Dictionary:
	var out := {}
	for f: float in played:
		var shares := expected(table, played[f], without)
		out[f] = levels.map(func(l: int) -> float: return absf(shares[l] - rate(table[l])) if shares.has(l) else INF)
	return out

static func _best(off: Dictionary, factors: Array, use: Array) -> float:
	var chosen := 1.0
	var least := INF
	for f: float in factors:
		var m := _mean(_picked(off[f], use))
		if m < least - 0.000001:
			least = m
			chosen = f
	return chosen

## The factors that this table cannot tell from the best one.
static func alike(f: Dictionary) -> Array:
	var out := []
	for one: float in f.off:
		var worse := range(f.levels).map(func(i: int) -> float: return f.off[one][i] - f.off[f.best][i])
		if one == f.best or interval(f.levels, func(pick: Array) -> float: return _mean(_picked(worse, pick)))[0] <= 0.0:
			out.append(one)
	out.sort()
	return out
