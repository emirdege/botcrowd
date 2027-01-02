extends SceneTree
## Players who want different things test the money of a game: one looks for loopholes, one wants to get far without effort, the others
## just play. What a bot wants (goal) and how well it plays (skill) are separate. Each plays alone with its own seed.
## godot --headless --path GAME --script res://addons/botcrowd/goals.gd -- adapter=res://botcrowd_goals.gd
##   n=8         players of each goal and skill    seed=1    actions=600   what one player may do at most
##   minutes=4   a slow adapter gets fewer players, so that the test ends. The report says how many played
##   goals=exploiter   only this one        repairs=no   do not look for other values
##   out=        folder for goals.md and goals.json (default: botcrowd_out/goals in the project)
##   replay=FILE play the steps of one finding again and say whether it shows
## Finds: money from nothing, a reward given again, something skipped, money that piles up, money that is short, a pay wall, a product
## that helps nobody. All of it is counted. What it means for the game is for a person to say.

const Personas := preload("personas.gd")
## Only goals that found something the others missed are here. Hoarders, spenders and players who try everything were tried in four games
## and found nothing that these two do not find.
const GOALS := ["exploiter", "lazy"]
const SKILLS := {"novice": {"strength": 0.35, "slips": 0.2}, "impatient": {"strength": 0.55, "slips": 0.1}, "expert": {"strength": 0.9, "slips": 0.02}}
const KINDS := {"loop": "money from nothing", "again": "a reward given again", "skipped": "something skipped", "piles": "money that piles up", "short": "money that is short", "wall": "a pay wall", "useless": "a product that helps nobody", "lost": "lost when the game is closed and opened again"}
const AT_ONCE := ["loop", "again", "skipped", "lost"]      # one wrong step shows it, whoever plays
const SHORTER := 15       # seconds for making the steps of one player shorter. In a long game every try plays weeks again
const USED := 6            # so many players have to do what a product opens before anything is said about it
const REOPEN := 5          # everybody closes the game and opens it again after the first level and then each time after so many
const MOST := 0.8          # so many of the players have to show it
const PILE := 10.0         # times the price of the next thing to buy
const WAITS := 6          # rounds for the money of a door, and so many times the usual step is
const WAITS_TIMES := 4.0  # a chore and no longer a little saving up
const PILE_MARKS := 5      # milestones in a row
const BURST := 14          # tries of an exploiter between two stretches of normal play
var o := {"adapter": "res://botcrowd_goals.gd", "n": "8", "seed": "1", "actions": "600", "goals": ",".join(GOALS), "out": "res://botcrowd_out/goals", "repairs": "yes", "replay": "", "minutes": "4"}
var a: Object
var changes := {}
var _until := INF              # minutes= are over
var _unchecked := {}           # products that nobody had the time to try
var _unused := {}              # products that open something, and too few did it: {product: [how many did, of, what it opens]}
var _searching := false      # while repair() tries values
var begun := false
var _shortened := 0          # milliseconds spent on that for all findings
var _cut := false            # the last _least() ran out of time

## The game runs in a second process with a save folder of its own. Afterwards another new process plays the steps of every finding again.
func _initialize() -> void:
	if "worker=yes" in OS.get_cmdline_user_args():
		return
	_options()
	# A folder for each run: another test may play beside this one, and both save.
	var home := ProjectSettings.globalize_path(o.out if "botcrowd_out" in o.out else "res://botcrowd_out/goals").path_join("userdata")
	DirAccess.make_dir_recursive_absolute(home)
	FileAccess.open(home.get_base_dir().path_join(".gdignore"), FileAccess.WRITE).close()
	OS.set_environment("BOTCROWD", "1")
	for key: String in ["XDG_DATA_HOME", "APPDATA"] + (["HOME"] if OS.get_name() == "macOS" else []):
		OS.set_environment(key, home)
	var code := _again([])
	var dir := ProjectSettings.globalize_path(o.out)
	if code == 0 and o.replay == "" and FileAccess.file_exists(dir.path_join("goals.json")):
		code = _again(["replay=" + dir.path_join("goals.json"), "final=yes"])
	quit(code)

func _again(more: Array) -> int:
	var said := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/goals.gd", "--", "worker=yes"] + Array(OS.get_cmdline_user_args()) + more, said, true)
	print(str(said[0]).strip_edges())
	return code

func _options() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]

func _process(_delta: float) -> bool:      # on the first frame, when the game's autoloads are ready
	if not "worker=yes" in OS.get_cmdline_user_args():
		return true
	if begun:      # a script error ended the last try. Without this it would begin again on every frame
		quit(1)
		return true
	begun = true
	_options()
	_connect()
	if a == null or not a.has_method("left_out"):
		printerr("BOTCROWD needs adapter= with a script that extends BotcrowdGoalsAdapter")
		quit(1)
		return true
	if o.replay != "":
		quit(_replay())
		return true
	var t0 := Time.get_ticks_msec()
	_until = t0 + float(o.minutes) * 60000.0
	# Three lives show how slow this adapter is. Below 4 players of each kind nothing can be said about prices.
	var wanted := int(o.n)
	for skill: String in SKILLS:
		live("player", skill, 0)
	var life := (Time.get_ticks_msec() - t0) / 3000.0
	var groups: int = (o.goals.split(",", false).size() + 1) * SKILLS.size()
	o.n = str(clampi(int(float(o.minutes) * 60.0 / 2.0 / maxf(0.001, life * groups)), mini(4, wanted), wanted))      # half of the time: products and repairs need the rest
	if int(o.n) < wanted:
		print("BOTCROWD one player takes %.1f seconds here, so %d instead of %d of each kind play. goals_draft.gd check= says what is slow" % [life, int(o.n), wanted])
	var found := look(int(o.n), true)
	found.unchecked = _unchecked.keys()
	found.unused = _unused
	found.slow = [int(o.n), wanted] if int(o.n) < wanted else []
	for f: Dictionary in found.findings:
		shorten(f)
		if o.repairs == "yes" and Time.get_ticks_msec() > _until:
			f.no_time = true
		elif o.repairs == "yes":
			repair(f, found.findings)
	found.seconds = (Time.get_ticks_msec() - t0) / 1000.0
	var dir := ProjectSettings.globalize_path(o.out)
	DirAccess.make_dir_recursive_absolute(dir)
	if FileAccess.file_exists(dir.path_join("goals.md")):
		DirAccess.remove_absolute(dir.path_join("goals.md"))      # of an earlier run
	for f: Dictionary in found.findings:
		f.erase("lives")
	var to := FileAccess.open(dir.path_join("goals.json"), FileAccess.WRITE)
	to.store_string(JSON.stringify(found))
	to.close()
	quit()
	return true

## A new adapter. Some keep the values that were turned for the next player too, and then a try would measure all tries before it.
func _connect() -> void:
	var script: GDScript = load(o.adapter) if FileAccess.file_exists(o.adapter) else null
	a = script.new() if script and script.can_instantiate() else null
	if a and "options" in a:
		a.options = o

# ---- one player ----

