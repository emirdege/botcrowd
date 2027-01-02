extends SceneTree
## The way of a player through the game: first minute, screens, what brings them back, ads and shop.
## Finds what breaks a rule of the stores or loses people, and plays a week and a month with it, before any of it is built.
## godot --headless --path GAME --script BOTCROWD/addons/botcrowd/journey.gd
##   file=res://journey.json   library/journey/README.md explains it
##   out=                      folder for journey.html (default: botcrowd_out in the project)
## A PROBLEM breaks a store rule or leaves the player stuck. A note is our advice. Ends with exit code 1 if there are problems.
## The players are guesses. They show what your plan does to somebody who plays so and so often, not how many will stay.

const Files := preload("brief_files.gd")
const Alone := preload("alone.gd")
const Page := preload("journey_page.gd")
const EARN := ["ads", "shop", "both", "once", "none"]
const FIELDS := {
	"": ["game", "genre", "language", "words", "audience", "earn", "currency", "round", "screens", "first_minutes", "opens", "back", "ads", "shop", "ask", "assume", "later"],
	"round": ["count", "seconds", "win", "results"],
	"screens": ["name", "start", "for", "main", "leads_to", "picture"],
	"first_minutes": ["at", "what", "play"],
	"back": ["what", "hours", "from_round", "misses"],
	"ads": ["kind", "where", "from_round", "every", "seconds", "gives", "a_day"],
	"shop": ["id", "price", "kind", "odds", "restore", "helps", "about", "gives"],
	"ask": ["what", "round", "after"],
	"later": ["what", "day", "every", "many"],
}
const MONTH := 30
const QUIET := 3             # so many days without anything new, and people who come every day have seen it all
## How often somebody comes and how many minutes they stay. These are guesses of ours.
const PLAYERS := {
	"looks in once": {"visits": 1, "minutes": 6, "days": 1, "watches": 0.2},
	"a bit every day": {"visits": 2, "minutes": 8, "days": 7, "watches": 0.5},
	"loves it": {"visits": 4, "minutes": 15, "days": 7, "watches": 0.8},
	"only at the weekend": {"visits": 2, "minutes": 20, "days": 2, "watches": 0.4},
}

var o := {"file": "res://journey.json", "out": "res://botcrowd_out"}
var j := {}
var found: Array = []

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2 and o.has(kv[0]):
			o[kv[0]] = kv[1]
		else:
			printerr("BOTCROWD unknown option ", arg)
	var text := FileAccess.get_file_as_string(o.file)
	var json := JSON.new()
	if text == "" or json.parse(text) != OK or not json.data is Dictionary:
		print("BOTCROWD cannot read %s%s. library/journey/README.md shows one" % [o.file, "" if text == "" else ", line %d: %s" % [json.get_error_line() + 1, json.get_error_message()]])
		quit(2)
		return
	j = json.data
	_known()
	_screens()
	_first()
	_ads()
	_shop()
	_ask()
	_back()
	var week := {}
	for who: String in PLAYERS:
		week[who] = _play(PLAYERS[who])
	_judge(week)
	var month := _month()
	var money := _money(week)
	var bad := 0
	for level: String in ["problem", "note"]:
		for one: Array in found:
			if one[0] == level:
				bad += int(level == "problem")
				print("BOTCROWD %s %s" % ["PROBLEM" if level == "problem" else "note", one[1]])
	print("\n%-20s %7s %7s %9s %10s %8s %s" % ["one week", "visits", "rounds", "minutes", "full ads", "chosen", "sees for the first time"])
	for who: String in week:
		var w: Dictionary = week[who]
		print("%-20s %7d %7d %9d %10d %8.1f %s" % [who, w.visits, w.rounds, w.minutes, w.full, w.chosen, ", ".join(PackedStringArray(w.opened))])
	print("\n%d days of somebody who plays every day. New on day: %s" % [MONTH, ", ".join(PackedStringArray(month.keys().map(func(d: int) -> String: return "%d (%s)" % [d, ", ".join(PackedStringArray(month[d]))])))])
	for line: String in money:
		print(line)
	var out := Alone.folder(o.out)
	DirAccess.make_dir_recursive_absolute(out)
	var file := FileAccess.open(out.path_join("journey.html"), FileAccess.WRITE)
	file.store_string(Page.html(j, found, week, money))
	file.close()
	print("BOTCROWD %d problem%s. The page: %s" % [bad, "" if bad == 1 else "s", out.path_join("journey.html")])
	quit(1 if bad else 0)

