extends SceneTree
## godot --headless --fixed-fps 60 --path GAME --script addons/botcrowd/realtime.gd -- adapter=res://x.gd n=5 losses=8 worker=0 workers=3 out=/tmp/r.jsonl
## sweep: every persona plays every level n times on the game's real scene.
## journey: n new players per persona (and spending type, if the game sells something) go through the levels in order.
## --fixed-fps makes it run as fast as the CPU can.

class ErrorCounter extends Logger:
	var count := 0
	var first := ""
	var lock := Mutex.new()
	func _log_error(fn: String, file: String, line: int, code: String, rationale: String, _ed: bool, type: int, _bt: Array[ScriptBacktrace]) -> void:
		if type == ERROR_TYPE_WARNING or preload("alone.gd").harmless(fn, code):
			return
		lock.lock()
		count += 1
		if first == "":
			first = "%s:%d %s" % [file, line, rationale if rationale != "" else code]
		lock.unlock()

var a: BotcrowdRealtimeAdapter
var o := {"adapter": "", "n": "3", "losses": "8", "worker": "0", "workers": "1", "out": "user://botcrowd.jsonl", "seed": "1", "from": "0", "to": "0", "personas": "novice,impatient,expert", "mode": "sweep", "spenders": "free,ads,small,big", "stuck": "20", "set": "", "scale": "", "turn": ""}
var jobs: Array = []
var job: Dictionary = {}
var f: FileAccess
var errors := ErrorCounter.new()
var rng := RandomNumberGenerator.new()
var p: Dictionary
var last_state := ""
var in_state := 0.0
var clock := 0.0
var losses := 0
var boldness := 0.0
var seen: Array = []          # [sense, time, sense, time, ...]
var sent: Array = []          # controls sent, one per frame, same length as time in play
var control := Vector2.ZERO
var wobble := Vector2.ZERO
var next_think := 0.0
var best := 0.0
var best_at := 0.0
var danger := -1.0            # since when the bot has seen trouble ahead, -1 if it sees none
var way_out := false          # it found a way around that trouble
var scares := 0               # times it saw trouble and got away
var imagines := false         # the adapter can look ahead at all
var attempts := 0
var played := 0.0
var journey := false
var last := 0
var ready := false
var wallet: BotcrowdSpender
var t0 := 0
var all_jobs := 0
var told := -1000

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	OS.add_logger(errors)
	var script: GDScript = load(o.adapter)
	if script == null or not script.can_instantiate():
		printerr("BOTCROWD the adapter has a script error, see above")
		quit(1)
		return
	var made: Variant = script.new()
	if not made is BotcrowdRealtimeAdapter:
		printerr("BOTCROWD the adapter has to extend BotcrowdRealtimeAdapter")
		quit(1)
		return
	a = made
	if DisplayServer.get_name() == "headless":
		preload("alone.gd").full_size(root)
	a.tree = self
	var game := a.start_game()
	if game:
		root.add_child(game)

## Runs on the first frame, when the game's autoloads are ready.
func _list_jobs() -> void:
	last = mini(int(o.to), a.level_count()) if int(o.to) > 0 else a.level_count()
	preload("advice.gd").prepare(a, o)
	journey = o.mode == "journey"
	var k := 0
	if journey:
		a.new_player(rng)
		var kinds: PackedStringArray = o.spenders.split(",") if a.economy() else PackedStringArray([""])
		for persona: String in o.personas.split(","):
			for i in int(o.n):
				for kind in kinds:
					if k % int(o.workers) == int(o.worker):
						jobs.append({"level": int(o.from), "persona": persona, "player": i, "spender": kind, "new": true})
					k += 1
	else:
		for level in range(int(o.from), last):
			for persona: String in o.personas.split(","):
				for i in int(o.n) * (2 if persona in BotcrowdPersonas.PROBES else 1):      # they lose fast, so they cost little
					if k % int(o.workers) == int(o.worker):
						jobs.append({"level": level, "persona": persona, "player": i})
					k += 1
	if last <= int(o.from):
		printerr("BOTCROWD no levels to play: level_count() is %d, from=%s to=%s" % [a.level_count(), o.from, o.to])
	f = FileAccess.open(o.out, FileAccess.WRITE)
	t0 = Time.get_ticks_msec()