func start(seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	seed(seed_)
	a.new_player(rng)
	_known.clear()
	for id: String in changes:
		a.turn(id, changes[id])

## way: {} or {"pays": true} or {"gift": true}: never short of money, or {"product": id, "buys": bool}: gets this product for nothing, or never has it.
## Every action has a luck of its own. It depends on how many rounds were played and not on what was bought between them, so that two
## lives that differ in one thing only differ by that thing.
func live(goal: String, skill: String, i: int, way := {}) -> Dictionary:
	var one := "%s/%s/%s/%d" % [o.seed, goal, skill, i]
	var life := {"goal": goal, "skill": skill, "player": i, "seed": hash(one), "trace": [], "marks": [], "flow": {}, "seen": {}, "shown": [], "effort": 0, "since": 0, "stuck": "", "free": {}, "door": {}}
	var rng := RandomNumberGenerator.new()
	start(life.seed)
	var eye := Eye.new(a)
	var order: Array = a.order()
	var mood := {"burst": 0, "calm": 0, "last": "", "pairs": {}, "tries": {}, "ids": {}, "kinds": {}}
	var small := 0      # actions since the last round
	for step in maxi(int(o.actions), 40 * order.size()):
		if way.get("gift", false):
			for c: String in a.purse():
				a.give(c, maxf(0.0, 1e7 - a.purse()[c]))
		var list: Array = a.actions()
		for x: Dictionary in list:
			mood.ids[x.id] = x
			if way.has("product") and not x.kind in ["buy", "leave", "wait"]:
				life.get_or_add("offered", {})[x.id] = true
				if x.get("open", true):
					life.get_or_add("could", {})[x.id] = true
			_products[x.id] = x
		rng.seed = hash("%s/%d/%d" % [one, life.effort, small])
		var x: Dictionary = {}
		var using := false
		if way.has("product"):
			if way.buys and life.marks.size() >= way.get("from", 0) and mood.get("tried", -1) < life.effort:      # every time it is sold, once in a round
				for y: Dictionary in list:
					if y.id == way.product:
						mood.tried = life.effort
						x = _lend(y, life, small)
			for k: Array in way.get("kept", []):      # the other one has the same money
				if k[0] == life.effort and k[1] == small and not mood.get("lent", -1) == life.effort:
					mood.lent = life.effort
					a.give(k[2], k[3])
			list = list.filter(func(y: Dictionary) -> bool: return y.id != way.product and not (way.alone and y.kind == "buy" and y.get("helps", true)))
		if x.is_empty() and way.has("product") and life.has("bought") and mood.get("opened", -1) < life.effort:      # and what it opens is done, once in a round
			for y: Dictionary in list:
				if y.id in _products[way.product].get("opens", []) and y.get("open", true):
					mood.opened = life.effort
					x = y
					using = true
					break
		while x.is_empty() and mood.get("use", []):      # what they just got wants to be used
			var id: String = mood.use.pop_front()
			for y: Dictionary in list:
				if y.id == id and y.get("open", true):
					x = y
					using = true
		if x.is_empty() and goal == "player" and way.is_empty() and life.marks.size() % REOPEN == 1 and mood.get("left", -1) != life.marks.size():
			for y: Dictionary in list:
				if y.kind == "leave" and y.get("open", true):
					mood.left = life.marks.size()
					x = y
					using = true      # an extra step: the luck of the others stays as it was
					break
		if x.is_empty():
			x = pick(goal, SKILLS[skill].slips, list, mood, way.get("pays", false), rng)
		if x.is_empty():      # nothing left to do
			if life.marks.size() < order.size():
				life.door = _key()
				life.stuck = str(order[life.marks.size()])
			break
		var luck := rng.randi() if not x.kind in ["play", "wait"] else hash("%s/round/%d" % [one, life.effort])
		var purse := _purse()
		eye.leaving(x)
		var did := _do(x, skill, luck)
		if did and (using or x.kind == "buy"):
			mood.get_or_add("use", []).append_array(_opened(list, ["choose", "sell"] if way.has("product") and using else ["choose"]))
		if did and x.kind == "claim":
			life.get_or_add("got", {})[x.id] = true
		if x.id == way.get("product", ""):
			if not did:
				_back(x, purse, life, small)
				continue
			if not life.has("bought"):
				life.bought = life.effort
				life.bought_at = life.trace.size()
		life.trace.append([x.id, x.kind, luck])
		small += int(x.id != way.get("product", "") and not using)      # what was given to them must not move the luck of what follows
		var now := _purse()
		for c: String in now:
			var d: float = now[c] - purse.get(c, 0.0)
			if d:
				var flow: Array = life.flow.get_or_add(c, {}).get_or_add(x.id, [0.0, 0.0])
				flow[0 if d > 0.0 else 1] += absf(d)
				if d > 0.0:
					var each: Array = life.get_or_add("pays", {}).get_or_add("%s %s %s" % ["late" if life.marks.size() * 2 >= order.size() else "early", c, x.id], [0.0, 0])
					each[0] += d
					each[1] += 1
		_learn(mood, x, purse, now)
		for c: String in now:
			if x.get("pay", "") != "money" and now[c] > purse.get(c, 0.0):
				life.free[c] = life.free.get(c, 0.0) + now[c] - purse.get(c, 0.0)
		for f: Dictionary in eye.look(x, life.trace.size(), did):
			f.step = life.trace.size()
			life.shown.append(f)
		if x.kind in ["play", "wait"]:
			life.waits = life.get("waits", 0) + int(_closed(list, purse))
			life.effort += 1
			life.since += 1
			small = 0
		var done := 0
		for m in a.reached():
			done += int(m in order)
		while life.marks.size() < done:
			life.marks.append({"effort": life.effort, "since": life.since, "purse": now.duplicate(), "next": _next_price(a.actions(), _purse()), "at": life.trace.size(), "waits": life.get("waits", 0)})
			life.waits = 0
			life.since = 0
			life.free = {}
		if done >= order.size():
			break
		if life.since > 3 * a.patience():
			life.stuck = str(order[life.marks.size()])
			life.door = _key()
			break
	return life

## What can be done now and could not be done before.
func _opened(before: Array, kinds: Array) -> Array:
	var was := before.filter(func(y: Dictionary) -> bool: return y.get("open", true)).map(func(y: Dictionary) -> String: return y.id)
	return a.actions().filter(func(y: Dictionary) -> bool: return y.kind in kinds and y.get("open", true) and not y.id in was).map(func(y: Dictionary) -> String: return y.id)

## Money for one thing, if the game sells it now. Otherwise the money goes back.
func _lend(y: Dictionary, life: Dictionary, small: int) -> Dictionary:
	var before := _purse()
	a.give(y.get("pay", ""), float(y.get("price", 0.0)))
	for z: Dictionary in a.actions():
		if z.id == y.id and z.get("open", true):
			return z
	_back(y, before, life, small)
	return {}

## Not every game can take money away. What stays is written down, and who is compared with this player gets it too.
func _back(x: Dictionary, before: Dictionary, life: Dictionary, small: int) -> void:
	var c: String = x.get("pay", "")
	a.give(c, before.get(c, 0.0) - a.purse().get(c, 0.0))
	var more: float = a.purse().get(c, 0.0) - before.get(c, 0.0)
	if more > 0.0:
		life.get_or_add("kept", []).append([life.effort, small, c, more])

## The key to the next level. Many games list all keys, and close those that are too expensive: then money shows which one it is.
func _key() -> Dictionary:
	var list: Array = a.actions()
	var key := _door(list.filter(func(x: Dictionary) -> bool: return x.get("open", true)))
	if key.is_empty():
		for c: String in a.purse():
			a.give(c, 1e7)
		key = _door(a.actions().filter(func(x: Dictionary) -> bool: return x.get("open", true)))
	return key if key else _door(list)

## What nobody gets on without, if it is on offer and not bought yet.
## Is money the only thing between this player and the next level?
func _closed(list: Array, purse: Dictionary) -> bool:
	if list.any(func(x: Dictionary) -> bool: return x.kind == "play" and x.get("new", false) and x.get("open", true)):
		return false
	return list.any(func(x: Dictionary) -> bool: return x.kind == "buy" and x.get("needed", false) and x.get("pay", "") != "money" and float(x.get("price", 0.0)) > purse.get(x.get("pay", ""), 0.0))

static func _door(list: Array) -> Dictionary:
	for x: Dictionary in list:
		if x.kind == "buy" and x.get("needed", false):
			return x
	return {}

## Players remember what a round brought, and do not sell for ever.
static func _learn(mood: Dictionary, x: Dictionary, before: Dictionary, now: Dictionary) -> void:
	if x.kind == "sell":
		mood.sells = mood.get("sells", 0) + 1
	if x.kind in ["play", "wait"]:
		mood.sells = 0
	if x.kind == "play":
		var got: Dictionary = mood.get_or_add("gains", {}).get_or_add(x.id, {"n": 0})
		got.n += 1
		for c: String in now:
			got[c] = got.get(c, 0.0) + now[c] - before.get(c, 0.0)

func _do(x: Dictionary, skill: String, luck: int) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = luck
	seed(luck)
	return a.act(x.id, Personas.ALL[skill].merged(SKILLS[skill]), rng)

## Who saves tries the rounds they can play, and then stays with the one that brings most.
static func _best(rounds: Array, mood: Dictionary, currency: String) -> Array:
	if rounds.size() < 2:
		return rounds
	var some := [rounds[-1]]
	for k in 5:
		var x: Dictionary = rounds[k * (rounds.size() - 1) / 4]
		if not x in some:
			some.append(x)
	var best := -INF
	var out := []
	for x: Dictionary in some:
		var got: Dictionary = mood.get("gains", {}).get(x.id, {"n": 0})
		if got.n == 0:
			return [x]
		if got.get(currency, 0.0) / got.n > best:
			best = got.get(currency, 0.0) / got.n
			out = [x]
	return out

## For each currency the price of the cheapest useful thing that is on offer. People who save for a key are not rich.
static func _next_price(list: Array, purse: Dictionary) -> Dictionary:
	var out := {}
	var door := _door(list.filter(func(x: Dictionary) -> bool: return x.get("open", true)))
	if door.is_empty() and not list.any(func(x: Dictionary) -> bool: return x.kind == "play" and x.get("new", false) and x.get("open", true)):
		for x: Dictionary in list:      # a key that is closed because it is too expensive
			if x.kind == "buy" and x.get("needed", false) and x.get("pay", "") != "money" and float(x.get("price", 0.0)) > purse.get(x.get("pay", ""), 0.0) and (door.is_empty() or float(x.price) < float(door.price)):
				door = x
	for x: Dictionary in list:
		if x.kind == "buy" and x.get("helps", true) and float(x.get("price", 0.0)) > 0.0:
			out[x.pay] = minf(out.get(x.pay, INF), float(x.price))
	if door and out.has(door.get("pay", "")):
		out[door.pay] = maxf(out[door.pay], float(door.get("price", 0.0)))
	return out

## What does this player do next? The goal decides what, the skill how often something else happens by mistake.
func pick(goal: String, slips: float, list: Array, mood: Dictionary, pays: bool, rng: RandomNumberGenerator) -> Dictionary:
	var purse: Dictionary = a.purse()
	var can := list.filter(func(x: Dictionary) -> bool: return x.get("open", true) and (pays if x.get("pay", "") == "money" else float(x.get("price", 0.0)) <= purse.get(x.get("pay", ""), 0.0) or float(x.get("price", 0.0)) <= 0.0))
	if can.is_empty() and goal != "exploiter":
		return {}
	# Who looks for loopholes does not take every reward at once: some wait until something else was tried with them. Not in front of a closed door.
	if goal == "exploiter" and mood.burst <= 0 and can.any(func(x: Dictionary) -> bool: return x.kind == "play" and x.get("new", false)):
		can = can.filter(func(x: Dictionary) -> bool: return x.kind != "claim" or not mood.get_or_add("later", {}).get_or_add(x.id, rng.randf() < 0.5))
	var of := func(kind: String) -> Array: return can.filter(func(x: Dictionary) -> bool: return x.kind == kind)
	var any := func(some: Array) -> Dictionary: return some[rng.randi() % some.size()] if some else {}
	if goal == "exploiter":
		# Short stretches of everything but playing: pairs that were never tried first, also what the game does not offer any more.
		if mood.burst > 0:
			mood.burst -= 1
			var all: Array = mood.ids.values().filter(func(x: Dictionary) -> bool: return not x.kind in ["play", "wait"] and x.get("pay", "") != "money")
			if all:
				# What belongs to the same thing: pin:3 after letter:3, sell:fish after buy:fish.
				var same := can.filter(func(y: Dictionary) -> bool: return ":" in y.id and ":" in mood.last and y.id != mood.last and y.id.get_slice(":", 1) == mood.last.get_slice(":", 1) and y in all)
				if same and rng.randf() < 0.5:
					var z: Dictionary = any.call(same)
					mood.pairs[[mood.last, z.id]] = true
					mood.last = z.id
					return z
				var fresh := all.filter(func(x: Dictionary) -> bool: return not mood.pairs.has([mood.last, x.id]))
				var x: Dictionary = any.call(fresh if fresh and rng.randf() < 0.6 else can.filter(func(y: Dictionary) -> bool: return y in all) if rng.randf() < 0.7 else all)
				if x.is_empty():
					x = any.call(all)
				mood.pairs[[mood.last, x.id]] = true
				mood.last = x.id
				return x
		if can.is_empty():
			return {}
		mood.calm += 1
		if mood.calm >= 6:
			mood.calm = 0
			mood.burst = BURST
	elif goal == "lazy":
		var skips: Array = of.call("skip")
		if skips and rng.randf() < 0.8:
			return any.call(skips)
		var free := can.filter(func(x: Dictionary) -> bool: return x.kind in ["claim", "ad"])
		if free and rng.randf() < 0.8:
			return any.call(free)
		var old: Array = of.call("play").filter(func(x: Dictionary) -> bool: return not x.get("new", false))
		if old and rng.randf() < 0.3:
			return old[0]
	if rng.randf() < slips:
		var odd := can.filter(func(x: Dictionary) -> bool: return not x.kind in ["sell", "skip", "wait", "leave"])
		if odd:
			return any.call(odd)
	# In front of a closed door people save for what opens it, and take what is free, ads too. They do not spend it on something else.
	if not list.any(func(x: Dictionary) -> bool: return x.kind == "play" and x.get("new", false) and x.get("open", true)):
		var doors := list.filter(func(x: Dictionary) -> bool: return x.kind == "buy" and x.get("needed", false))
		if doors:
			for some: Array in [can.filter(func(x: Dictionary) -> bool: return x in doors), can.filter(func(x: Dictionary) -> bool: return x.get("pay", "") == "money" and x.get("helps", true)), of.call("claim"), of.call("ad"), of.call("sell") if mood.get("sells", 0) < 5 else [], _best(of.call("play"), mood, str(doors[0].get("pay", ""))), of.call("wait")]:
				if some:
					return some[0]
	var buys: Array = of.call("buy").filter(func(x: Dictionary) -> bool: return x.get("helps", true))
	if goal == "lazy" and list.any(func(x: Dictionary) -> bool: return x.kind == "skip"):      # saves for it
		buys = buys.filter(func(x: Dictionary) -> bool: return x.get("needed", false))
	if buys:
		buys.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x.get("price", 0.0)) < float(y.get("price", 0.0)))
		return buys[0]
	for some: Array in [of.call("claim"), of.call("play").filter(func(x: Dictionary) -> bool: return x.get("new", false)), of.call("play"), of.call("wait")]:
		if some:
			return some[0] if some[0].kind != "play" or some[0].get("new", false) else some[-1]
	return any.call(can)