func _say(level: String, text: String) -> void:
	found.append([level, text])

func _known() -> void:
	for key: String in j:
		if not key in FIELDS[""]:
			_say("note", "\"%s\" is not a field, so nothing checks it" % key)
		elif FIELDS.has(key):
			var parts: Array = [j[key]] if key == "round" else (j[key].values() if j[key] is Dictionary else (j[key] if j[key] is Array else []))
			for part: Variant in parts:
				if not part is Dictionary:
					_say("problem", "%s: every entry has to be a {...} with fields" % key)
					continue
				for field: String in part:
					if not field in FIELDS[key]:
						_say("note", "%s: \"%s\" is not a field, so nothing checks it" % [key, field])
	if not j.get("earn", "") in EARN:
		_say("problem", "earn has to be one of " + ", ".join(EARN))
	if _round("seconds") <= 0:
		_say("problem", "round.seconds is missing: how long is one round, level or match?")

func _round(key: String, usual := 0.0) -> float:
	return Files.num(Files.of(j, "round"), key, usual)

func _all(key: String) -> Array:
	return Files.list(j, key).filter(func(x: Variant) -> bool: return x is Dictionary)

func _child() -> bool:
	return j.get("audience", "") in ["kids", "children"]

# ---- screens ----

func _screens() -> void:
	var screens := Files.of(j, "screens")
	if screens.is_empty():
		_say("problem", "no screens: which ones are there, and which button leads where?")
		return
	var start := ""
	for id: String in screens:
		if screens[id].get("start", false):
			start = id
		for to: Variant in Files.list(screens[id], "leads_to"):
			if not screens.has(to):
				_say("problem", "%s leads to \"%s\", which is no screen" % [id, to])
		if Files.list(screens[id], "leads_to").is_empty():
			_say("problem", "there is no way out of " + id)
		if str(screens[id].get("main", "")) == "":
			_say("note", "%s has no main button. What should the player do here first?" % id)
	if start == "":
		_say("problem", "no screen says \"start\": true")
		return
	var steps := {start: 0}
	var open: Array = [start]
	while not open.is_empty():
		var id: String = open.pop_front()
		for to: Variant in Files.list(screens[id], "leads_to"):
			if screens.has(to) and not steps.has(to):
				steps[to] = steps[id] + 1
				open.append(to)
	for id: String in screens:
		if not steps.has(id):
			_say("problem", "nothing leads to " + id)
		else:
			screens[id].steps = steps[id]
	if steps.has("game") and steps.game > 1:
		_say("note", "it takes %d touches from the first screen to play. One or none keeps more people" % steps.game)
	if j.get("earn", "") in ["ads", "shop", "both", "once"] and not _all("shop").is_empty() and not screens.has("shop") and not screens.has("unlock"):
		_say("note", "things are sold, but there is no screen called shop or unlock")
	if not screens.has("settings"):
		_say("note", "no settings screen: sound, language, less movement, restore purchases")

func _first() -> void:
	var play := INF
	for x: Dictionary in _all("first_minutes"):
		if x.get("play", false):
			play = minf(play, Files.num(x, "at"))
	if play == INF:
		_say("problem", "first_minutes: nothing is marked \"play\": true. When does the player do something for the first time?")
	elif play > 20:
		_say("note", "the player waits %d s before doing anything. Apple advises to begin with play, without splash screens, menus and agreements" % play)

# ---- money ----

