extends SceneTree
## Finds existing games to compare an idea with, from library/games.tsv and phone_games.tsv. No network, takes about a second.
## godot --headless --path . --script res://addons/botcrowd/find.gd -- tags="Anime,Action" skip=Multiplayer
##   tags=    games that have all of these tags
##   any=     games with more of these tags come first. Together with tags= none of them is needed
##   Nothing at all lists every tag that exists.
##   like=    games that share the most, and the rarest, tags with this one, for example like="Vampire Survivors"
##   skip=    leave out games with these tags
##   phone=1  only games that are also in the table of phone games
##   phone="Merge"   phone games with this word in their name or store genre. Use it alone. Phone games have no tags
##   n=8      games in each list

const DATA := "res://library/games.tsv"
const PHONES := "res://library/phone_games.tsv"
var games: Array[Dictionary] = []
var count := {}   # how many games have each tag

func _initialize() -> void:
	quit(_run())

func _run() -> int:
	var o := preload("cards.gd").options({"tags": "", "any": "", "like": "", "skip": "", "phone": "0", "n": "8"})
	if not o.phone in ["0", "1"]:
		return _phones(o.phone, int(o.n))
	_read()
	var need := _tags(o.tags)
	var want := _tags(o.any)
	var skip := _tags(o.skip)
	if need.has("?") or skip.has("?"):
		return 1
	want = want.filter(func(t: String) -> bool: return t != "?")   # one unknown wish does not stop the search
	var weight := {}
	for t: String in want + need:
		weight[t] = 1.0
	var own := ""
	if o.like != "":
		var base := _game(o.like)
		if base.is_empty():
			printerr("BOTCROWD no game called \"%s\". The table has PC games with at least 300 reviews. For a phone game use phone=\"%s\", otherwise describe it with any=" % [o.like, o.like])
			return 1
		own = base.name
		for i in base.tags.size():
			if not base.tags[i] in want:
				want.append(base.tags[i])
				weight[base.tags[i]] = 1.0 - 0.05 * i   # the first tags describe a game best
		print("%s (%s): %s\n" % [base.name, base.year, ", ".join(base.tags)])
	if need.is_empty() and want.is_empty():
		var all := count.keys()
		all.sort_custom(func(a: String, b: String) -> bool: return count[a] > count[b])
		print("Give me tags=, any= or like=. Tags that exist: ", ", ".join(all))
		return 1
	var found: Array[Dictionary] = []
	for g in games:
		if g.name == own or (o.phone == "1" and g.phone != "1") or skip.any(func(t: String) -> bool: return t in g.tags) or not need.all(func(t: String) -> bool: return t in g.tags):
			continue
		g.fit = 0.0
		for t: String in weight:
			var place: int = g.tags.find(t)
			if place >= 0:
				g.fit += weight[t] * pow(log(float(games.size()) / count[t]), 0.7) * (1.0 - 0.05 * place)   # sharing a rare tag says more
		if g.fit > 0.0:
			found.append(g)
	if found.is_empty():
		print("No game has all of that. Take a tag away, or use any= instead of tags=.")
		return 0
	var best := 0.0
	for g in found:
		best = maxf(best, g.fit)
	for g in found:
		g.fit /= best
	if need.is_empty():
		found = found.filter(func(g: Dictionary) -> bool: return g.fit >= 0.5)   # leave out games that only touch the idea
	print("%d games fit. Players' rating in the middle: %d%% positive." % [found.size(), _middle(found)])
	var n := int(o.n)
	var known := found.duplicate()
	known.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _rank(a) > _rank(b))
	_show("Closest and best known", known.slice(0, n), need + want)
	var loved := found.filter(func(g: Dictionary) -> bool: return "Indie" in g.tags and g.positive >= 90 and g.reviews < 10000 and not g in known.slice(0, n))
	loved.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _rank(a) > _rank(b))
	_show("Smaller independent games that players love", loved.slice(0, n), need + want)
	return 0