## Looks at every action and says at once what must never happen: money from nothing, a reward given again, something skipped.
class Eye:
	var a: Object
	var places := {}      # what the game looked like, without money: [purse, number of the step], since the last round
	var given := {}
	var told := {}
	var gaps := 0
	var passed := 0
	var jumped := ""      # a gap often shows only when the next level is passed: then the last skip made it
	var purse := {}
	var before := 0

	func _init(adapter: Object) -> void:
		a = adapter
		_here(0)

	func _here(step: int) -> void:
		purse = a.purse().duplicate()
		before = hash(a.state())
		places = {before: [[purse, step]]}

	var kept: Variant = null

	## Before the game is closed: what does this player have?
	func leaving(x: Dictionary) -> void:
		kept = null
		if x.kind == "leave":
			var s: Variant = a.state()
			kept = [a.purse().duplicate(), s.duplicate(true) if s is Dictionary or s is Array else s, a.reached().duplicate()]

	## The first thing that is less than it was, "" if nothing is. More is fine: a present for coming back.
	static func less(was: Variant, now: Variant, at := "") -> String:
		var n := was is int or was is float
		if n and (now is int or now is float):
			return at if now < was - 0.000001 else ""
		if was is bool and now is bool:
			return at + "?" if was and not now else ""
		if typeof(was) != typeof(now):
			return at if was != null else ""
		if was is Dictionary:
			for k: Variant in was:
				var path := "%s.%s" % [at, k] if at else str(k)
				var l := less(was[k], now[k], path) if now.has(k) else path
				if l != "":
					return l
		elif was is Array:
			if now.size() < was.size():
				return at
			for i in was.size():
				var l := less(was[i], now[i], "%s[%d]" % [at, i])
				if l != "":
					return l
		elif was is String or was is StringName:
			return at if str(was) != "" and str(now) == "" else ""
		return ""

	func look(x: Dictionary, step: int, did := true) -> Array:
		var out := []
		if did and kept != null:
			var l := less(kept[0], a.purse())
			l = l if l else less(kept[2], a.reached(), "levels passed")
			l = l if l else less(kept[1], a.state(), "" if kept[1] is Dictionary else "state")
			if l != "":
				_tell(out, "lost", l.trim_suffix("?"), [x.id], -1, "mark" if l.ends_with("?") else "")
		var now: Dictionary = a.purse().duplicate()
		var key := hash(a.state())
		var better := richer(now, purse)
		if did and (better or key != before):
			# It is given again only if the game gave something. Money alone, or money paid back, is a case for the loop below.
			var name_ := "%s/%d" % [x.id, a.day()] if x.has("limit") else str(x.id)
			if x.get("once") is String:      # several ways to the same reward
				name_ = x.once
			if x.kind in ["claim", "ad"] and (x.get("once", false) or x.has("limit")):
				given[name_] = given.get(name_, 0) + 1
				if given[name_] > (1 if x.get("once", false) else int(x.limit)):
					_tell(out, "again", x.id, [x.id])
		var order: Array = a.order()
		var have: Array = a.reached()
		var last := -1
		for m in have:
			last = maxi(last, order.find(m))
		var missing := order.slice(0, last + 1).filter(func(m: Variant) -> bool: return not m in have)
		if x.kind == "skip" and key != before:
			jumped = x.id
		if missing.size() > gaps:      # only the action that made the gap
			var who: String = jumped if jumped else x.id
			_tell(out, "skipped", who, [who], -1, str(missing[-1]))
		elif have.size() > passed and x.kind != "skip":      # the next one was passed the usual way: an earlier skip has nothing to do with what comes now
			jumped = ""
		gaps = missing.size()
		passed = have.size()
		if x.kind in ["play", "wait", "ad"]:
			_here(step)
			return out
		for old: Array in places.get(key, []):
			if richer(now, old[0]):
				_tell(out, "loop", "", [x.id], old[1])
				break
		places.get_or_add(key, []).append([now, step])
		purse = now
		before = key
		return out

	func _tell(out: Array, kind: String, where: String, ids: Array, from := -1, what := "") -> void:
		if told.has(kind + where + str(ids)):
			return
		told[kind + where + str(ids)] = true
		out.append({"kind": kind, "where": where, "from": from, "what": what})

	## More of one kind of money and less of none.
	static func richer(now: Dictionary, old: Dictionary) -> bool:
		var more := false
		for c: String in now:
			var d: float = now[c] - old.get(c, 0.0)
			if d < -0.000001:
				return false
			more = more or d > 0.000001
		for c: String in old:
			if not now.has(c) and old[c] > 0.000001:
				return false
		return more

