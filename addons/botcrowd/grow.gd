extends SceneTree
## Plays growth models for weeks of simulated time and compares how they feel to different players.
## godot --headless --path . --script res://addons/botcrowd/grow.gd -- cards=res://library/idle/character-progression
##   days=30   n=9 players for each habit   seed=1   out=res://botcrowd_out/growth.md

## How often people open the game: [sessions a day, minutes each]. Guesses, like everything about the bots.
const HABITS := {"quick": [1, 5], "regular": [3, 10], "devoted": [8, 15]}
const Growth := preload("growth.gd")   # by path, so that it also works before the first import
const STEP := 10.0   # seconds of play between two looks at the shop
const DAY := 86400.0

func _initialize() -> void:
	quit(_run())

func _run() -> int:
	var o := {"cards": "res://library/idle/character-progression", "days": "30", "n": "9", "seed": "1", "out": "res://botcrowd_out/growth.md"}
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	var days := int(o.days)
	var n := int(o.n)
	if days < 7 or n < 1:
		printerr("BOTCROWD needs days=7 or more and n=1 or more")
		return 1
	var lines: Array[String] = ["# Growth over %d days" % days, "",
		"%d simulated players for each habit. Quick: once a day for 5 minutes. Regular: 3 times for 10 minutes. Devoted: 8 times for 15 minutes." % n, "",
		"| Model | Habit | Growth done by day 1 | by day 7 | Highlights a day, week 1 | last week | Visits with nothing to do | Growth compared with devoted |",
		"|---|---|---|---|---|---|---|---|"]
	var found := 0
	for file in DirAccess.get_files_at(o.cards):
		if file.get_extension() != "md":
			continue
		var card := _front_matter(o.cards.path_join(file))
		if not card.has("model"):
			continue
		var script: GDScript = load(o.cards.path_join(card.model))
		if script == null or not script.can_instantiate():
			printerr("BOTCROWD cannot load the model of ", file)
			return 1
		found += 1
		var rows := {}
		for habit: String in HABITS:
			var all: Array[Dictionary] = []
			for i in n:
				all.append(_live(script, HABITS[habit], days, hash([int(o.seed), i])))
				if i == 1 and all[0] == all[1]:
					break   # nothing random in this model
			rows[habit] = {}
			for key: String in all[0]:
				rows[habit][key] = _median(all.map(func(r: Dictionary) -> float: return r[key]))
		for habit: String in HABITS:
			var r: Dictionary = rows[habit]
			lines.append("| %s | %s | %.0f%% | %.0f%% | %.1f | %.1f | %.0f%% | %.0f%% |" % [card.get("title", file), habit,
				r.day1 * 100, r.day7 * 100, r.early, r.late, r.empty * 100, 100 * r.total / maxf(rows.devoted.total, 0.001)])
	if found == 0:
		printerr("BOTCROWD no cards with a model in ", o.cards)
		return 1
	lines += ["", "Growth is counted in doublings of power, and medians are shown. The habits and most numbers inside the models are guesses, so this shows the shape of each idea, not how a finished game will do. Put your own numbers in the models and run it again."]
	var out := ProjectSettings.globalize_path(o.out)
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	FileAccess.open(out.get_base_dir().path_join(".gdignore"), FileAccess.WRITE).close()
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string("\n".join(lines) + "\n")
	f.close()
	print("\n".join(lines))
	return 0

## One player, from the first launch to the last day.
func _live(script: GDScript, habit: Array, days: int, seed_: int) -> Dictionary:
	var m: Growth = script.new()
	m.rng.seed = seed_
	m.start()
	var first := _doublings(m)
	var sessions: int = habit[0]
	var length: float = habit[1] * 60.0
	# Visits are spread over 16 waking hours.
	var gap := 16.0 * 3600.0 / sessions
	var by_day: Array[float] = []
	var best := first   # a reset makes the player weaker for a while, so the best moment counts
	var shown: Array[int] = []
	var empty := 0
	for day in days:
		m.new_day()
		for s in sessions:
			var did := _spend(m)
			for i in int(length / STEP):
				m.pass_time(STEP, true)
				did += _spend(m)
				best = maxf(best, _doublings(m))
			if did == 0:
				empty += 1
			m.pass_time((gap if s < sessions - 1 else DAY - gap * (sessions - 1)) - length, false)
		by_day.append(best - first)
		shown.append(m.highlights)
	var total := maxf(by_day[-1], 0.001)
	return {"total": total, "day1": by_day[0] / total, "day7": by_day[6] / total, "early": shown[6] / 7.0,
		"late": (shown[-1] - (shown[-8] if days > 7 else 0)) / 7.0, "empty": float(empty) / (days * sessions)}

## Takes whatever gives the most strength for its price until nothing is affordable.
func _spend(m: Growth) -> int:
	var did := 0
	while did < 1000:
		var best := {}
		var best_value := 0.0
		for c in m.choices():
			var value: float = c.gain / maxf(c.price, 0.000001)
			if c.price <= m.money and value > best_value:
				best = c
				best_value = value
		if best.is_empty():
			break
		m.money -= best.price
		m.take(best.id)
		did += 1
	return did

func _doublings(m: Growth) -> float:
	return log(maxf(m.power(), 1e-9)) / log(2.0)

func _median(values: Array) -> float:
	values.sort()
	return (values[(values.size() - 1) / 2] + values[values.size() / 2]) / 2.0

func _front_matter(path: String) -> Dictionary:
	var parts := FileAccess.get_file_as_string(path).replace("\r", "").split("---\n")
	var d := {}
	if parts.size() > 2:
		for line in parts[1].split("\n"):
			var kv := line.split(": ", true, 1)
			if kv.size() == 2:
				d[kv[0].strip_edges()] = kv[1].strip_edges()
	return d