func _process(delta: float) -> bool:
	if a == null:
		return true
	if not ready:
		ready = true
		_list_jobs()
	if job.is_empty():
		if jobs.is_empty():
			var s := (Time.get_ticks_msec() - t0) / 1000.0
			print("BOTCROWD attempts=%d seconds=%.1f played=%.0f speed=%.1fx errors=%d peak_mb=%.0f" % [attempts, s, played, clock / s, errors.count, OS.get_static_memory_peak_usage() / 1048576.0])
			OS.remove_logger(errors)
			return true
		all_jobs = maxi(all_jobs, jobs.size())
		if Time.get_ticks_msec() - told > 300:
			told = Time.get_ticks_msec()
			preload("alone.gd").progress(o.out, all_jobs - jobs.size(), all_jobs)
		job = jobs.pop_front()
		p = BotcrowdPersonas.tuned(BotcrowdPersonas.REALTIME, job.persona, o.set, o.scale)
		rng.seed = hash("%s/%s/%d/%d" % [o.seed, job.persona, job.player, job.level])
		seed(rng.randi())   # the game's own random numbers repeat too
		boldness = p.boldness
		losses = 0
		if job.get("new", false):
			wallet = null
			a.new_player(rng)
			if job.spender != "":
				# Same luck for every spending type, so that money is the only difference between them.
				var luck := RandomNumberGenerator.new()
				luck.seed = rng.seed + 1
				wallet = BotcrowdSpender.new(a.economy(), job.spender, luck)
		if wallet:
			wallet.start_level()
			wallet.browse()
		a.begin_level(job.level, rng)
		last_state = ""
	clock += delta
	var s := a.state()
	if s != last_state:
		if last_state == "playing":
			a.release()
			played += in_state
			_log(s)
			if s == "won" or losses >= int(o.losses):
				_next(s == "won")
				return false
			if wallet and losses >= 3:
				wallet.want("power", clampf(float(losses) / int(o.losses), 0.2, 1.0))
		if s != "playing":
			a.release()   # a finger left down would make the next press do nothing
		last_state = s
		in_state = 0.0
		if s == "playing":
			seen.clear()
			sent.clear()
			control = Vector2.ZERO
			wobble = Vector2.ZERO
			next_think = 0.0
			best = 0.0
			best_at = 0.0
			danger = -1.0
			scares = 0
		elif s == "ready":
			p.boldness = boldness * pow(0.8, losses)   # people play safer after losing
	in_state += delta
	match s:
		"ready": a.launch(in_state, p, rng)
		"playing": _play(delta)
		"lost": a.retry(in_state)
	if s != "playing" and not job.is_empty() and in_state > 60.0:
		a.release()
		_log("frozen in " + s)
		job = {}
	return false

## The same player goes on to the next level, or the job is over.
func _next(won: bool) -> void:
	if journey and job.level + 1 < last and (won or not a.must_win()):
		job.level += 1
		job.new = false
		jobs.push_front(job)
	job = {}

func _play(delta: float) -> void:
	seen.append(a.sense())
	seen.append(in_state)
	# Hands shake slowly, not every frame; practice on the same level steadies them.
	var steady := lerpf(float(p.learn_floor), 1.0, pow(0.8, losses))
	var pull := 1.0 - exp(-delta / 0.25)
	wobble += -wobble * pull + Vector2(rng.randfn(), rng.randfn()) * float(p.error) * steady * sqrt(2.0 * pull)
	if in_state >= next_think:
		next_think = in_state + float(p.think_every)
		while seen.size() > 2 and float(seen[3]) <= in_state - float(p.reaction):
			seen = seen.slice(2)
		if float(seen[1]) <= in_state - float(p.reaction) or float(p.reaction) == 0.0:
			# People steer by where things will be once the hand answers. foresight: how much of the delay they allow for.
			var n := int((in_state - float(seen[1])) * float(p.foresight) / delta + 0.5)
			var late := sent.size() - int((in_state - float(seen[1])) / delta + 0.5)
			control = _choose(a.predict(seen[0], sent.slice(maxi(late, 0), maxi(late, 0) + n), delta) if n > 0 else seen[0])
	var out := (control + wobble).limit_length(1.0)
	sent.append(out)
	a.act(out)
	var now := a.progress()
	if now > best + 0.002:
		best = now
		best_at = in_state
	elif in_state - best_at > float(o.stuck):
		_log("stuck")
		job = {}
		a.release()

## Follow the plan; if that looks like it ends badly soon, take the way out that lasts longest.
func _choose(now: Variant) -> Vector2:
	var plan := a.decide(now, p)
	var see := float(p.lookahead)
	if see <= 0.0:
		return plan
	var best_option := plan
	var best_score := a.imagine(now, plan, 0.0, see, p)
	if best_score >= 1.0:
		if danger >= 0.0:
			scares += 1
		danger = -1.0
		return plan
	imagines = true
	if danger < 0.0:
		danger = in_state
		way_out = false
	for hold: float in [0.2, 0.45]:
		for i in 8:
			var option := Vector2.from_angle(i * PI / 4.0)
			var score := a.imagine(now, option, hold, see, p)
			if score > best_score:
				best_score = score
				best_option = option
		if best_score >= 1.0:
			break
	way_out = way_out or best_score >= 1.0
	return best_option

func _log(result: String) -> void:
	attempts += 1
	var r := {"persona": job.persona, "player": job.player, "level": job.level, "name": a.level_name(job.level), "attempt": losses + 1, "result": result, "progress": snappedf(a.progress(), 0.001), "sim_seconds": snappedf(in_state, 0.01)}
	r.merge(a.outcome())
	if imagines:   # what the bot knew. See diary.gd
		r["scares"] = scares
		if result == "lost" and danger >= 0.0:
			r["warned"] = snappedf(in_state - danger, 0.01)
			r["way_out"] = way_out
	if wallet:
		r["spender"] = job.spender
		r.merge(wallet.facts())
		wallet.log_ = []
		wallet.missed = {}
	if journey and result != "won" and losses + 1 >= int(o.losses) and a.must_win():
		r["quit"] = "too_many_losses"
	if errors.count > 0:
		r["errors"] = errors.count
		r["first_error"] = errors.first
		errors.count = 0
		errors.first = ""
	if result != "won":
		losses += 1
	f.store_line(JSON.stringify(r))
	f.flush()