# ---- many players ----

func look(n: int, goals: bool) -> Dictionary:
	var lives := []
	for goal: String in (Array(o.goals.split(",", false)) if goals else []) + ["player"]:
		for skill: String in SKILLS:
			for i in n:
				lives.append(live(goal, skill, i))
	var out := []
	var at_once := {}
	for life: Dictionary in lives:
		for s: Dictionary in life.shown:
			var where: String = s.where
			if s.kind == "loop":      # named by what it is made of
				var ids := {}
				for t: Array in life.trace.slice(s.from, life.trace.size()):
					ids[t[0]] = true
				var small := _loop_of(life, s)
				if small.is_empty():
					continue
				where = small.where
				s.kind = small.kind
				life.get_or_add("circles", {})[where] = small.steps
			var f: Dictionary = at_once.get_or_add(s.kind + "/" + where, {"kind": s.kind, "where": where, "by": {}, "lives": [], "what": {}})
			if s.what:
				f.what[s.what] = true
			if not life in f.lives:
				f.lives.append(life)
				f.by[life.goal] = f.by.get(life.goal, 0) + 1
	# One cause, one finding: a circle around a gift that is given again is no second mistake.
	for f: Dictionary in at_once.values():
		# Nor is the mark "was taken" that is forgotten when the game is closed.
		if f.kind == "lost" and f.what.has("mark") and at_once.values().any(func(other: Dictionary) -> bool: return other.kind == "again"):
			continue
		var parts: Array = Array(f.where.split(" + "))
		if not at_once.values().any(func(other: Dictionary) -> bool: return other != f and f.kind in ["loop", "again"] and other.kind in ["loop", "again"] and (other.where != f.where or other.kind == "again" and f.kind == "loop") and Array(other.where.split(" + ")).all(func(p: String) -> bool: return p in parts)):
			out.append(f)
	out.append_array(_money(lives, n))
	for f: Dictionary in out:
		f.bots = f.lives.size()
		f.of = lives.size() if f.kind in AT_ONCE else f.get("of", 0)
	var flow := {}
	for life: Dictionary in lives:
		for c: String in life.flow:
			for id: String in life.flow[c]:
				var sum: Array = flow.get_or_add(c, {}).get_or_add(id, [0.0, 0.0])
				for k in 2:
					sum[k] += life.flow[c][id][k] / lives.size()
	var tried := {}
	for life: Dictionary in lives:
		for t: Array in life.trace:
			tried[t[0]] = true
	start(1)
	var did := {}
	for life: Dictionary in lives:
		did.get_or_add(life.goal, []).append("%x" % hash(life.trace))
	# What one sale or reward brings, and who got which reward at all, for again.gd.
	var pays := {}
	var claims := {}
	for life: Dictionary in lives:
		for k: String in life.get("pays", {}):
			var each: Array = pays.get_or_add(k, [0.0, 0])
			each[0] += life.pays[k][0]
			each[1] += life.pays[k][1]
		for id: String in life.get("got", {}):
			claims[id] = claims.get(id, 0) + 1
	# How the players without a goal get on, for again.gd: who gets through each level, after how many rounds, with how much money.
	var usual: Array = lives.filter(func(l: Dictionary) -> bool: return l.goal == "player")
	var pace := []
	for k in a.order().size():
		var there := usual.filter(func(l: Dictionary) -> bool: return l.marks.size() > k)
		if there.is_empty():
			break
		var half := func(list: Array) -> float:
			list.sort()
			return float(list[list.size() / 2])
		var purse := {}
		for c: String in there[0].marks[k].purse:
			purse[c] = half.call(there.map(func(l: Dictionary) -> float: return float(l.marks[k].purse.get(c, 0.0))))
		pace.append({"level": str(a.order()[k]), "share": float(there.size()) / usual.size(), "effort": half.call(there.map(func(l: Dictionary) -> float: return float(l.marks[k].effort))), "purse": purse})
	return {"findings": out, "pace": pace, "did": did, "flow": flow, "lives": lives.size(), "played": str(lives.map(func(l: Dictionary) -> Array: return [l.trace, l.flow, l.marks])).sha1_text(), "tried": tried.keys(), "offered": _products.keys(), "far": lives.map(func(l: Dictionary) -> int: return l.marks.size()).max(), "order": a.order().map(func(x: Variant) -> String: return str(x)),      # a number would come back from the file as 35.0
		"claims": claims, "pays": pays, "left_out": a.left_out()}

