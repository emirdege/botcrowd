extends SceneTree
## Tries level plans before any level exists: you say how many players should win, and simulated players show what that does.
## godot --headless --path . --script res://addons/botcrowd/plan.gd -- plan=95x10,85x20,75x30,70x40 peak=10:20 help=0/3
##   plan=       first-try wins of a regular player in percent, times the number of levels
##   peak=10:20  every 10th level is won 20 points less often, and the one after it is as easy as the first level.
##               peak=10:20:15 leaves out peaks before level 15
##   help=3      each loss in a row makes the level 3 points easier, up to 20 points
##   Put / between two or more values of plan, peak or help to compare them. peak=0 means no peaks.
##   minutes=1.5 length of one try    n=300 players for each skill    patience=12 losses in a row before a player leaves
##   seed=1      out=res://botcrowd_out/plan.md

const Cards := preload("cards.gd")
const Contest := preload("contest.gd")
const Challenge := preload("challenge.gd")
const TASTE := 0.10   # some levels suit one player and not another
const BLOCK := 10

func _initialize() -> void:
	quit(_run())

func _run() -> int:
	var o := Cards.options({"plan": "", "peak": "0", "help": "0", "minutes": "1.5", "n": "300", "patience": "12", "seed": "1", "out": "res://botcrowd_out/plan.md"})
	var plans: PackedStringArray = o.plan.split("/")
	var peaks: PackedStringArray = o.peak.split("/")
	var helps: PackedStringArray = o.help.split("/")
	if int(o.n) < 1 or int(o.patience) < 1:
		printerr("BOTCROWD n and patience must be 1 or more")
		return 1
	var results: Array[Dictionary] = []
	for plan in plans:
		for peak in peaks:
			for help in helps:
				if not help.is_valid_float() or float(help) < 0.0:
					printerr("BOTCROWD cannot read help=%s. Write it like help=3" % help)
					return 1
				var wins := _wins(plan, peak)
				if wins.is_empty():
					return 1
				var r := _try(wins, float(help) / 100.0, int(o.n), int(o.patience), int(o.seed))
				r.name = "plan=%s peak=%s help=%s" % [plan, peak, help]
				results.append(r)
	var who: Array = Contest.PLAYERS.keys()
	var lines: Array[String] = ["# Level plans" if results.size() > 1 else "# A plan of %d levels" % results[0].levels, "",
		"%s simulated players for each skill. They improve with practice and leave after %s losses in a row." % [o.n, o.patience], "",
		"| Plan | Player | Finish | Stuck for 5 tries or more | Hours of play | Most leave at level |", "|---|---|---|---|---|---|"]
	for r in results:
		for p: String in who:
			var worst: Array = r.quit_at[p].keys()
			worst.sort_custom(func(x: int, y: int) -> bool: return r.quit_at[p][x] > r.quit_at[p][y] or (r.quit_at[p][x] == r.quit_at[p][y] and x < y))
			lines.append("| %s | %s | %.0f%% | %.1f times | %s | %s |" % [r.name, p, 100.0 * r.tries[p].size() / int(o.n), float(r.stuck[p]) / int(o.n),
				"-" if r.tries[p].is_empty() else "%.1f" % (Cards.median(r.tries[p]) * float(o.minutes) / 60.0),
				"-" if worst.is_empty() else ", ".join(worst.slice(0, 3).map(func(x: int) -> String: return str(x + 1)))])
	if results.size() == 1:
		lines += ["", "| Levels | Tries per level: %s | Left the game by then |" % " / ".join(who), "|---|---|---|"]
		var gone := {}
		for b: int in results[0].blocks:
			var a: Array[String] = []
			var l: Array[String] = []
			for p: String in who:
				gone[p] = gone.get(p, 0) + results[0].left[p][b]
				a.append("%.1f" % (float(results[0].spent[p][b]) / results[0].seen[p][b]) if results[0].seen[p][b] > 0 else "-")
				l.append("%.0f%%" % (100.0 * gone[p] / int(o.n)))
			lines.append("| %d-%d | %s | %s |" % [b * BLOCK + 1, mini(b * BLOCK + BLOCK, results[0].levels), " / ".join(a), " / ".join(l)])
	lines += ["", "Skill, practice and patience are guesses. Use this to compare plans, not to predict how many real players will leave. Differences of a few points are luck."]
	Cards.write(o.out, lines)
	return 0

## The first-try wins of every level in percent; empty if the plan cannot be read.
func _wins(plan: String, peak: String) -> Array[float]:
	var wins: Array[float] = []
	for part in plan.split(","):
		var bits := part.split("x")
		if bits.size() > 2 or not bits[0].is_valid_float() or float(bits[0]) <= 0.0 or float(bits[0]) >= 100.0 or (bits.size() == 2 and int(bits[1]) < 1):
			printerr("BOTCROWD cannot read \"%s\" in the plan. Write it like plan=95x10,85x20 with percentages between 0 and 100" % part)
			return []
		for i in (int(bits[1]) if bits.size() == 2 else 1):
			wins.append(float(bits[0]))
	if peak == "0":
		return wins
	var bits := peak.split(":")
	if bits.size() < 2 or bits.size() > 3 or int(bits[0]) < 2 or float(bits[1]) <= 0.0:
		printerr("BOTCROWD cannot read peak=%s. Write it like peak=10:20 or peak=10:20:15" % peak)
		return []
	var easy := wins[0]
	for i in range(int(bits[0]) - 1, wins.size(), int(bits[0])):
		if bits.size() == 3 and i + 1 < int(bits[2]):
			continue
		wins[i] = maxf(5.0, wins[i] - float(bits[1]))
		if i + 1 < wins.size():
			wins[i + 1] = maxf(wins[i + 1], easy)
	return wins

func _try(wins: Array[float], help: float, n: int, patience: int, seed_: int) -> Dictionary:
	# A win rate becomes a difficulty for a regular player who has practised up to that level.
	var hard: Array[float] = []
	var tries := 0.0
	for w in wins:
		hard.append(Contest.skill("regular", tries) - log(w / (100.0 - w)) / 9.0)
		tries += 100.0 / w
	var blocks := ceili(float(wins.size()) / BLOCK)
	# spent: tries in each block, seen: levels started in each block, left: players who gave up in each block
	var r := {"levels": wins.size(), "blocks": blocks, "spent": {}, "seen": {}, "left": {}, "stuck": {}, "quit_at": {}, "tries": {}}
	for p: String in Contest.PLAYERS:
		for key: String in ["spent", "seen", "left"]:
			r[key][p] = []
			r[key][p].resize(blocks)
			r[key][p].fill(0)
		r.stuck[p] = 0
		r.quit_at[p] = {}
		r.tries[p] = []
		for i in n:
			_live(r, p, hard, help, patience, hash([seed_, i]))
	return r

func _live(r: Dictionary, p: String, hard: Array[float], help: float, patience: int, seed_: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var tries := 0
	for level in hard.size():
		var b := level / BLOCK
		var taste := rng.randfn(0.0, TASTE)
		var losses := 0
		r.seen[p][b] += 1
		while true:
			tries += 1
			r.spent[p][b] += 1
			if rng.randf() < Challenge.chance(Contest.skill(p, tries), hard[level] + taste) + minf(0.20, help * losses):
				break
			losses += 1
			if losses == 5:
				r.stuck[p] += 1
			if losses >= patience:
				r.left[p][b] += 1
				r.quit_at[p][level] = r.quit_at[p].get(level, 0) + 1
				return
	r.tries[p].append(float(tries))