func _ads() -> void:
	var ads := _all("ads")
	var full := ads.filter(func(a: Dictionary) -> bool: return a.get("kind", "") == "full")
	if j.get("earn", "") in ["shop", "once", "none"] and not ads.is_empty():
		_say("problem", "earn is \"%s\", but there are ads" % j.earn)
	if j.get("earn", "") in ["ads", "both"] and ads.is_empty():
		_say("problem", "earn is \"%s\", but no ad is planned" % j.earn)
	for a: Dictionary in ads:
		var where := str(a.get("where", ""))
		if not a.get("kind", "") in ["full", "chosen", "banner"]:
			_say("problem", "an ad needs a kind: full (between rounds), chosen (the player taps for a reward) or banner")
		elif a.kind == "full":
			if where in ["before_level", "during", "level_start", "on_button"]:
				_say("problem", "a full-screen ad at \"%s\". Google Play forbids it: the player has just chosen something else. Put it after the results" % where)
			if where == "after_loss":
				_say("note", "a full-screen ad right after a loss punishes twice. After a win or a finished chapter it hurts less")
			if where == "app_open" and Files.num(a, "from_round") <= 0:
				_say("note", "an ad is the first thing a new player sees. Give it a from_round")
			if Files.num(a, "from_round") < 3 and where != "app_open":
				_say("note", "the first full-screen ad comes in round %d. Let people like the game first" % (int(Files.num(a, "from_round")) + 1))
			if Files.num(a, "every") <= 0:
				_say("note", "a full-screen ad without \"every\" (seconds between two) comes after each short round")
		elif a.kind == "chosen" and str(a.get("gives", "")) == "":
			_say("problem", "an ad the player chooses has to say what it gives")
	if not full.is_empty() and not _all("shop").any(func(s: Dictionary) -> bool: return s.get("kind", "") == "no_ads"):
		_say("note", "full-screen ads, but no purchase that removes them. It is the one that people ask for")
	if _child() and not ads.is_empty():
		_say("note", "ads in a game for children: personal ads are forbidden there, and both stores have rules of their own. Read them first")

func _shop() -> void:
	var shop := _all("shop")
	if j.get("earn", "") in ["shop", "both", "once"] and shop.is_empty():
		_say("problem", "earn is \"%s\", but nothing is sold" % j.earn)
	if j.get("earn", "") == "none" and not shop.is_empty():
		_say("problem", "earn is \"none\", but something is sold")
	if j.get("earn", "") == "once" and shop.filter(func(s: Dictionary) -> bool: return s.get("kind", "") != "unlock").size() > 0:
		_say("note", "\"once\" means one purchase that opens everything. Anything else in the shop breaks that promise")
	for s: Dictionary in shop:
		var id := str(s.get("id", "?"))
		if not s.get("kind", "") in ["unlock", "no_ads", "coins", "looks", "random", "season"]:
			_say("problem", "%s needs a kind: unlock, no_ads, coins, looks, random or season" % id)
		if Files.num(s, "price") <= 0:
			_say("problem", "%s has no price" % id)
		if s.get("kind", "") in ["unlock", "no_ads"] and not s.get("restore", false):
			_say("problem", "%s: Apple requires a way to restore it on a new phone. Plan the button and say \"restore\": true" % id)
		if s.get("kind", "") == "random":
			if not s.get("odds", false):
				_say("problem", "%s: the chances have to be shown before buying (Apple 3.1.1)" % id)
			if _child():
				_say("problem", "%s: chance for money in a game for children. Leave it out" % id)
		if s.get("helps", false):
			_say("note", "%s makes winning easier. Let bots without money play first: `run.gd` shows whether they meet a wall" % id)
		if s.get("kind", "") == "coins":
			_say("note", "%s: write the price in real money next to things that cost coins. EU consumer offices ask for it" % id)

func _ask() -> void:
	for a: Dictionary in _all("ask"):
		var what := str(a.get("what", ""))
		if Files.num(a, "round") < 1:
			_say("problem" if what == "rating" else "note", "\"%s\" is asked before the player has played. Wait until it is worth something to them" % what)
		if what == "rating" and a.get("after", "") == "loss":
			_say("note", "asking for a rating after a loss")
		if what == "notifications" and _all("back").filter(func(b: Dictionary) -> bool: return Files.num(b, "hours") > 0).is_empty():
			_say("note", "notifications, but nothing gets ready while the player is away. What would they say?")