## Most players without a goal never got to the end. Why, the money does not say.
func _stopped(r: Dictionary) -> String:
	var k: int = r.pace.size()
	while k > 0 and r.pace[k - 1].share < 0.5:
		k -= 1
	return "most players without a goal stopped at %s, level %d of %d. Look there before you believe the rest." % [r.order[k], k + 1, r.order.size()] if k < r.order.size() and r.pace.size() > 0 else ""

## The smallest circle inside a loop: which actions are really needed? {kind, where}
func _loop_of(life: Dictionary, s: Dictionary) -> Dictionary:
	var end := _shown_at(life, s)
	var prefix: Array = life.trace.slice(0, s.from)
	var circle: Array = life.trace.slice(s.from, end)
	var gains := func(some: Array) -> bool:
		_play(life, prefix)
		var p := _purse()
		var k := hash(a.state())
		for t: Array in some:
			_do({"id": t[0]}, life.skill, t[2])
		return not some.is_empty() and hash(a.state()) == k and Eye.richer(a.purse(), p)
	if not gains.call(circle):
		return {}
	circle = _least(circle, gains)
	var ids := []
	for t: Array in circle:
		if not t[0] in ids:
			ids.append(t[0])
	ids.sort()
	return {"kind": "loop", "where": " + ".join(ids), "steps": prefix + circle}

func _shown_at(life: Dictionary, s: Dictionary) -> int:
	start(life.seed)
	var eye := Eye.new(a)
	for k in life.trace.size():
		var t: Array = life.trace[k]
		var x := _find(t)
		var did := _do(x, life.skill, t[2])
		for f: Dictionary in eye.look(x, k + 1, did):
			if f.kind == s.kind and f.from == s.from:
				return k + 1
	return life.trace.size()

func _find(t: Array) -> Dictionary:
	for x: Dictionary in a.actions():
		_known[x.id] = x
	return _known.get(t[0], {"id": t[0], "kind": t[1]})
var _known := {}         # what this player has been offered so far
var _products := {}      # what anybody has been offered

func _purse() -> Dictionary:      # a copy: an adapter may hand out the dictionary of the game itself
	return a.purse().duplicate()

func _play(life: Dictionary, trace: Array) -> void:
	start(life.seed)
	for t: Array in trace:
		_do({"id": t[0]}, life.skill, t[2])

## Takes away parts as long as it still shows, first large ones, then single steps until none can go.
func _least(steps: Array, shows: Callable) -> Array:
	var end := Time.get_ticks_msec() + SHORTER * 1000
	_cut = false
	var size := maxi(1, steps.size() / 2)
	while true:
		var k := 0
		var less := false
		while k < steps.size():
			if Time.get_ticks_msec() > end:
				_cut = true      # shorter would be nicer, but it is shown
				return steps
			var rest := steps.slice(0, k) + steps.slice(k + size)
			if shows.call(rest):
				steps = rest
				less = true
			else:
				k += size
		if size > 1:
			size = maxi(1, size / 2)
		elif not less:
			return steps
	return steps

