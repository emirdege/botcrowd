extends SceneTree
## Tries a level plan before any level exists: you say how many players should win, and simulated players show what that does.
## godot --headless --path . --script res://addons/botcrowd/plan.gd -- plan=95x10,85x20,75x30,70x40 peak=10:20 help=3
##   plan=       first-try wins of a regular player in percent, times the number of levels
##   peak=10:20  every 10th level is won 20 points less often, and the one after it is as easy as the first level
##   help=3      each loss in a row makes the level 3 points easier, up to 20 points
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
	var o := Cards.options({"plan": "", "peak": "", "help": "0", "minutes": "1.5", "n": "300", "patience": "12", "seed": "1", "out": "res://botcrowd_out/plan.md"})
	var wins: Array[float] = []
	for part: String in o.plan.split(",", false):
		var bits: PackedStringArray = part.split("x")
		if bits.size() > 2 or not bits[0].is_valid_float() or (bits.size() == 2 and not bits[1].is_valid_int()) or float(bits[0]) <= 0.0 or float(bits[0]) >= 100.0:
			printerr("BOTCROWD cannot read \"%s\" in the plan. Write it like plan=95x10,85x20 with percentages between 0 and 100" % part)
			return 1
		for i in (int(bits[1]) if bits.size() == 2 else 1):
			wins.append(float(bits[0]))
	if wins.is_empty() or int(o.n) < 1 or int(o.patience) < 1:
		printerr("BOTCROWD needs a plan such as plan=95x10,85x20, and n and patience of 1 or more")
		return 1
	if o.peak != "":
		var bits: PackedStringArray = o.peak.split(":")
		if bits.size() != 2 or int(bits[0]) < 2 or float(bits[1]) <= 0.0:
			printerr("BOTCROWD cannot read peak=%s. Write it like peak=10:20" % o.peak)
			return 1
		var first := wins[0]
		for i in range(int(bits[0]) - 1, wins.size(), int(bits[0])):
			wins[i] = maxf(5.0, wins[i] - float(bits[1]))
			if i + 1 < wins.size():
				wins[i + 1] = maxf(wins[i + 1], first)
	# A win rate becomes a difficulty for a regular player who has practised up to that level.
	var hard: Array[float] = []
	var tries := 0.0
	for w in wins:
		hard.append(Contest.skill("regular", tries) - log(w / (100.0 - w)) / 9.0)
		tries += 100.0 / w
	var who: Array = Contest.PLAYERS.keys()
	var blocks := ceili(float(wins.size()) / BLOCK)
	var spent := {}    # tries in each block, by players who reached it
	var reached := {}
	var stuck := {}    # players who lost five times or more in a row there
	var left := {}
	var quit_at := {}
	var minutes := {}
	for p: String in who:
		for d: Dictionary in [spent, reached, stuck, left]:
			d[p] = []
			d[p].resize(blocks)
			d[p].fill(0.0)
		minutes[p] = []
		for i in int(o.n):
			_live(p, hard, float(o.help) / 100.0, int(o.patience), hash([int(o.seed), i]), spent[p], reached[p], stuck[p], left[p], quit_at, minutes[p])
	var lines: Array[String] = ["# A plan of %d levels" % wins.size(), "",
		"%s simulated players for each skill: %s. They improve with practice and leave after %s losses in a row." % [o.n, ", ".join(who), o.patience], "",
		"| Levels | Tries per level: %s | Stuck for 5 tries or more | Left the game by then |" % " / ".join(who), "|---|---|---|---|"]
	var gone := {}
	for b in blocks:
		var size := mini(BLOCK, wins.size() - b * BLOCK)
		var a: Array[String] = []
		var s: Array[String] = []
		var l: Array[String] = []
		for p: String in who:
			gone[p] = gone.get(p, 0.0) + left[p][b]
			a.append("%.1f" % (spent[p][b] / reached[p][b] / size) if reached[p][b] > 0 else "-")
			s.append("%.0f%%" % (100.0 * stuck[p][b] / reached[p][b]) if reached[p][b] > 0 else "-")
			l.append("%.0f%%" % (100.0 * gone[p] / int(o.n)))
		lines.append("| %d-%d | %s | %s | %s |" % [b * BLOCK + 1, b * BLOCK + size, " / ".join(a), " / ".join(s), " / ".join(l)])
	lines.append("")
	for p: String in who:
		lines.append("- %s: %s" % [p.capitalize(), "nobody finishes" if minutes[p].is_empty() else "%.0f%% finish, after %.1f hours of play for the middle one" % [100.0 * minutes[p].size() / int(o.n), Cards.median(minutes[p]) * float(o.minutes) / 60.0]])
	var worst: Array = quit_at.keys()
	worst.sort_custom(func(x: int, y: int) -> bool: return quit_at[x] > quit_at[y] or (quit_at[x] == quit_at[y] and x < y))
	if not worst.is_empty():
		lines.append("- Most players leave at level %s." % ", ".join(worst.slice(0, 3).map(func(x: int) -> String: return "%d (%d of %d)" % [x + 1, quit_at[x], int(o.n) * who.size()])))
	lines += ["", "Skill, practice and patience are guesses. Use this to compare two plans, not to predict how many real players will leave."]
	Cards.write(o.out, lines)
	return 0

func _live(p: String, hard: Array[float], help: float, patience: int, seed_: int, spent: Array, reached: Array, stuck: Array, left: Array, quit_at: Dictionary, minutes: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var tries := 0
	var was_stuck := -1
	for level in hard.size():
		var b := level / BLOCK
		if level % BLOCK == 0:
			reached[b] += 1
		var taste := rng.randfn(0.0, TASTE)
		var losses := 0
		while true:
			tries += 1
			spent[b] += 1
			var won := Challenge.chance(Contest.skill(p, tries), hard[level] + taste) + minf(0.20, help * losses)
			if rng.randf() < won:
				break
			losses += 1
			if losses == 5 and was_stuck != b:
				was_stuck = b
				stuck[b] += 1
			if losses >= patience:
				left[b] += 1
				quit_at[level] = quit_at.get(level, 0) + 1
				return
	minutes.append(float(tries))
