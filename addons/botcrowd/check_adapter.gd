extends SceneTree
## Tries an adapter before any bot plays, and says in plain words what is wrong with it. Takes a few seconds.
## godot --headless --path GAME --script res://addons/botcrowd/check_adapter.gd -- adapter=res://botcrowd_adapter.gd
##   level=0   the level to try it on (the first is 0)   seconds=120   how long a round may last before "it never ends"
## Every line is one of: ok, PROBLEM (with the function to look at), or "not checked" with the reason.
## An adapter that passes is connected. Whether decide() or judge() play well is another question: watch the experts in the report.

const Alone := preload("alone.gd")
const Personas := preload("personas.gd")      # by path, so that it also works before the first import
var o := {"adapter": "res://botcrowd_adapter.gd", "level": "0", "seconds": "120", "worker": ""}
var a: Variant
var problems := 0
var unknown := 0
var cares := false      # decide() listens to p.care
var begun := false
var level := 0

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	level = int(o.level)
	if o.worker != "yes":
		quit(_start())

## The check itself runs in a process of its own: with a fixed step, with a save of its own, and with an end if it hangs.
func _start() -> int:
	if not FileAccess.file_exists(o.adapter):
		printerr("BOTCROWD there is no ", o.adapter)
		return 1
	var out: String = Alone.folder("res://botcrowd_out/check_adapter")
	var wrong: String = Alone.import(ProjectSettings.globalize_path("res://")) if o.get("import", "") != "no" else ""
	if wrong != "":
		printerr("BOTCROWD ", wrong)
		return 1
	OS.set_environment("BOTCROWD", "1")
	for key: String in ["XDG_DATA_HOME", "APPDATA"] + (["HOME"] if OS.get_name() == "macOS" else []):
		OS.set_environment(key, out.path_join("userdata"))
	DirAccess.make_dir_recursive_absolute(out.path_join("userdata"))
	var log_ := out.path_join("check_%s.txt" % str(o.adapter).md5_text().left(8))
	if FileAccess.file_exists(log_):
		DirAccess.remove_absolute(log_)
	var args := ["--headless", "--fixed-fps", "60", "--log-file", log_, "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/check_adapter.gd", "--", "worker=yes"]
	for k: String in o:
		if k != "worker":
			args.append("%s=%s" % [k, o[k]])
	var hangs := false
	var text := ""
	for again in 2:
		var pid := OS.create_process(OS.get_executable_path(), args)
		var t0 := Time.get_ticks_msec()
		while OS.is_process_running(pid) and Time.get_ticks_msec() - t0 < 60000:
			OS.delay_msec(50)
		hangs = OS.is_process_running(pid)
		if hangs:
			OS.kill(pid)
		text = FileAccess.get_file_as_string(log_) if FileAccess.file_exists(log_) else ""
		if hangs or "CHECK " in text or "ERROR" in text:
			break      # otherwise Godot itself fell over while it started, and the check never began
	var errors := {}
	var lines := text.split("\n")
	var last := ""
	for i in lines.size():
		var line := lines[i]
		if line.begins_with("CHECK ") and line.strip_edges() != "CHECK done":
			print(line.trim_prefix("CHECK "))
			last = line
		elif "SCRIPT ERROR" in line and errors.size() < 5:
			errors["%s %s" % [line.strip_edges(), lines[i + 1].strip_edges() if i + 1 < lines.size() else ""]] = true
	for e: String in errors:
		print("PROBLEM      script error: ", e)
	if hangs:
		print("PROBLEM      it did not come back within a minute. Look for a loop without an end in what comes after: ", last.trim_prefix("CHECK "))
	var done := "CHECK done" in text
	if not done and not hangs and errors.is_empty():
		print("PROBLEM      the check stopped early. See ", log_)
	var bad := errors.size() + int(hangs) + text.count("CHECK PROBLEM") + int(not done and not hangs and errors.is_empty())
	print("BOTCROWD %s" % ("the adapter is connected. Now run run.gd, or idle.gd for an idle game" if bad == 0 else "%d problem%s. Repair the first one and check again: the others often come from it" % [bad, "" if bad == 1 else "s"]))
	return 1 if bad else 0