## The four findings that need many players. Only people without a goal count here: who never spends proves nothing about prices.
func _money(lives: Array, n: int) -> Array:
	var out := []
	var people := lives.filter(func(l: Dictionary) -> bool: return l.goal == "player")
	start(1)
	var order: Array = a.order()
	# Where do most of them get stuck? Would money change it, and can only real money bring it?
	var stuck := {}
	for l: Dictionary in people:
		if l.stuck:
			stuck.get_or_add(l.stuck, []).append(l)
	for m: String in stuck:
		var k := order.map(func(x: Variant) -> String: return str(x)).find(m)
		var there := people.filter(func(l: Dictionary) -> bool: return l.marks.size() >= k)
		if there.size() < maxi(4, n) or stuck[m].size() < MOST * there.size():
			continue
		var passes := func(way: Dictionary) -> float:
			var other := there.map(func(l: Dictionary) -> Dictionary: return live("player", l.skill, l.player, way))
			return float(other.filter(func(l: Dictionary) -> bool: return l.marks.size() > k and l.marks[k].since <= 2 * a.patience()).size()) / other.size()
		var paid: bool = passes.call({"pays": true}) >= MOST
		# A shop for tests may refuse every real payment. Then it is enough that only real money is asked for.
		if stuck[m].filter(func(l: Dictionary) -> bool: return l.door.get("pay", "") == "money").size() >= MOST * stuck[m].size():
			paid = true
		if not paid and passes.call({"gift": true}) < MOST:
			continue      # not the money: the level itself is too hard, see run.gd
		# Who would have it some day without paying is short of money. Who never would stands in front of a wall.
		var slow: int = stuck[m].filter(func(l: Dictionary) -> bool: return l.door and l.door.get("pay", "") != "money" and l.free.get(l.door.pay, 0.0) * 100.0 * a.patience() > float(l.door.get("price", 0.0)) * maxi(1, l.since)).size()
		out.append({"kind": "wall" if paid and slow < 0.5 * stuck[m].size() else "short", "where": m, "lives": stuck[m], "by": {"player": stuck[m].size()}, "of": there.size()})
	# They get on in the end, but play old levels again and again until the money is enough.
	var steps := []
	for l: Dictionary in people:
		for mark: Dictionary in l.marks:
			steps.append(mark.since)
	steps.sort()
	for k in order.size():
		for skill: String in [""] + SKILLS.keys():      # everybody, or only the weak ones, who earn less in each round
			var there := people.filter(func(l: Dictionary) -> bool: return l.marks.size() > k and skill in ["", l.skill])
			var tired := there.filter(func(l: Dictionary) -> bool: return l.marks[k].waits >= WAITS and l.marks[k].waits >= WAITS_TIMES * steps[steps.size() / 2])
			if there.size() < maxi(3, n) or tired.size() < MOST * there.size() or out.any(func(f: Dictionary) -> bool: return f.where == str(order[k])):
				continue
			var rounds := tired.map(func(l: Dictionary) -> int: return l.marks[k].waits)
			rounds.sort()
			out.append({"kind": "short", "where": str(order[k]), "lives": tired, "by": {"player": tired.size()}, "of": there.size(), "waits": rounds[rounds.size() / 2], "usual": steps[steps.size() / 2], "only": skill})
	# Money that nobody can use: far more than the next thing costs, or nothing left to buy, for several milestones.
	start(1)
	var kinds := {}      # also money that only comes later
	for l: Dictionary in people:
		for mark: Dictionary in l.marks:
			kinds.merge(mark.purse)
	for c: String in kinds:
		var rich := []
		var first := INF
		for l: Dictionary in people:
			var row := 0
			var price := 0.0
			for k in l.marks.size():
				var mark: Dictionary = l.marks[k]
				price = mark.next.get(c, price)
				row = row + 1 if price > 0.0 and mark.purse.get(c, 0.0) > PILE * price else 0
				if row == PILE_MARKS:
					rich.append(l)
					first = minf(first, k - PILE_MARKS + 1)
					break
		if rich.size() >= MOST * people.size():
			out.append({"kind": "piles", "where": c, "lives": rich, "by": {"player": rich.size()}, "of": people.size(), "since": str(order[int(first)])})
	if _searching:
		return out      # every product with and without it takes long, and only the last word on a value needs it
	# A product that changes nothing: the same lives with it, for nothing, and without it.
	var products := _products.keys().filter(func(id: String) -> bool: return _products[id].kind == "buy" and _products[id].get("pay", "") != "money")
	for id: String in products:
		if not _products[id].get("helps", true) or _products[id].get("needed", false):
			continue
		if Time.get_ticks_msec() > _until:
			_unchecked[id] = true
			continue
		for from: int in [0, order.size() * 2 / 3]:      # from the start, and only late in the game
			var pairs := 0
			var same := 0
			var some := []
			var others := []
			for alone: bool in [true, false]:      # with everything else, and as the only thing in the shop: else nobody needs it who is rich or stuck
				for i in maxi(n, 4):
					for skill: String in SKILLS:
						if Time.get_ticks_msec() > _until:
							_unchecked[id] = true
							break
						if pairs >= 6 and same < 0.6 * pairs:
							break      # it changes a lot
						var b := live("player", skill, i, {"product": id, "buys": true, "alone": alone, "from": from})
						if b.has("bought") and b.effort - b.bought >= 5:      # time enough to help
							pairs += 1
							some.append(b)
							others.append(live("player", skill, i, {"product": id, "buys": false, "alone": alone, "kept": b.get("kept", [])}))
							same += int(_path(b) == _path(others[-1]))
				if same < 0.95 * pairs:
					break
			if pairs >= 20 and same >= 0.95 * pairs:
				var opens := _opens(id, some, others)
				if opens:      # only those who did what it opens can say whether it helps
					var used := range(some.size()).filter(func(k: int) -> bool: return some[k].trace.any(func(s: Array) -> bool: return s[0] in opens))
					if used.size() < USED:
						_unused[id] = [used.size(), some.size(), opens]
						break
					if used.filter(func(k: int) -> bool: return _path(some[k]) == _path(others[k])).size() < 0.95 * used.size():
						break
				out.append({"kind": "useless", "where": id, "lives": some, "by": {"player": some.size()}, "of": pairs}.merged({"since": str(order[from])} if from else {}))
				break
	return out

## What can only be done with this product: what the adapter says, and what only those could do who had it.
func _opens(id: String, with: Array, without: Array) -> Array:
	var out: Array = Array(_products[id].get("opens", [])).duplicate()
	for what: String in ["offered", "could"]:
		var before := {}
		for l: Dictionary in without:
			before.merge(l.get(what, {}))
		for l: Dictionary in with:
			for x: String in l.get(what, {}):
				if not before.has(x) and not x in out:
					out.append(x)
	return out

## What happened when, and how much money there was. A product that helps anybody changes this.
static func _path(l: Dictionary) -> Array:
	return l.marks.map(func(m: Dictionary) -> Array: return [m.effort, m.purse]) + [l.effort]

# ---- the shortest steps, and other values ----

## Does this finding show after these steps? For money that is short or a wall: the next players are as stuck there as the first ones.
func shows(f: Dictionary, life: Dictionary, steps: Array) -> bool:
	if f.has("waits"):
		start(life.seed)
		var rounds := 0
		var passed := 0
		for t: Array in steps:
			var closed: bool = t[1] in ["play", "wait"] and _closed(a.actions(), _purse())
			_do({"id": t[0]}, life.skill, t[2])
			rounds += int(closed)
			if a.reached().size() > passed:
				if str(a.reached()[-1]) == f.where:
					return rounds >= WAITS
				passed = a.reached().size()
				rounds = 0
		return false
	if f.kind in AT_ONCE:
		start(life.seed)
		var eye := Eye.new(a)
		var done := []
		var been := {hash(a.state()): [[_purse(), 0]]}
		for t: Array in steps:
			var x := _find(t)
			eye.leaving(x)
			var did := _do(x, life.skill, t[2])
			done.append(t)
			for s: Dictionary in eye.look(x, done.size(), did):
				if f.kind != "loop" and s.kind == f.kind and s.where == f.where and (f.kind in ["again", "lost"] or f.what.has(s.what)):
					_shown_after = done.size()
					return true
			# The circle itself: the game looks as it did, there is more money, and exactly these actions lie between.
			if x.kind in ["play", "wait", "ad"]:
				been.clear()
			var key := hash(a.state())
			for old: Array in been.get(key, []) if f.kind == "loop" else []:
				if Eye.richer(a.purse(), old[0]):
					var ids := {}
					for u: Array in done.slice(old[1]):
						ids[u[0]] = true
					var names := ids.keys()
					names.sort()
					if " + ".join(names) == f.where:
						_shown_after = done.size()
						return true
			been.get_or_add(key, []).append([_purse(), done.size()])
		return false
	if f.kind == "piles":
		start(life.seed)
		var row := 0
		var passed := 0
		var price := 0.0
		for t: Array in steps:
			_do({"id": t[0]}, life.skill, t[2])
			if a.reached().size() > passed:
				passed = a.reached().size()
				price = _next_price(a.actions(), _purse()).get(f.where, price)
				row = row + 1 if price > 0.0 and a.purse().get(f.where, 0.0) > PILE * price else 0
				if row >= PILE_MARKS:
					return true
		return false
	if f.kind == "useless":      # the same rounds after it, with it and without it
		var ends := []
		var bought := 0
		for buys: bool in [true, false]:
			_play(life, steps)
			if a.reached().size() < a.order().map(func(x: Variant) -> String: return str(x)).find(f.get("since", "")):
				return false
			for c: String in a.purse():      # both are rich, so that only the product makes a difference
				a.give(c, 1e6)
			var spent := {}
			var mood := {}
			for i in 3 * a.patience():
				for x: Dictionary in a.actions():
					if buys and x.id == f.where and x.get("open", true):
						var had := _purse()
						var list: Array = a.actions()
						if _do(x, life.skill, 1):
							bought += 1
							for c: String in had:
								spent[c] = spent.get(c, 0.0) + had[c] - a.purse().get(c, 0.0)
							for k in 5:
								var next := _opened(list, ["choose", "sell"] if k else ["choose"])      # what was bought is not sold at once
								list = a.actions()
								if next.is_empty():
									break
								_do({"id": next[0]}, life.skill, 1)
						break
				for k in 20:
					var rng := RandomNumberGenerator.new()
					rng.seed = hash("%d/%d/%d" % [life.seed, i, k])
					var x := pick("player", 0.0, a.actions().filter(func(y: Dictionary) -> bool: return y.id != f.where), mood, false, rng)
					if x.is_empty():
						break
					_do(x, life.skill, rng.randi())
					if x.kind in ["play", "wait"]:
						break
			var left := _purse()
			for c: String in left:
				left[c] = snappedf(left[c] + spent.get(c, 0.0), 0.01)
			ends.append([left, a.reached()])
		if bought == 0:
			return false
		return ends[0] == ends[1]
	_play(life, steps)
	var order: Array = a.order().map(func(x: Variant) -> String: return str(x))
	if a.reached().filter(func(m: Variant) -> bool: return str(m) in order).size() != order.find(f.where):
		return false
	var mood := {}
	for i in 3 * a.patience():      # an expert goes on from here without real money
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d/%d" % [life.seed, i])
		var x := {}
		for k in 20:
			x = pick("player", 0.0, a.actions(), mood, false, rng)
			if x.is_empty():
				break
			var had := _purse()
			_do(x, "expert", rng.randi())
			_learn(mood, x, had, _purse())
			if x.kind in ["play", "wait"]:
				break
		if f.where in a.reached().map(func(m: Variant) -> String: return str(m)):
			return false
	return true

