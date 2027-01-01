extends SceneTree
## Plays 30 days of an idle game by its own rules, with four kinds of people, without paying and with paying side by side.
## godot --headless --path GAME --script res://addons/botcrowd/idle.gd -- adapter=res://botcrowd_adapter.gd
##   days=30   n=10 players of each kind   seed=1   quiet=3 days without anything new that are worth a line
##   out=      folder for idle.md and idle.json (default: botcrowd_out/idle in the project)
## Who comes how often is a guess, see library/players.md in the botcrowd repository. Nobody in here gets bored, is afraid to miss
## something or is tired of ads: there are no measurements for that. So this never says how many people stay or pay.

const Journey := preload("journey.gd")
## ads: chance to take an ad that is offered. money: what this player spends in all. The bots pay as soon as it helps.
const PURSES := {"never pays": {"ads": 0.0, "money": 0.0}, "watches ads": {"ads": 0.9, "money": 0.0}, "pays": {"ads": 0.0, "money": 10.0}}
const DAYS := [1, 2, 3, 7, 14, 21, 30]
var o := {"adapter": "res://botcrowd_adapter.gd", "days": "30", "n": "10", "seed": "1", "quiet": "3", "out": "res://botcrowd_out/idle"}

## The game runs in a second process with a save folder of its own, so that nothing in it can reach the player's save.
func _initialize() -> void:
	if "worker=yes" in OS.get_cmdline_user_args():
		return
	var home := ProjectSettings.globalize_path("res://botcrowd_out/idle_userdata")
	DirAccess.make_dir_recursive_absolute(home)
	var hide := FileAccess.open(home.get_base_dir().path_join(".gdignore"), FileAccess.WRITE)
	hide.close()
	OS.set_environment("BOTCROWD", "1")
	for key: String in ["XDG_DATA_HOME", "APPDATA"] + (["HOME"] if OS.get_name() == "macOS" else []):
		OS.set_environment(key, home)
	var said := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/idle.gd", "--", "worker=yes"] + Array(OS.get_cmdline_user_args()), said, true)
	print(str(said[0]).strip_edges())
	quit(code)

func _process(_delta: float) -> bool:      # on the first frame, when the game's autoloads are ready
	if not "worker=yes" in OS.get_cmdline_user_args():
		return true
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	var script: GDScript = load(o.adapter) if FileAccess.file_exists(o.adapter) else null
	var a: Variant = script.new() if script and script.can_instantiate() else null
	if a == null or not a.has_method("reached"):
		printerr("BOTCROWD needs adapter= with a script that extends BotcrowdIdleAdapter. If it does, run check_adapter.gd first: it also tells Godot about the new classes")
		quit(1)
		return true
	var lives := []
	for who: String in Journey.PLAYERS:
		for purse: String in PURSES:
			for i in int(o.n):
				lives.append(live(a, who, purse, i, int(o.days), int(o.seed)))
	var facts := findings(lives, int(o.days), int(o.quiet))
	var text := page(lives, facts, int(o.days))
	var dir := ProjectSettings.globalize_path(o.out)
	DirAccess.make_dir_recursive_absolute(dir)
	for file: Array in [["idle.md", text], ["idle.json", JSON.stringify({"findings": facts, "lives": lives})]]:
		var f := FileAccess.open(dir.path_join(file[0]), FileAccess.WRITE)
		f.store_string(file[1])
		f.close()
	print(text)
	preload("alone.gd").played("idle.gd", "%d players, %s days each" % [lives.size(), o.days])
	print("BOTCROWD %d players, %s days each. Written to %s" % [lives.size(), o.days, dir.path_join("idle.md")])
	quit()
	return true