func _process(_delta: float) -> bool:
	if o.worker == "yes" and not begun:
		begun = true
		_check()
	return false

func _check() -> void:
	var script: GDScript = load(o.adapter)
	a = script.new() if script and script.can_instantiate() else null
	if a and a.has_method("sense"):
		await _realtime()
	elif a and a.has_method("judge"):
		_planned()
	elif a and a.has_method("reached"):
		_idle()
	else:
		_problem("the file", "is not an adapter, or has a mistake in it. Its first line must be extends BotcrowdRealtimeAdapter, BotcrowdAdapter or BotcrowdIdleAdapter")
	print("CHECK done")
	quit()

# ---- what it says ----

func _ok(what: String) -> void:
	print("CHECK ok           ", what)

func _problem(where: String, what: String) -> void:
	problems += 1
	print("CHECK PROBLEM      %s: %s" % [where, what])

func _unknown(what: String) -> void:
	unknown += 1
	print("CHECK not checked  ", what)

func _is(good: bool, fine: String, where: String, what: String) -> bool:
	if good:
		_ok(fine)
	else:
		_problem(where, what)
	return good

## The same text for the same content. An object is read through its own variables, so a live object is noticed too.
static func text_of(v: Variant, deep := 0) -> String:
	if v is Object and is_instance_valid(v):
		var out := "<"
		for p: Dictionary in v.get_property_list():
			if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and deep < 3:
				out += "%s=%s;" % [p.name, text_of(v.get(p.name), deep + 1)]
		if v is Node2D or v is Node3D:
			out += str(v.global_transform)
		return out + ">"
	if v is Array:
		return "[" + ",".join(v.map(func(x: Variant) -> String: return text_of(x, deep))) + "]"
	if v is Dictionary:
		return "{" + ",".join(v.keys().map(func(k: Variant) -> String: return "%s:%s" % [k, text_of(v[k], deep)])) + "}"
	return var_to_str(v)