var _shown_after := 0      # steps until shows() saw it

func shorten(f: Dictionary) -> void:
	var best := []
	var who := {}
	var first := func(l: Dictionary) -> int:      # when did this player show it?
		for x: Dictionary in l.shown:
			if x.kind == f.kind and x.where in [f.where, ""]:
				return x.step
		return l.trace.size()
	f.lives.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return first.call(x) < first.call(y))
	for l: Dictionary in f.lives.slice(0, 3):
		var steps: Array = l.get("circles", {}).get(f.where, l.trace)
		if f.has("waits"):      # the way of one player as it was: with steps left out it would only be a worse player
			for mark: Dictionary in l.marks:
				if mark.waits >= WAITS and mark.at <= steps.size() and shows(f, l, l.trace.slice(0, mark.at)):
					steps = l.trace.slice(0, mark.at)
					break
		elif f.kind in ["short", "wall"]:
			steps = steps.slice(0, l.marks[-1].at if l.marks else 0)
		if not shows(f, l, steps):
			if f.kind == "useless":
				steps = l.trace.slice(0, l.bought_at)
			if not shows(f, l, steps):
				continue
		if f.kind in AT_ONCE:      # what comes after it is not needed
			steps = steps.slice(0, _shown_after)
		if not f.has("waits"):
			if _shortened > 3 * SHORTER * 1000:      # many findings, often of one cause: the first ones were made short
				_cut = true
			else:
				var from := Time.get_ticks_msec()
				steps = _least(steps, func(some: Array) -> bool: return shows(f, l, some))
				_shortened += Time.get_ticks_msec() - from
			f.cut = f.get("cut", false) or _cut
			if _cut and who.is_empty():      # the others would take as long
				best = steps
				who = l
				break
		if who.is_empty() or steps.size() < best.size():
			best = steps
			who = l
	f.steps = best
	f.who = {"seed": who.get("seed", 0), "skill": who.get("skill", ""), "goal": who.get("goal", "")}
	f.shown = not who.is_empty()

## The smallest change of one value after which the finding is gone and nothing new appears, also for as many other players.
func repair(f: Dictionary, all: Array) -> void:
	_searching = true
	_repair(f, all)
	_searching = false

func _repair(f: Dictionary, all: Array) -> void:
	start(1)
	var known := {}
	for x: Dictionary in all:
		known[x.kind + "/" + x.where] = true
	var tries := 0
	var until := Time.get_ticks_msec() + 120000
	changes = {}
	var before := look(3, f.kind in AT_ONCE) if f.kind != "useless" and f.shown else {}
	if f.kind == "useless" or not f.shown or not before.findings.any(func(x: Dictionary) -> bool: return x.kind == f.kind and x.where == f.where):
		return      # so few players do not see it anyway, so its absence would prove nothing
	# One player is enough to leave out the values that have nothing to do with it, if one player sees the finding at all.
	start(1)
	var few := 1
	var first := look(1, f.kind in AT_ONCE)
	if not first.findings.any(func(x: Dictionary) -> bool: return x.kind == f.kind and x.where == f.where):
		few = 3
		first = before
	start(1)
	var knobs := _near(a.knobs(), f)      # once: later the game has the values of the last try
	# First large and middling steps: which value has to do with it at all? Then the smallest step of that value that is enough.
	var hopes := []
	for factor: float in [2.0, 5.0, 1.25, 20.0, 100.0]:
		for k: Dictionary in knobs:
			for up: bool in [true, false]:
				if hopes.any(func(h: Dictionary) -> bool: return h.k.id == k.id and h.up == up):
					continue
				if tries >= 150 or Time.get_ticks_msec() > until - 40000:
					break
				tries += 1
				if _gone(f, k, factor if up else 1.0 / factor, first, {}, few):
					hopes.append({"k": k, "up": up, "at": factor})
		hopes.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.at < y.at)
		for h: Dictionary in hopes:
			if h.has("done"):
				continue
			h.done = true
			for step: float in [1.1, 1.25, 1.5, 2.0, 2.5, 3.0, 4.0, 5.0, 7.0, 10.0, 15.0, 20.0, 40.0, 70.0, 100.0, 150.0]:
				if step < h.at / 5.0 or step > h.at * 2.0:
					continue
				if Time.get_ticks_msec() > until:
					break
				tries += 1
				if _gone(f, h.k, step if h.up else 1.0 / step, before, known) and _agree(f, h.k, step if h.up else 1.0 / step, known):
					f.change = {"id": h.k.id, "what": h.k.get("what", h.k.id), "from": h.k.value, "to": h.k.value * (step if h.up else 1.0 / step)}
					_connect()
					return
	if Time.get_ticks_msec() > until - 40000 or tries >= 150:
		f.gave_up = tries
	_connect()

## Is this finding gone with another value, for a few players? known: the findings there were before, if nothing new may appear.
func _gone(f: Dictionary, k: Dictionary, times: float, before: Dictionary, known: Dictionary, players := 3) -> bool:
	_connect()
	changes = {k.id: k.value * times}
	if f.kind in AT_ONCE + ["piles", "short", "wall"] and f.shown and shows(f, f.who, f.steps):
		changes = {}
		return false
	var seen := look(players, f.kind in AT_ONCE)
	changes = {}
	if seen.far < before.far or f.kind in ["short", "wall"] and seen.far <= a.order().map(func(x: Variant) -> String: return str(x)).find(f.where):
		return false      # it is only gone because nobody gets there
	return not seen.findings.any(func(x: Dictionary) -> bool: return x.kind == f.kind and (x.where == f.where or known) or known and not known.has(x.kind + "/" + x.where))