## Closeness first, then how many people played it.
func _rank(g: Dictionary) -> float:
	return 12.0 * g.fit + log(g.reviews)

## Words match from their start, so "merge" does not find "Emergency".
func _phones(text: String, n: int) -> int:
	var words := text.to_lower().replace(":", " ").replace("-", " ").split(" ", false)
	var found: Array[PackedStringArray] = []
	var f := FileAccess.open(PHONES, FileAccess.READ)
	f.get_csv_line("\t")
	while not f.eof_reached():
		var c := f.get_csv_line("\t")
		if c.size() < 8:
			continue
		var where := " " + (c[0] + " " + c[7]).to_lower().replace(":", " ").replace(";", " ").replace("-", " ")
		if Array(words).all(func(w: String) -> bool: return (" " + w) in where):
			found.append(c)
	if found.is_empty():
		print("No phone game has \"%s\" in its name or store genre. The table has games with at least 1,000 App Store ratings in the US. Try one word." % text)
		return 0
	var free := found.filter(func(c: PackedStringArray) -> bool: return c[4] == "Free").size()
	print("%d phone games have \"%s\" in their name or store genre. %d are free to download. Most rated first." % [found.size(), text, free])
	print("\n| Game | Year | Stars | Ratings | Price | Ads | Purchases | Store genres |\n|---|---|---|---|---|---|---|---|")
	for c in found.slice(0, n):
		print("| %s | %s | %s | %s | %s | %s | %s | %s |" % [c[0], c[1], c[3], c[2], c[4], c[5], c[6], c[7].replace(";", ", ")])
	return 0

func _show(title: String, list: Array, asked: Array) -> void:
	if list.is_empty():
		return
	print("\n%s\n| Game | Year | Positive | Reviews | In our phone table | Tags |\n|---|---|---|---|---|---|" % title)
	for g: Dictionary in list:
		var tags := Array(g.tags).filter(func(t: String) -> bool: return t in asked)   # what it shares comes first
		tags += Array(g.tags).filter(func(t: String) -> bool: return not t in asked)
		print("| %s | %s | %d%% | %d | %s | %s |" % [g.name, g.year, g.positive, g.reviews, "yes" if g.phone == "1" else "", ", ".join(tags.slice(0, 8))])

func _middle(list: Array[Dictionary]) -> int:
	var v := list.map(func(g: Dictionary) -> int: return g.positive)
	v.sort()
	return v[v.size() / 2]

func _read() -> void:
	var f := FileAccess.open(DATA, FileAccess.READ)
	f.get_csv_line("\t")
	while not f.eof_reached():
		var c := f.get_csv_line("\t")
		if c.size() < 6:
			continue
		var tags := c[5].split(";", false)
		games.append({"name": c[0], "year": c[1], "reviews": int(c[2]), "positive": int(c[3]), "phone": c[4], "tags": tags, "fit": 0.0})
		for t in tags:
			count[t] = count.get(t, 0) + 1

## Tag names as the table writes them, with "?" for each unknown one after saying so.
func _tags(text: String) -> Array:
	var out := []
	for t in text.split(",", false):
		t = t.strip_edges()
		var known := count.keys().filter(func(k: String) -> bool: return k.to_lower() == t.to_lower())
		if known.is_empty():
			var close := count.keys()
			close.sort_custom(func(a: String, b: String) -> bool: return a.to_lower().similarity(t.to_lower()) > b.to_lower().similarity(t.to_lower()))
			printerr("BOTCROWD no tag \"%s\". The closest are: %s" % [t, ", ".join(close.slice(0, 8))])
			out.append("?")
		else:
			out.append(known[0])
	return out

func _game(text: String) -> Dictionary:
	var part := {}
	for g in games:
		if g.name.to_lower() == text.to_lower():
			return g
		if text.to_lower() in g.name.to_lower() and (part.is_empty() or g.reviews > part.reviews):
			part = g
	return part
