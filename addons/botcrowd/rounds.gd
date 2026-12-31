extends SceneTree
## Chooses the levels of a game with rules that can be played without pictures (cards, boards, turns): tries many seeds for
## each level, lets simple players play them, and keeps those that can be won, get harder, and are not won by habit.
## godot --headless --path GAME --script BOTCROWD/addons/botcrowd/rounds.gd -- rules=res://rules.gd rounds=12
##   rounds=12  seeds=60  plays=20    how many levels, seeds to try for each, and random games on each seed
##   easy=0.7  hard=0.05              how often a player who touches at random may win the second and the last level
##   out=res://rounds.json            {"1": seed, "2": seed, ...}. Give an empty out= to look only
##
## rules.gd extends RefCounted, draws nothing and knows its state only as a Dictionary (all luck comes from the seed):
##   func begin(round: int, luck: int) -> Dictionary
##   func moves(state: Dictionary) -> Array              # everything that may be done now
##   func play(state: Dictionary, move: Variant) -> void # changes the state
##   func ended(state: Dictionary) -> int                # 0 goes on, 1 won, -1 lost
##   func worth(state: Dictionary) -> float              # higher is better for the player. For the ones who think
##   func habits() -> Dictionary                         # optional: {"always the cheapest": func(state, moves) -> move}
## The players are simple. "Can be won" means that thinking three moves ahead won it. Whether it is fun, they cannot say.

var o := {"rules": "res://rules.gd", "rounds": "12", "seeds": "60", "plays": "20", "easy": "0.7", "hard": "0.05", "out": "res://rounds.json"}
var rules: RefCounted
var rng := RandomNumberGenerator.new()

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2 and o.has(kv[0]):
			o[kv[0]] = kv[1]
		else:
			printerr("BOTCROWD unknown option ", arg)
	var script: GDScript = load(o.rules) if FileAccess.file_exists(o.rules) else null
	if script == null or not script.can_instantiate():
		print("BOTCROWD cannot load ", o.rules)
		quit(2)
		return
	rules = script.new()
	for need: String in ["begin", "moves", "play", "ended", "worth"]:
		if not rules.has_method(need):
			print("BOTCROWD %s has no %s(). The first lines of rounds.gd say what is needed" % [o.rules, need])
			quit(2)
			return
	quit(_choose())

func _choose() -> int:
	var habits: Dictionary = {"greedy": _greedy}
	if rules.has_method("habits"):
		habits.merge(rules.habits())
	var count := int(o.rounds)
	var chosen := {}
	var wins := {}
	var hopeless: Array = []
	print("level   seed   random  thinking   won by habit")
	for n in range(1, count + 1):
		# The first level cannot be too easy, the last is the hardest.
		var want := 1.0 if n == 1 else lerpf(float(o.easy), float(o.hard), float(n - 2) / maxi(count - 2, 1))
		var best := {}
		var started := Time.get_ticks_msec()
		for luck in range(n * 1000, n * 1000 + int(o.seeds)):
			if not best.is_empty() and Time.get_ticks_msec() - started > 20000:
				break
			if _one(n, luck, _ahead) != 1:
				continue
			var by: Array = habits.keys().filter(func(h: String) -> bool: return _one(n, luck, habits[h]) == 1)
			var won := 0
			rng.seed = luck
			for i in int(o.plays):
				won += int(_one(n, luck, func(_s: Dictionary, m: Array) -> Variant: return m[rng.randi() % m.size()]) == 1)
			var share := won / maxf(float(o.plays), 1)
			var far := absf(share - want) + (0.5 * by.size() / habits.size() if n > 3 else 0.0)
			if best.is_empty() or far < best.far:
				best = {"luck": luck, "share": share, "by": by, "far": far}
			if far < 0.03:
				break
		if best.is_empty():
			hopeless.append(n)
			print("%5d      -   no seed that thinking three moves ahead can win" % n)
			continue
		chosen[str(n)] = best.luck
		for h: String in best.by:
			wins[h] = wins.get(h, 0) + 1
		print("%5d %6d   %5d%%      won   %s" % [n, best.luck, roundi(best.share * 100), ", ".join(PackedStringArray(best.by))])
	for h: String in habits:
		var share: float = wins.get(h, 0) / float(maxi(chosen.size(), 1))
		print("%s wins %d%% of the levels%s" % [h, roundi(share * 100), ". Too much: the choice in each move is not a real one yet" if share > 0.6 else ""])
	if o.out and not chosen.is_empty():
		var f := FileAccess.open(o.out, FileAccess.WRITE)
		f.store_string(JSON.stringify(chosen))
		f.close()
	print("BOTCROWD %d of %d levels%s" % [chosen.size(), count, "" if hopeless.is_empty() else ". The rules are too hard for: %s" % str(hopeless)])
	return 0 if hopeless.is_empty() else 1

## 1 won, -1 lost or never finished.
func _one(n: int, luck: int, how: Callable) -> int:
	var state: Dictionary = rules.begin(n, luck)
	for i in 500:
		var end: int = rules.ended(state)
		if end != 0:
			return end
		var all: Array = rules.moves(state)
		if all.is_empty():
			return -1
		rules.play(state, how.call(state, all))
	return -1

func _after(state: Dictionary, move: Variant) -> Dictionary:
	var next: Dictionary = state.duplicate(true)
	rules.play(next, move)
	return next

func _value(state: Dictionary) -> float:
	return rules.worth(state) + 1.0e6 * rules.ended(state)

func _greedy(state: Dictionary, all: Array) -> Variant:
	var best: Variant = all[0]
	var most := -INF
	for m: Variant in all:
		var v := _value(_after(state, m))
		if v > most:
			most = v
			best = m
	return best

## Three moves ahead, following the eight best ways at each step.
func _ahead(state: Dictionary, all: Array) -> Variant:
	var ways: Array = all.map(func(m: Variant) -> Array: return [m, _after(state, m)])
	for step in 2:
		ways = _best(ways)
		var next: Array = []
		for w: Array in ways:
			var on: Array = [] if rules.ended(w[1]) != 0 else rules.moves(w[1])
			if on.is_empty():
				next.append(w)
			for m: Variant in on:
				next.append([w[0], _after(w[1], m)])
		ways = next
	return _best(ways)[0][0]

func _best(ways: Array) -> Array:
	var rated := ways.map(func(w: Array) -> Array: return [w[0], w[1], _value(w[1])])
	rated.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	return rated.slice(0, 8)