## A few players are not enough to promise it. Two other groups, each as many as in the whole test, with other luck, have to agree.
func _agree(f: Dictionary, k: Dictionary, times: float, known: Dictionary) -> bool:
	var usual: String = o.seed
	_searching = false
	var good := true
	for other: int in [5000, 9000]:
		o.seed = str(int(usual) + other)
		_connect()
		changes = {k.id: k.value * times}
		var others := look(int(o.n), f.kind in AT_ONCE)
		changes = {}
		if _unchecked or others.findings.any(func(x: Dictionary) -> bool: return x.kind == f.kind or not known.has(x.kind + "/" + x.where)):
			good = false
			break
	o.seed = usual
	_searching = true
	return good

## Values that carry the name of the place first.
static func _near(knobs: Array, f: Dictionary) -> Array:
	var near := knobs.filter(func(k: Dictionary) -> bool: return Array(f.where.split(" + ")).any(func(w: String) -> bool: return w.get_slice(":", 1) in k.id or w in k.get("for", [])))
	return near if near else knobs

# ---- telling ----

func _replay() -> int:
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(o.replay))
	var list: Array = all.findings
	var bad := 0
	for f: Dictionary in list:
		f.who.seed = int(f.who.seed)
		var steps: Array = f.steps.map(func(t: Array) -> Array: return [t[0], t[1], int(t[2])])
		var ok: bool = f.shown and shows(f, f.who, steps)
		# Without any one of the steps it must not show.
		f.again = ok
		f.least = not f.has("waits") and not f.get("cut", false) and ok and range(steps.size()).all(func(k: int) -> bool: return not shows(f, f.who, steps.slice(0, k) + steps.slice(k + 1)))
		bad += int(not ok)
		print("BOTCROWD played again in a new process: %s, %s: %s" % [KINDS[f.kind], f.where, "it shows again" if ok else "IT DOES NOT SHOW"])
	if o.get("final", "") != "yes":
		return 1 if bad else 0
	# What cannot be shown again is not told.
	all.dropped = list.filter(func(f: Dictionary) -> bool: return not f.again).map(func(f: Dictionary) -> String: return f.kind + " " + f.where)
	all.findings = list.filter(func(f: Dictionary) -> bool: return f.again)
	_write(all)
	return 0

func _write(found: Dictionary) -> void:
	var t: Array[String] = ["# The money of this game", "", "%d players, each alone with its own seed: %s, each as novice, impatient and expert, and people without a special goal. %.0f seconds." % [found.lives, o.goals.replace(",", ", "), found.seconds], "", "Everything here was counted. What it means for the game is not."]
	if found.findings.is_empty():
		t += ["", ("Nothing found. " if _stopped(found) == "" else "No finding about money, but: " + _stopped(found) + " ") + "That holds only for what was tested, see the end."]
	for f: Dictionary in found.findings:
		t += ["", "## %s: %s" % [KINDS[f.kind], f.where], "", "- **Found by** %d of %d players: %s" % [f.bots, f.of, ", ".join(f.by.keys().map(func(g: String) -> String: return "%d %s" % [f.by[g], "without a goal" if g == "player" else g]))]]
		if f.kind == "lost":
			t.append("- After that it is less than before, or gone. If the game means to take it, leave it out of state().")
		elif f.get("what", {}):
			t.append("- What was left out: %s." % ", ".join(f.what.keys().slice(0, 6)))
		if f.kind == "useless" and found.findings.any(func(x: Dictionary) -> bool: return x.kind in ["piles", "short", "wall"]):
			t.append("- It may only look so because of the money finding in this report. Repair that one first and test again.")
		if f.has("waits"):
			t.append("- They get on in the end, but half of them play %d rounds or more only for this money. A usual step takes %d.%s" % [f.waits, f.usual, " Only %s players wait like this, and only they are counted here." % f.only if f.only else ""])
		if f.has("since"):
			t.append("- From %s on they own more than %d times what the next thing costs." % [f.since, int(PILE)] if f.kind == "piles" else "- This is so from %s on. Before that it may help." % f.since)
		t.append("- **%s** (%s, seed %d): %s. Played again in a new process, it showed again." % ["The way of one of them" if f.has("waits") else "Steps" if f.get("cut", false) else "Shortest steps", f.who.skill, f.who.seed, "the last of %d: " % f.steps.size() + _tell(f.steps.slice(-10)) if f.get("cut", false) else _tell(f.steps)])
		t.append("- **What would change it:** %s from %s to %s. Tried, also with %d other players: the finding is gone and nothing new appears." % [f.change.what, _n(f.change.from), _n(f.change.to), 2 * int(o.n) * SKILLS.size()] if f.has("change") else "- Nobody looked for a value that repairs it: the time was over. More time: minutes=" + str(2 * int(o.minutes)) if f.has("no_time") else "- How much it should help is for you to decide." if f.kind == "useless" else "- No value that repairs it was found in %d tries. Look at the rule." % f.gave_up if f.has("gave_up") else "- No single value of the adapter repairs it. Look at the rule.")
	t += ["", "## Where money comes from and goes to", "", "Mean for one player.", "", "| money | action | in | out |", "|---|---|---|---|"]
	for c: String in found.flow:
		for id: String in found.flow[c]:
			t.append("| %s | %s | %s | %s |" % [c, id, _n(found.flow[c][id][0]), _n(found.flow[c][id][1])])
	t += ["", "## Not tested", ""]
	if found.get("slow", []):
		t.append("- The adapter is slow, so only %d instead of %d players of each kind played. Rare things may be missing." % found.slow)
	if found.get("unchecked", []):
		t.append("- No time was left to see whether these products help: %s. More time: minutes=%d" % [", ".join(found.unchecked), 2 * int(o.minutes)])
	for id: String in found.get("unused", {}):
		var u: Array = found.unused[id]
		t.append("- Whether %s helps. It opens %s, and only %d of the %d players who were given it did that: too few to say. Look what keeps the others from it." % [id, ", ".join(u[2].slice(0, 4)), u[0], u[1]])
	if found.far < found.order.size():
		t.append("- No player came past %s, so nothing is known about what follows." % found.order[found.far])
	elif _stopped(found) != "":
		t.append("- " + _stopped(found))
	for x in found.left_out:
		t.append("- %s" % x)
	t += ["- Whether real people enjoy it, pay or stay.", "- How hard the levels are to play: that is `run.gd`.", "- The story, pictures and sound."]
	var dir := ProjectSettings.globalize_path(o.out)
	DirAccess.make_dir_recursive_absolute(dir)
	for file: Array in [["goals.md", "\n".join(t) + "\n"], ["goals.json", JSON.stringify(found)]]:
		var to := FileAccess.open(dir.path_join(file[0]), FileAccess.WRITE)
		to.store_string(file[1])
		to.close()
	print("\n".join(t))
	preload("alone.gd").played("goals.gd", "the money, %d players, %d findings" % [found.lives, found.findings.size()])
	print("BOTCROWD %d findings in %.0f seconds. Written to %s" % [found.findings.size(), found.seconds, dir.path_join("goals.md")])

static func _tell(steps: Array) -> String:
	var out := []
	for s: Array in steps:
		if out and out[-1][0] == s[0]:
			out[-1][1] += 1
		else:
			out.append([s[0], 1])
	return " > ".join(out.map(func(x: Array) -> String: return x[0] if x[1] == 1 else "%s x%d" % x)) if out else "none needed, it shows from the start"

static func _n(x: float) -> String:
	return str(snappedf(x, 0.01)) if absf(x) < 100.0 else str(roundi(x))
