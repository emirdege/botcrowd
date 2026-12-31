extends SceneTree
## godot --headless --path GAME --script addons/botcrowd/runner.gd -- adapter=res://x.gd mode=sweep|journey n=5 worker=0 workers=2 out=/tmp/r.jsonl
## sweep: every persona plays every level n times (difficulty without survivor bias).
## journey: n new players per persona start at level 1 and play until they leave.
##          If the game sells something, there are n players for every pair of personality and spending type.

const Alone := preload("alone.gd")

## Runs on the first frame, when the game's autoloads are ready.
func _process(_delta: float) -> bool:
	var o := {"adapter": "", "mode": "sweep", "n": "3", "losses": "15", "worker": "0", "workers": "1", "out": "user://botcrowd.jsonl", "seed": "1", "from": "0", "to": "0", "personas": "novice,impatient,expert", "spenders": "free,ads,small,big", "set": "", "scale": "", "turn": ""}
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	var script: GDScript = load(o["adapter"])
	if script == null or not script.can_instantiate():
		printerr("BOTCROWD the adapter has a script error, see above")
		quit(1)
		return true
	var made: Variant = script.new()
	if not made is BotcrowdAdapter:   # without this the same error would come in every frame, for ever
		printerr("BOTCROWD the adapter has to extend BotcrowdAdapter or BotcrowdRealtimeAdapter")
		quit(1)
		return true
	var a: BotcrowdAdapter = made
	a.practice = o["mode"] == "sweep"
	var f := FileAccess.open(o["out"], FileAccess.WRITE)
	var last := mini(int(o["to"]), a.level_count()) if int(o["to"]) > 0 else a.level_count()
	a.new_player(RandomNumberGenerator.new())
	preload("advice.gd").prepare(a, o)
	if last <= int(o["from"]):
		printerr("BOTCROWD no levels to play: level_count() is %d, from=%s to=%s" % [a.level_count(), o["from"], o["to"]])
	var job := 0
	var mine := 0
	var kinds_: int = o["spenders"].count(",") + 1 if o["mode"] == "journey" and a.economy() else 1
	var all: int = (o["personas"].count(",") + 1) * int(o["n"]) * (kinds_ if o["mode"] == "journey" else last - int(o["from"]))
	all = (all - int(o["worker"]) + int(o["workers"])) / int(o["workers"]) - int(int(o["worker"]) == 0)      # those of this worker, counted like "job" below
	var t0 := Time.get_ticks_msec()
	var plays := 0
	for persona: String in o["personas"].split(","):
		for i in int(o["n"]):
			if o["mode"] == "journey":
				a.new_player(RandomNumberGenerator.new())
				var kinds: PackedStringArray = o["spenders"].split(",") if a.economy() else PackedStringArray([""])
				for kind in kinds:
					job += 1
					if job % int(o["workers"]) != int(o["worker"]):
						continue
					Alone.progress(o["out"], mini(mine, all), all)
					mine += 1
					# Same luck for every spending type, so that money is the only difference between them.
					var bot := BotcrowdBot.new(a, BotcrowdPersonas.tuned(BotcrowdPersonas.ALL, persona, o["set"], o["scale"]), hash("%s/%s/%d" % [o["seed"], persona, i]))
					a.new_player(bot.rng)
					if kind != "":
						var luck := RandomNumberGenerator.new()
						luck.seed = bot.rng.seed + 1
						bot.wallet = BotcrowdSpender.new(a.economy(), kind, luck)
					for level in range(int(o["from"]), last):
						var r := bot.play_level(level, 0)
						r["persona"] = persona
						r["player"] = i
						if bot.wallet:
							r["spender"] = kind
							r.merge(bot.wallet.facts())
						f.store_line(JSON.stringify(r))
						f.flush()
						plays += r["losses"] + int(r["won"])
						if r["quit"] != "":
							break
			else:
				for level in range(int(o["from"]), last):
					job += 1
					if job % int(o["workers"]) != int(o["worker"]):
						continue
					Alone.progress(o["out"], mini(mine, all), all)
					mine += 1
					var bot := BotcrowdBot.new(a, BotcrowdPersonas.tuned(BotcrowdPersonas.ALL, persona, o["set"], o["scale"]), hash("%s/%s/%d/%d" % [o["seed"], persona, i, level]))
					a.new_player(bot.rng)
					var r := bot.play_level(level, int(o["losses"]))
					r["persona"] = persona
					r["player"] = i
					f.store_line(JSON.stringify(r))
					f.flush()
					plays += r["losses"] + int(r["won"])
	f.close()
	print("BOTCROWD attempts=%d seconds=%.1f peak_mb=%.0f" % [plays, (Time.get_ticks_msec() - t0) / 1000.0, OS.get_static_memory_peak_usage() / 1048576.0])
	return true