func _rng(seed_: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	seed(seed_)
	return rng

func _levels() -> bool:
	var n: int = a.level_count()
	if not _is(n > 0, "%d levels" % n, "level_count()", "says there are no levels"):
		return false
	level = clampi(level, 0, n - 1)
	return true

## Whether choose() reaches the game only choice.gd can see: it plays with each option.
func _choices() -> void:
	for c: Variant in a.choices():
		if not (c is Dictionary and c.has_all(["id", "options"]) and c.options is Array and c.options.size() > 1 and c.options.all(func(x: Variant) -> bool: return x is String)):
			_problem("choices()", "every entry needs an id and at least two options with names: %s" % c)
			return
		_ok("choice %s: %s. Try it with choice.gd" % [c.id, ", ".join(c.options)])

func _knobs() -> void:
	var list: Array = a.knobs(level)
	if list.is_empty():
		_unknown("knobs() and turn(): none given. They are optional; with them the report can name values to change")
		return
	for k: Dictionary in list:
		if not k.has_all(["id", "value"]):
			_problem("knobs()", "every entry needs at least id and value: %s" % k)
			return
		var small := float(k.get("step", 0.0))
		var step := absf(float(k.value)) * 0.1
		step = maxf(small, snappedf(step, small)) if small > 0.0 else maxf(step, 0.001)
		var to := float(k.value) + step if float(k.value) + step <= float(k.get("max", INF)) else float(k.value) - step
		a.turn(level, k.id, to)
		var now: Array = a.knobs(level).filter(func(x: Dictionary) -> bool: return x.id == k.id)
		if not _is(now.size() == 1 and absf(float(now[0].value) - to) <= absf(to - float(k.value)) * 0.25, "turn() changes %s" % k.id, "turn()", "set %s to %s, but knobs() then says %s" % [k.id, to, now[0].value if now else "nothing"]):
			return
		a.turn(level, k.id, float(k.value))

# ---- games in which a player plans and then commits ----

func _planned() -> void:
	a.practice = true
	a.new_player(_rng(1))
	if not _levels():
		return
	a.begin_level(level)
	var moves: Array = a.moves()
	if not _is(not moves.is_empty(), "%d moves to choose from" % moves.size(), "moves()", "gives no moves right after begin_level(). A bot has nothing to do then"):
		return
	if not _is(a.max_moves() >= 1, "up to %d moves in a plan" % a.max_moves(), "max_moves()", "has to be 1 or more"):
		return
	# judge() only thinks. It must not change anything and must always say the same about the same plan.
	var plans := _plans(moves.size(), 40)
	var before := _state(plans)
	var outside := ""
	for p: Array[int] in plans:
		var v: float = a.judge(p)
		if v < -0.001 or v > 1.001 or is_nan(v):
			outside = str(v)
	_is(outside == "", "judge() stays between 0 and 1", "judge()", "said %s. It has to stay between 0 and 1, and 1 means that the plan wins" % outside)
	if not _is(_state(plans) == before, "judge() changes nothing", "judge()", "changes the game, or says something else about the same plan the second time. Try the plan on a copy, and take no new random numbers in it"):
		return
	# commit(): the same start and the same moves must end the same way.
	var one := _round(1)
	var two := _round(1)
	if one.bad != "":
		_problem("commit()", one.bad)
		return
	if not one.changed:
		_problem("commit()", "changed nothing: %s are as before. Does it call the game's own function for a move?" % ("the numbers of fingerprint()" if a.fingerprint() != null else "moves() and what judge() says"))
		return
	if one.checked:
		_ok("commit() makes the move")
	else:
		_unknown("whether commit() really plays the plan: all plans ended the same way. Compare one by hand")
	_is(one.trace == two.trace, "the same seed gives the same game", "new_player() or begin_level()", "the same seed gave two different games. Use the generator that new_player() gets for everything random, and do not call randomize()")
	_is(one.ended, "a round ends after %d plans" % one.plans, "commit()", "after %d moves the level was still going. Say \"going\": false when it is won or lost" % one.plans)
	if one.sure_but_lost != "":
		_problem("judge()", "said 1.0, so the plan should win, but commit() lost: %s. The two follow different rules" % one.sure_but_lost)
	_knobs()
	_choices()

func _plans(moves: int, n: int) -> Array:
	var rng := _rng(7)
	var out := []
	for i in n:
		var p: Array[int] = []
		for k in rng.randi_range(1, mini(a.max_moves(), moves)):
			var m := rng.randi() % moves
			if not m in p:
				p.append(m)
		out.append(p)
	return out

func _state(plans: Array) -> String:
	return text_of([a.fingerprint(), a.moves(), plans.map(func(p: Array[int]) -> float: return snappedf(a.judge(p), 0.0001))])

## Plays one level the way a careful player would, and writes down everything that happened.
func _round(seed_: int) -> Dictionary:
	a.new_player(_rng(seed_))
	a.begin_level(level)
	var out := {"bad": "", "changed": false, "checked": false, "trace": "", "ended": false, "plans": 0, "sure_but_lost": ""}
	var kinds := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	while out.plans < 500:
		var moves: Array = a.moves()
		if moves.is_empty():
			out.bad = "the level goes on, but moves() is empty after %d plans. Say \"going\": false, or give new moves" % out.plans
			return out
		var best: Array[int] = []
		var best_value := -1.0
		for p: Array[int] in _plans_from(rng, moves.size(), 30):
			var v: float = a.judge(p)
			if v > best_value:
				best_value = v
				best = p
		var was := text_of(a.fingerprint()) if a.fingerprint() != null else ""
		var look := _state([best]) if was == "" else ""
		var r: Variant = a.commit(best)
		out.plans += 1
		if not r is Dictionary or not r.has_all(["won", "reason", "seconds"]):
			out.bad = "has to give {\"won\", \"reason\", \"seconds\"}, but gave %s" % [r]
			return out
		out.trace += text_of([r, a.fingerprint(), a.moves()])
		kinds["%s %s" % [r.won, r.reason]] = true
		if r.get("going", false):
			out.checked = true
			out.changed = out.changed or (text_of(a.fingerprint()) != was if was != "" else _state([best]) != look)
			if out.plans == 3 and not out.changed:
				return out
			continue
		if best_value >= 1.0 and not r.won:
			out.sure_but_lost = str(r.reason)
		if out.checked or r.won or out.plans >= 25:
			out.ended = true
			out.changed = true      # a plan that is played as a whole starts from the beginning each time: compare the endings instead
			out.checked = out.checked or kinds.size() > 1
			return out
	return out

func _plans_from(rng: RandomNumberGenerator, moves: int, n: int) -> Array:
	var out := []
	for i in n:
		var p: Array[int] = []
		for k in rng.randi_range(1, mini(a.max_moves(), moves)):
			var m := rng.randi() % moves
			if not m in p:
				p.append(m)
		out.append(p)
	return out

# ---- idle games ----

func _idle() -> void:
	var play := func(seed_: int) -> String:
		a.new_player(_rng(seed_))
		var trace := ""
		for i in 30:
			for k in 20:
				a.tap()
			a.pass_time(10.0, true)
			for x: Dictionary in a.offers():
				if x.pay == "coins" and x.price <= a.coins():
					a.buy(x.id)
					break
			trace += text_of([a.coins(), a.income(), a.reached()])
		return trace
	_is(play.call(1) == play.call(1), "the same seed gives the same game", "new_player()", "the same steps gave two different games. Does new_player() really start from an empty save?")
	a.new_player(_rng(1))
	var start := text_of([a.coins(), a.income(), a.reached()])
	var offers: Array = a.offers()
	if not _is(not offers.is_empty(), "%d offers at the start" % offers.size(), "offers()", "is empty for a new player, so nothing can ever be bought"):
		return
	for x: Dictionary in offers:
		if not x.has_all(["id", "pay", "price"]) or x.pay == "coins" and not x.has("gain"):
			_problem("offers()", "every offer needs id, pay, price, and gain if it costs coins: %s" % x)
			return
	# Earn until something can be bought.
	var buys := {}
	var t := 0
	while t < 2000 and buys.is_empty():
		a.tap()
		a.pass_time(10.0, true)
		t += 1
		for x: Dictionary in a.offers():
			if x.pay == "coins" and x.price > 0.0 and x.price <= a.coins():
				buys = x
				break
	if not _is(text_of([a.coins(), a.income(), a.reached()]) != start, "time and taps earn something", "pass_time() or tap()", "after %d taps and %d seconds the coins are the same" % [t, t * 10]):
		return
	if not _is(not buys.is_empty(), "the first thing can be bought", "offers()", "nothing could be paid for after %d minutes and %d taps" % [t / 6, t]):
		return
	var had: float = a.coins()
	var before: String = text_of([a.fingerprint(), a.income(), a.reached()])
	var said: bool = a.buy(buys.id)
	_is(said and a.coins() < had and text_of([a.fingerprint(), a.income(), a.reached()]) != before, "buying costs coins and changes the game", "buy()", "%s: said %s, coins %s before and %s after" % [buys.id, said, had, a.coins()])
	var dear: Array = a.offers().filter(func(x: Dictionary) -> bool: return x.pay == "coins" and x.price > a.coins())
	if dear:
		had = a.coins()
		_is(not a.buy(dear[0].id) and a.coins() == had, "what is too expensive is refused", "buy()", "sold %s for %s although there were only %s coins" % [dear[0].id, dear[0].price, had])
	else:
		_unknown("whether buy() refuses what is too expensive: everything could be paid")
	had = a.coins()
	a.pass_time(3600.0, false)
	if a.income() > 0.0 and a.coins() <= had:
		_unknown("time away: an hour away earned nothing. Fine if your game has no income while it is closed")
	elif a.income() > 0.0:
		_ok("an hour away earns %d coins" % (a.coins() - had))
	_is(a.reached() is Array, "reached() names %d things" % a.reached().size(), "reached()", "has to give an array of names")

# ---- games that are steered all the time ----

const WORDS := ["wait", "ready", "playing", "won", "lost"]

func _realtime() -> void:
	Alone.full_size(root)
	a.tree = self
	var game: Node = a.start_game()
	if game:
		root.add_child(game)
	await process_frame
	if not _levels():
		return
	if not await _begin(1):
		return
	var seen: Variant = a.sense()
	if not _is(seen != null, "sense() sees something", "sense()", "gives nothing while the game is being played. Return what a player could see, in new numbers"):
		return
	# Does sense() hand out the game itself? Then what was seen would go on changing.
	var was := text_of(seen)
	var p: Dictionary = Personas.REALTIME.expert
	var moved := false
	for i in 40:
		if a.state() != "playing":
			break
		a.act(_plan(p))
		await process_frame
		moved = moved or text_of(a.sense()) != was
	if not _is(text_of(seen) == was, "what was seen stays as it was", "sense()", "gives the live object: what the bot saw changed afterwards. Return a copy, for example new numbers or duplicate(true)"):
		return
	if not moved:
		_unknown("whether sense() follows the game: nothing it sees changed in 40 frames")
	# Thinking must not touch the game.
	if a.state() == "playing":
		var before := text_of([a.sense(), a.progress()])
		var now: Variant = a.sense()
		var controls := []
		for i in 12:
			controls.append(Vector2(1, -1))
		a.predict(now, controls, 1.0 / 60.0)
		var share: float = a.imagine(now, Vector2(0, -1), 0.3, 0.5, p)
		_is(share >= 0.0 and share <= 1.0, "imagine() stays between 0 and 1", "imagine()", "said %s. It is the share of the time that the player survives, 0 to 1" % share)
		if not _is(text_of([a.sense(), a.progress()]) == before, "predict() and imagine() change nothing", "predict() or imagine()", "move the real game. Work on a copy: seen.duplicate(true)"):
			return
	a.release()
	# The same start and the same hand, twice; then other hands.
	var after_play := await _hold(Vector2.ZERO)
	var none := await _hold(Vector2.ZERO)
	var again := await _hold(Vector2.ZERO)
	if none.is_empty() or again.is_empty():
		_problem("begin_level()", "the level did not start again in the middle of a round. It has to begin anew each time it is called")
		return
	if not _is(none[0] == again[0], "begin_level() starts from the beginning", "begin_level()", "the second start is not like the first. Something of the round before is still there, or the start is random: use the generator it gets"):
		return
	if not after_play.is_empty() and after_play[0] != none[0]:
		_unknown("begin_level(): right after a round that was played, the start looks different. Fine if it is only where the finger was, wrong if points, speed or position are left over")
	_is(none == again, "the same seed gives the same game", "begin_level() or the game", "the same start without any input went differently the second time. Random numbers must come from the generator that begin_level() gets or from randf() without randomize(), and time from delta, not from the clock")
	var works := []
	for way: Array in [["right", Vector2.RIGHT], ["left", Vector2.LEFT], ["up", Vector2.UP], ["down", Vector2.DOWN]]:
		if await _hold(way[1]) != none:
			works.append(way[0])
	if not _is(not works.is_empty(), "act() moves the game: %s" % ", ".join(works), "act()", "held right, left, up and down, and the game went on as with no input at all. Wrong name of an input action, a press in the wrong place, or act() is empty"):
		return
	await _to_the_end(p)
	_knobs()
	_choices()

## The way a careful player would steer: the plan, or a way around what is coming.
func _plan(p: Dictionary) -> Vector2:
	var now: Variant = a.sense()
	var plan: Vector2 = a.decide(now, p)
	if not cares:
		for care: float in Personas.CARES:
			var other := p.duplicate()
			other.care = care
			cares = cares or not a.decide(now, other).is_equal_approx(plan)
	if a.imagine(now, plan, 0.0, p.lookahead, p) >= 1.0:
		return plan
	var best := plan
	var most := -1.0
	for i in 8:
		var way := Vector2.from_angle(i * PI / 4.0)
		var share: float = a.imagine(now, way, 0.3, p.lookahead, p)
		if share > most:
			most = share
			best = way
	return best

## Starts the level and waits until it can be played.
func _begin(seed_: int, say := true) -> bool:
	a.release()
	await process_frame
	var rng := _rng(seed_)
	a.new_player(rng)
	a.begin_level(level, rng)
	var words := {}
	var t := 0.0
	var last := ""
	for i in 1800:
		var s: Variant = a.state()
		if not s is String or not s in WORDS:
			_problem("state()", "said %s. The only words are %s" % [s, ", ".join(WORDS)])
			return false
		words[s] = true
		if s != last:
			t = 0.0
			last = s
		if s == "playing":
			a.release()
			if say:
				_ok("the level starts after %.1f seconds" % (i / 60.0))
			return true
		if s == "ready":
			a.launch(t, Personas.REALTIME.expert, rng)
		elif s in ["lost", "won"] and i > 5:
			a.retry(t)
		t += 1.0 / 60.0
		await process_frame
	if say:
		_problem("launch()" if words.has("ready") else "state()", "after 30 seconds nobody is playing yet; state() only said %s. %s" % [", ".join(words.keys()), "launch() has to press what a player would press to start" if words.has("ready") else "begin_level() has to start the level, and state() has to say \"playing\" then"])
	return false

## What is seen in 45 frames while this control is held.
func _hold(control: Vector2) -> Array:
	if not await _begin(1, false):
		return []
	var out := []
	for i in 45:
		out.append(text_of([a.sense(), a.state()]))
		if a.state() == "playing":
			a.act(control)
		await process_frame
	a.release()
	return out

## Plays once as well as decide() can and once without touching anything. One of the two has to end.
func _to_the_end(p: Dictionary) -> void:
	var ended := {}
	var most := 0.0
	var out_of_range := ""
	for careful: bool in [true, false]:
		if not await _begin(1, false):
			return
		var first: float = a.progress()
		for i in int(float(o.seconds) * 60.0):
			if a.state() != "playing":
				break
			a.act(_plan(p) if careful else Vector2.ZERO)
			await process_frame
			var now: float = a.progress()
			most = maxf(most, now - first)
			if now < -0.001 or now > 1.001 or is_nan(now):
				out_of_range = str(now)
		a.release()
		if a.state() == "playing":
			continue
		if not a.state() in ["won", "lost"]:
			_problem("state()", "went from \"playing\" to \"%s\". A round has to end with \"won\" or \"lost\"; pauses in the middle still count as \"playing\"" % a.state())
			return
		ended[a.state()] = true
		var facts: Variant = a.outcome()
		if not facts is Dictionary:
			_problem("outcome()", "has to give a dictionary, for example {\"reason\": \"fell\"}")
			return
		if a.state() == "lost":
			var t := 0.0
			while a.state() == "lost" and t < 30.0:
				a.retry(t)
				t += 1.0 / 60.0
				await process_frame
			a.release()
			if not _is(a.state() != "lost", "a player can try again after losing", "retry()", "30 seconds after a loss the state is still \"lost\". retry() has to press what a player would press"):
				return
	_is(not ended.is_empty(), "a round ends: %s" % ", ".join(ended.keys()), "state()", "after %s seconds, played well and not played at all, nobody had won or lost. state() has to say \"won\" or \"lost\" at the end" % o.seconds)
	_is(out_of_range == "", "progress() stays between 0 and 1", "progress()", "said %s. It is the share of the level, 0 to 1" % out_of_range)
	_is(most > 0.01, "progress() grows", "progress()", "never grew. The bots then think that everybody is stuck")
	if cares:
		_ok("decide() keeps other distances from danger when p.care changes")
	else:
		_unknown("the distance from danger: decide() does the same with every p.care. If a number in it says how far to stay away, multiply it with p.care. Otherwise that guess can hide a hard level")
	if not ended.has("won"):
		_unknown("winning: a careful player did not win level %d. It may be hard, or decide() may be wrong. Look at the experts in the report" % (level + 1))
