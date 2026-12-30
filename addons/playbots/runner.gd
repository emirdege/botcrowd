extends SceneTree
## godot --headless --path GAME --script addons/playbots/runner.gd -- adapter=res://x.gd mode=sweep|journey n=5 worker=0 workers=2 out=/tmp/r.jsonl
## sweep: every persona plays every level n times (difficulty without survivor bias).
## journey: n new players per persona start at level 1 and play until they leave.

func _init() -> void:
	var o := {"adapter": "", "mode": "sweep", "n": "3", "losses": "15", "worker": "0", "workers": "1", "out": "user://playbots.jsonl", "seed": "1", "from": "0", "to": "0"}
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	var a: PlaybotAdapter = load(o["adapter"]).new()
	a.practice = o["mode"] == "sweep"
	var f := FileAccess.open(o["out"], FileAccess.WRITE)
	var last := int(o["to"]) if int(o["to"]) > 0 else a.level_count()
	var job := 0
	var t0 := Time.get_ticks_msec()
	var plays := 0
	for persona: String in PlaybotPersonas.ALL:
		for i in int(o["n"]):
			if o["mode"] == "journey":
				job += 1
				if job % int(o["workers"]) != int(o["worker"]):
					continue
				var seed_ := hash("%s/%s/%d" % [o["seed"], persona, i])
				var bot := Playbot.new(a, PlaybotPersonas.ALL[persona], seed_)
				a.new_player(bot.rng)
				for level in range(int(o["from"]), last):
					var r := bot.play_level(level, 0)
					r["persona"] = persona
					r["player"] = i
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
					var bot := Playbot.new(a, PlaybotPersonas.ALL[persona], hash("%s/%s/%d/%d" % [o["seed"], persona, i, level]))
					a.new_player(bot.rng)
					var r := bot.play_level(level, int(o["losses"]))
					r["persona"] = persona
					r["player"] = i
					f.store_line(JSON.stringify(r))
					f.flush()
					plays += r["losses"] + int(r["won"])
	f.close()
	print("PLAYBOTS attempts=%d seconds=%.1f peak_mb=%.0f" % [plays, (Time.get_ticks_msec() - t0) / 1000.0, OS.get_static_memory_peak_usage() / 1048576.0])
	quit()