func _back() -> void:
	var back := _all("back")
	if back.is_empty() and j.get("earn", "") in ["ads", "both", "shop"]:
		_say("note", "nothing brings the player back tomorrow, and a free game earns only from people who come back")
	for b: Dictionary in back:
		if b.get("misses", "") == "lost":
			_say("note", "%s takes something away from people who were busy for a day. Pausing is kinder and brings them back as well" % b.get("what", ""))

# ---- a week ----

func _play(p: Dictionary) -> Dictionary:
	var w := {"visits": 0, "rounds": 0, "minutes": 0.0, "full": 0, "chosen": 0.0, "opened": [], "ready": 0, "first": -1, "ad_share": 0.0, "log": [], "on": {}}
	var length := maxf(_round("seconds"), 1.0) + _round("results", 8.0)
	var opens := Files.of(j, "opens")
	var back := _all("back")
	var taken := {}
	var clock := 0.0             # seconds of play so far
	var last_ad := -INF
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for day: int in p.days:
		var used := {}
		for visit: int in p.visits:
			w.visits += 1
			var hour: float = day * 24.0 + 9.0 + visit * 13.0 / maxf(p.visits, 1)
			var ready := false
			for b: Dictionary in back:
				if w.rounds >= Files.num(b, "from_round") and hour - float(taken.get(b.get("what", ""), -INF)) >= Files.num(b, "hours", 24):
					ready = true
					taken[b.get("what", "")] = hour
			w.ready += int(ready)
			for a: Dictionary in _all("ads"):
				if a.get("kind", "") == "full" and a.get("where", "") == "app_open" and w.rounds >= Files.num(a, "from_round") and clock - last_ad >= Files.num(a, "every"):
					last_ad = _ad(w, a, clock)
			for n: int in maxi(1, roundi(p.minutes * 60.0 / length)):
				w.rounds += 1
				clock += length
				w.minutes += length / 60.0
				for what: String in opens:
					if w.rounds >= Files.num(opens, what) and not what in w.opened:
						w.opened.append(what)
						w.on[what] = day + 1
						w.log.append([w.rounds, what])
				var won := rng.randf() < _round("win", 0.7)
				for a: Dictionary in _all("ads"):
					var where := str(a.get("where", ""))
					if w.rounds < Files.num(a, "from_round") or where == "app_open" or where == "after_win" and not won or where == "after_loss" and won:
						continue
					if a.get("kind", "") == "full" and clock - last_ad >= Files.num(a, "every"):
						last_ad = _ad(w, a, clock)
					elif a.get("kind", "") == "chosen" and float(used.get(a.get("gives", ""), 0)) < Files.num(a, "a_day", INF):
						# Nobody takes every offer.
						used[a.get("gives", "")] = used.get(a.get("gives", ""), 0.0) + p.watches * 0.3
						w.chosen += p.watches * 0.3
	return w

## {day: [what is new]}. New is what this player has never met: something that opens, or something of "later".
## The same daily reward again is not new, and the next level alone is not either.
func _month() -> Dictionary:
	var p: Dictionary = PLAYERS["a bit every day"].duplicate()
	p.days = MONTH
	var fresh := {}
	var w := _play(p)
	for what: String in w.on:
		fresh.get_or_add(int(w.on[what]), []).append(what)
	for x: Dictionary in _all("later"):
		var day := int(Files.num(x, "day"))
		var every := int(Files.num(x, "every"))
		var many := int(Files.num(x, "many", 1))      # how many different ones there are. After that it repeats
		if day < 1 or many > 1 and every < 1:
			_say("problem", "later: \"%s\" needs the day it comes first, and with many= also every=, the days between two of them" % x.get("what", ""))
			continue
		for i in many:
			if day + i * every <= MONTH:
				fresh.get_or_add(day + i * every, []).append("%s%s" % [x.get("what", ""), " %d" % (i + 1) if many > 1 else ""])
	var out := {}
	var last := 0
	var quiet := []
	for day in range(1, MONTH + 2):
		if fresh.has(day) or day > MONTH:
			if day - last - 1 >= QUIET:
				quiet.append("%d to %d" % [last + 1, day - 1])
			last = day
			if fresh.has(day):
				out[day] = fresh[day]
	if not quiet.is_empty():
		_say("note", "nothing new for somebody who plays every day on day %s. Spread what opens, or plan more under \"later\": guests, places, rules, a changed season" % ", ".join(PackedStringArray(quiet)))
	return out