## One player from the first day to the last. The same visits for every purse, so money is the only difference.
static func live(a: Object, who: String, purse: String, nr: int, days: int, seed_: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/%s/%d" % [seed_, who, nr])
	var luck := RandomNumberGenerator.new()
	luck.seed = rng.seed + 1
	a.new_player(rng)
	var habit: Dictionary = Journey.PLAYERS[who]
	var out := {"who": who, "purse": purse, "nr": nr, "new": {}, "count": [], "income": [], "spent": 0.0, "ads": 0, "waits": 0, "visits": 0, "strange": ""}
	var clock := 0.0      # seconds since the start
	var boosts := {}
	for day in days:
		var today: bool = habit.days >= 7 or (day % 7 in [5, 6] if habit.days == 2 else day % 7 == 0) or day == 0
		if today:
			for v in int(habit.visits):
				var at: float = (day + (v + rng.randf_range(0.2, 0.8)) / habit.visits * 0.9) * 86400.0
				if at > clock:
					a.pass_time(at - clock, false)
					clock = at
				var bought := _visit(a, PURSES[purse], float(habit.minutes) * 60.0 * rng.randf_range(0.7, 1.3), luck, out, boosts, clock)
				clock += bought[1]
				out.visits += 1
				out.waits += int(bought[0] == 0)      # came, and there was nothing to do
				for name_: Variant in a.reached():
					if not out.new.has(str(name_)):
						out.new[str(name_)] = day + 1
		out.count.append(out.new.size())
		out.income.append(a.income())
		if out.strange == "" and (is_nan(a.coins()) or is_inf(a.coins()) or a.coins() < 0.0 or a.coins() > 9.0e18):
			out.strange = "the coins are %s on day %d" % [a.coins(), day + 1]
	return out

## One visit: look every ten seconds, buy what pays for itself soonest, tap in the first two minutes. [things bought, seconds]
static func _visit(a: Object, purse: Dictionary, seconds: float, luck: RandomNumberGenerator, out: Dictionary, boosts: Dictionary, clock: float) -> Array:
	var bought := 0
	var t := 0.0
	while t < seconds:
		for tries in 50:      # no more in one look, in case that a price does not grow
			var best := {}
			var worth := 0.0
			for x: Dictionary in a.offers():
				if x.pay == "ad" and boosts.get(x.id, -INF) > clock + t:
					continue
				if x.pay == "ad" and luck.randf() > purse.ads:
					boosts[x.id] = clock + t + 60.0      # asked again in a minute, not in every look
					continue
				if x.pay == "money" and out.spent + x.price > purse.money or x.pay == "coins" and x.price > a.coins():
					continue
				var value: float = INF if x.pay != "coins" else (x.gain + 0.000001) / maxf(x.price, 0.000001)
				if value > worth:
					worth = value
					best = x
			if best.is_empty():
				break
			if not a.buy(best.id):
				if out.strange == "":
					out.strange = "the shop offers %s, but buying it was refused" % best.id
				break
			bought += 1
			out.spent += best.price if best.pay == "money" else 0.0
			if best.pay == "ad":
				out.ads += 1
				boosts[best.id] = clock + t + maxf(60.0, best.get("lasts", 0.0))
		if t < 120.0:
			for i in 40:
				a.tap()
		a.pass_time(10.0, true)
		t += 10.0
	return [bought, t]

static func findings(lives: Array, days: int, quiet: int) -> Array:
	var out := []
	for l: Dictionary in lives:
		if l.strange != "":
			out.append({"kind": "strange", "text": "%s, %s: %s." % [l.who, l.purse, l.strange]})
			break
	for who: String in Journey.PLAYERS:
		var free := lives.filter(func(l: Dictionary) -> bool: return l.who == who and l.purse == "never pays")
		if free.is_empty():
			continue
		# The longest time without anything new, for each player on their own. Then the middle one of them.
		var waits := free.map(func(l: Dictionary) -> Array:
			var most_ := [0, 0]
			var from := 1
			for day in range(1, days):
				if l.count[day] != l.count[day - 1]:
					from = day + 1
				elif day - from + 1 > most_[0]:
					most_ = [day - from + 1, from]
			return most_)
		waits.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
		var worst: Array = waits[(waits.size() - 1) / 2]
		var gap: int = quiet if Journey.PLAYERS[who].days >= 7 else 7 + quiet      # who comes once a week finds something new once a week at best
		if worst[0] >= gap:
			var end: bool = worst[1] + worst[0] >= days
			out.append({"kind": "quiet", "who": who, "from": worst[1] + 1, "days": worst[0], "text": "%s, never pays: nothing new from day %d %s. If something is still to come, it is too dear for this long. If not, they have seen everything." % [who, worst[1] + 1, "until the end" if end else "to day %d" % (worst[1] + worst[0])]})
		var pays := lives.filter(func(l: Dictionary) -> bool: return l.who == who and l.purse == "pays")
		var ahead := 0
		var most := [0, 0.0, 0.0]
		for day in days:
			var a := middle(free.map(func(l: Dictionary) -> float: return l.count[day]))
			var b := middle(pays.map(func(l: Dictionary) -> float: return l.count[day]))
			if b - a > most[1] - most[2]:
				most = [day + 1, b, a]
			ahead = maxi(ahead, int(b - a))
		if ahead >= 2:
			out.append({"kind": "ahead", "who": who, "day": most[0], "text": "%s: on day %d who pays has reached %d things, who never pays %d." % [who, most[0], most[1], most[2]]})
		var idle := middle(free.map(func(l: Dictionary) -> float: return float(l.waits) / l.visits))
		if idle >= 0.3:
			out.append({"kind": "nothing_to_do", "who": who, "text": "%s, never pays: in %d%% of the visits there was nothing to buy." % [who, roundi(idle * 100.0)]})
	return out

static func middle(v: Array) -> float:
	v = v.duplicate()
	v.sort()
	return 0.0 if v.is_empty() else (v[(v.size() - 1) / 2] + v[v.size() / 2]) / 2.0

static func page(lives: Array, facts: Array, days: int) -> String:
	var shown := DAYS.filter(func(d: int) -> bool: return d <= days)
	var text := "# %d days, by the rules of the game\n\nSimulated players who follow the visits of `journey.gd`. That is a guess. They never get bored, so this does not say who stays or pays.\n\n## Worth a look\n%s\n\n## How many things they have reached (middle player)\n| who | purse | %s | visits with nothing to buy | ads | money |\n|---|---|%s---|---|---|\n" % [
		days, "- " + "\n- ".join(facts.map(func(f: Dictionary) -> String: return f.text)) if facts else "Nothing stands out.", " | ".join(shown.map(func(d: int) -> String: return "day %d" % d)), "---|".repeat(shown.size())]
	for who: String in Journey.PLAYERS:
		for purse: String in PURSES:
			var some := lives.filter(func(l: Dictionary) -> bool: return l.who == who and l.purse == purse)
			text += "| %s | %s | %s | %d%% | %d | %.2f |\n" % [who, purse, " | ".join(shown.map(func(d: int) -> String: return str(roundi(middle(some.map(func(l: Dictionary) -> float: return l.count[d - 1])))))),
				roundi(100.0 * middle(some.map(func(l: Dictionary) -> float: return float(l.waits) / l.visits))), roundi(middle(some.map(func(l: Dictionary) -> float: return l.ads))), middle(some.map(func(l: Dictionary) -> float: return l.spent))]
	text += "\n## When they reach it (middle day of those who do, players who never pay)\n| what | %s |\n|---|%s\n" % [" | ".join(Journey.PLAYERS.keys()), "---|".repeat(Journey.PLAYERS.size())]
	var names := {}
	for l: Dictionary in lives:
		for name_: String in l.new:
			names[name_] = mini(names.get(name_, 999), l.new[name_])
	var order: Array = names.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return names[a] < names[b])
	for name_: String in order:
		text += "| %s | %s |\n" % [name_, " | ".join(Journey.PLAYERS.keys().map(func(who: String) -> String:
			var when := lives.filter(func(l: Dictionary) -> bool: return l.who == who and l.purse == "never pays" and l.new.has(name_)).map(func(l: Dictionary) -> float: return l.new[name_])
			return "%d" % middle(when) if when else "not in time"))]
	return text