func _ad(w: Dictionary, a: Dictionary, clock: float) -> float:
	w.full += 1
	w.ad_share += Files.num(a, "seconds", 15)
	if w.first < 0:
		w.first = w.rounds
	return clock

func _judge(week: Dictionary) -> void:
	var length := maxf(_round("seconds"), 1.0) + _round("results", 8.0)
	for who: String in week:
		var w: Dictionary = week[who]
		w.ad_share = w.ad_share / maxf(w.minutes * 60.0 + w.ad_share, 1.0)
	var daily: Dictionary = week["a bit every day"]
	if daily.ad_share > 0.1:
		_say("note", "somebody who plays every day spends %d%% of the time in full-screen ads" % roundi(daily.ad_share * 100))
	if not _all("back").is_empty() and daily.ready < daily.visits * 0.5:
		_say("note", "in %d of %d visits nothing new waits for somebody who plays every day" % [daily.visits - daily.ready, daily.visits])
	var opens := Files.of(j, "opens")
	var never := opens.keys().filter(func(k: String) -> bool: return not k in daily.opened)
	if not never.is_empty():
		_say("note", "after a week of playing every day still not seen: " + ", ".join(PackedStringArray(never)))
	var by := {}
	for k: String in opens:
		by[opens[k]] = by.get(opens[k], []) + [k]
	for n: Variant in by:
		if by[n].size() > 1:
			_say("note", "%s open at once in round %d. One new thing at a time" % [" and ".join(PackedStringArray(by[n])), n])
	if _round("count") > 0 and daily.rounds * _round("win", 0.7) > _round("count"):
		_say("note", "somebody who plays every day has won all %d levels after about %d days. What is there then? More levels, a daily one, or stars worth collecting" % [_round("count"), maxi(1, floori(_round("count") / (daily.rounds * _round("win", 0.7) / 7.0)))])
	var special: Array = opens.keys().filter(func(k: String) -> bool: return Files.num(opens, k) <= week["looks in once"].rounds)
	if not opens.is_empty() and special.is_empty():
		_say("note", "somebody who looks in for six minutes sees nothing new open")

## Only with the person's own numbers: we have no honest ones for a game that does not exist.
func _money(week: Dictionary) -> Array:
	var a := Files.of(j, "assume")
	if a.is_empty() or not j.get("earn", "") in ["ads", "shop", "both", "once"]:
		return ["\nNo sum about money: put your own guesses into \"assume\" (see library/journey/README.md)"]
	var share := Files.of(a, "players")
	var total := 0.0
	var each := 0.0
	for who: String in week:
		var part := Files.num(share, who, 1.0 / week.size())
		total += part
		each += part * (week[who].full * Files.num(a, "full_ad") + week[who].chosen * Files.num(a, "chosen_ad"))
	each /= maxf(total, 0.0001)
	var buyers := Files.num(a, "buyers")
	var basket := Files.num(a, "basket") * (1.0 - Files.num(a, "store_share", 0.3))
	var both := each + buyers * basket
	var lines: Array = ["\nWith your own guesses, for each new player in the first week: ads %.3f, shop %.3f, together %.3f" % [each, buyers * basket, both]]
	if both > 0 and Files.num(a, "wanted") > 0:
		lines.append("New players needed each month for %s: about %d" % [str(a.wanted), ceili(a.wanted / both)])
	if both > 0 and Files.num(a, "price_of_a_player") > 0:
		lines.append("One player costs %s in advertising: %s" % [str(a.price_of_a_player), "earned back in the first week" if both >= a.price_of_a_player else "not earned back in the first week, so buying players loses money at first"])
	return lines
