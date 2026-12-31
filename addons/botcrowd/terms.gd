extends SceneTree
## From what people say to the professional term, with a prompt or a value to start with. No network. Reads library/terms.json and craft.md.
## godot --headless --path GAME --script BOTCROWD/addons/botcrowd/terms.gd -- find="karakterin kenarı parlasın"
##   find="..."     in any language of library/terms.json, in everyday words
##   recipes=yes    terms that belong together, for a feeling such as "make a boss feel powerful"
##   id=rim-light   everything about one term, with its prompt
##   area=camera    all terms of an area. Without options: the areas
##   lang=tr        language of the answer (default: en)
##   web=yes        prompts for a web game instead of Godot, where there are two
##   show=5         how many

## Words that say nothing about what is meant.
const EMPTY := "a an the i my me it its is are be to of in on at and or for with when do does how make makes want like add should would can cant don t s so very more some this that there no not just get thing look looks game games bir bu su o ve ile de da mi mu gibi icin ne nasil cok daha ben benim olsun yap yapmak istiyorum ekle ekleyecegim var yok sey seyi oyun oyunda oyunum oyunumda oyunun olarak biraz hep duruyor dursun gorunuyor gorunsun hissettirmiyor hissettirsin hissettiriyor der die das ein eine ich mein meine es ist sind soll sollen wie mit und oder fur im den dem zu nicht mehr spiel el la los las un una mi es son de del en con para que como mas no quiero juego o os as um uma meu minha e sao com por que mais nao quero jogo feel feels feeling felt seem seems fuhlt wirkt siente sente parece"
## Things that people name and the list hardly has words for: [how they say it, what the fitting terms contain]. A wish is about
## its thing first and about "soft" or "hard" second. The list itself is a copy and is corrected elsewhere.
const THINGS := [
	[["fur", "hair", "tuy", "tuyu", "tuyler", "tuyleri", "kurk", "kurku", "sac", "saci", "saclar", "saclari", "fell", "haar", "haare", "pelo", "pelaje", "cabello", "cabelo", "pelagem"], ["hair", "sac"]],
]
const SAME := {"ı": "i", "ğ": "g", "ü": "u", "ş": "s", "ö": "o", "ç": "c", "â": "a", "î": "i", "û": "u", "ä": "a", "ß": "ss", "á": "a", "à": "a", "ã": "a", "é": "e", "ê": "e", "í": "i", "ó": "o", "ô": "o", "õ": "o", "ú": "u", "ñ": "n", "'": " ", "’": " ", "İ": "i", "̇": ""}

var o := {"recipes": "no", "find": "", "id": "", "area": "", "lang": "en", "web": "no", "show": "5"}
var data := {}
var letters := RegEx.create_from_string("[\\p{L}\\p{M}\\p{N}]+")
var empty := {}

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2 and o.has(kv[0]):
			o[kv[0]] = kv[1]
		else:
			printerr("BOTCROWD unknown option ", arg)
	var path: String = (get_script() as Script).resource_path.get_base_dir().path_join("../../library/terms.json").simplify_path()
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not read is Dictionary:
		print("BOTCROWD no term list at ", path, ". Run this from the botcrowd folder, not from a copy of the addon alone")
		quit(2)
		return
	data = read
	data.craft = _craft(path.get_base_dir().path_join("craft.md"))
	for w in EMPTY.split(" "):
		empty[w] = true
	if o.id:
		_one(o.id)
	elif o.recipes == "yes":
		for r: Dictionary in data.get("recipes", []):
			print("%-22s %s: %s" % [r.id, _say(r.name), ", ".join(PackedStringArray(r.terms))])
	elif o.area:
		_area(o.area)
	elif o.find:
		_search(o.find)
	else:
		for key: String in data.areas:
			print("%-11s %3d  %s" % [key, data.terms.filter(func(t: Dictionary) -> bool: return t.area == key).size(), _say(data.areas[key])])
	quit()

func _say(texts: Variant) -> String:
	return str(texts.get(o.lang, texts.get("en", ""))) if texts is Dictionary else str(texts)

func _one(id: String) -> void:
	for t: Dictionary in data.terms:
		if t.id == id:
			_print(t, true)
			if t.get("near") is Array and not t.near.is_empty():
				print("   related: ", ", ".join(PackedStringArray(t.near)))
			return
	print("BOTCROWD no term ", id, ". Try find=")

func _area(area: String) -> void:
	for t: Dictionary in data.terms:
		if t.area == area:
			print("%-24s %s: %s" % [t.id, _say(t.name), _say(t.meaning)])

func _print(t: Dictionary, prompt: bool) -> void:
	print("\n%s  (%s%s)" % [_say(t.name), t.id, "" if o.lang == "en" else ", " + str(t.name.en)])
	print("   ", _say(t.meaning))
	if t.get("names") is Dictionary and t.names.get("godot"):
		print("   in Godot: ", t.names.godot)
	if prompt:
		var text: String = str(t.get("prompt", ""))
		if o.web == "yes" and t.get("prompts") is Dictionary and t.prompts.has("web"):
			text = t.prompts.web
		print("   prompt (%s): %s" % [_tried(t), RegEx.create_from_string("\\{\\{[^|}]*\\|?([^}]*)\\}\\}").sub(text, "$1", true)])

func _tried(t: Dictionary) -> String:
	var where: Array = t.tried if t.get("tried") is Array else []
	return "not tried yet" if where.is_empty() else "tried in: " + ", ".join(PackedStringArray(where))

# ---- search ----

func _plain(text: String) -> String:
	text = text.to_lower()
	for c: String in SAME:
		text = text.replace(c, SAME[c])
	return " ".join(_words(text))

func _words(text: String) -> PackedStringArray:
	var all := PackedStringArray()
	for found in letters.search_all(text):
		all.append(found.get_string())
	return all

## 1 for the same word, less for the same beginning: Turkish and German glue endings to words.
static func _alike(a: String, b: String) -> float:
	if a == b:
		return 1.0
	var short := mini(a.length(), b.length())
	var long := maxi(a.length(), b.length())
	var n := 0
	while n < short and a[n] == b[n]:
		n += 1
	if n < 3:
		return 0.0
	if short == 3:
		return 0.7 if long <= 8 else 0.0
	if n == short:
		return 0.85
	if n >= 5:
		return 0.7
	return 0.5 if n >= 4 and long <= 8 else 0.0

func find(query: String, limit: int) -> Array:
	var items: Array = []
	var often := {}
	for kind: String in ["terms", "vague", "craft", "recipes"]:
		for t: Dictionary in data.get(kind, []):
			var lines: Array = [[str(t.id), 2.0]]
			for lang: String in t.name:
				lines.append([str(t.name[lang]), 3.0 if lang == "en" else 2.2])
			for lang: String in t.get("say", {}):
				for s: String in t.say[lang]:
					lines.append([s, 1.6])
			if t.get("meaning") is Dictionary:
				for lang: String in t.meaning:
					lines.append([str(t.meaning[lang]), 0.7])
			var seen := {}
			for line: Array in lines:
				line[0] = _plain(line[0])
				var words: Array = Array(line[0].split(" ")).filter(func(w: String) -> bool: return w.length() > 1 and not empty.has(w))
				line.append(words)
				for w: String in words:
					seen[w] = true
			for w: String in seen:
				often[w] = often.get(w, 0) + 1
			items.append({"kind": kind, "item": t, "lines": lines})
	var asked := _plain(query)
	var said := _words(query.to_lower())      # as written: "fur" is a coat, "für" is a filler word, and without its dots they are the same
	var use := {}
	for w in asked.split(" "):
		if w.length() > 1 and not empty.has(w):
			use[w] = true
	if use.is_empty():
		for w in asked.split(" ", false):
			use[w] = true
	var groups: Array = data.get("synonyms", []).map(func(g: Array) -> Array: return g.map(_plain))
	var near: Array = []      # for each asked word: {word in the list: how alike}, and how rare it is
	var total := 0.0
	for w: String in use:
		var kin := {}
		for g: Array in groups:
			if g.any(func(x: String) -> bool: return x == w or x.length() > 2 and w.begins_with(x)):
				for x: String in g:
					kin[x] = true
		var match_ := {}
		var count := 0.0
		for t: String in often:
			var s := _alike(w, t)
			if s < 0.6:
				for x: String in kin:
					if t == x or x.length() > 3 and t.begins_with(x):
						s = 0.6
						break
			if s > 0:
				match_[t] = s
				count += often[t] * s
		var rare := log(1.0 + items.size() / (1.0 + count))
		near.append([match_, rare])
		total += rare
	var found: Array = []
	for x: Dictionary in items:
		var best := 0.0
		var cover: Array = near.map(func(_n: Array) -> float: return 0.0)
		for line: Array in x.lines:
			var hit := 0.0
			for i in near.size():
				var s := 0.0
				for t: String in line[2]:
					s = maxf(s, near[i][0].get(t, 0.0))
				hit += s * near[i][1]
				cover[i] = maxf(cover[i], s * minf(line[1], 1.6))
			var tight: float = minf(1.0, (use.size() + 1.0) / (line[2].size() + 1.0)) if line[2].size() else 0.0
			var exact := 2.0 if line[0] == asked else (0.8 if asked.length() > 5 and asked in line[0] else 0.0)
			best = maxf(best, line[1] * hit / total * (0.75 + 0.25 * tight) + exact)
		var spread := 0.0
		for i in near.size():
			spread += cover[i] * near[i][1]
		var score := best + 0.8 * spread / total
		for thing: Array in THINGS:
			if thing[0].any(func(w: String) -> bool: return use.has(w) or w in said):
				var weight := 0.0      # more if the thing is in the term's name than if it is only mentioned
				for line: Array in x.lines:
					if thing[1].any(func(w: String) -> bool: return w in line[2]):
						weight = maxf(weight, 1.6 if line[1] >= 2.0 else 1.2)
				score += weight
		if score > 0.4:
			found.append({"kind": x.kind, "item": x.item, "score": score})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score)
	return found.slice(0, limit)

## The rows of craft.md: what people say, what it is called, a value and a check.
func _craft(path: String) -> Array:
	var rows: Array = []
	for line in FileAccess.get_file_as_string(path).split("\n"):
		var cells := line.strip_edges().trim_prefix("|").trim_suffix("|").split("|")
		if line.begins_with("| \"") and cells.size() == 4:
			rows.append({"id": "", "name": {"en": cells[1].strip_edges()}, "say": {"en": [cells[0].strip_edges()]}, "start": cells[2].strip_edges(), "check": cells[3].strip_edges()})
	return rows

func _search(query: String) -> void:
	var found := find(query, int(o.show))
	if found.is_empty():
		print("BOTCROWD nothing found. Say it with other words, or look at an area: ", ", ".join(PackedStringArray(data.areas.keys())))
	for x: Dictionary in found:
		if x.kind == "vague":
			print("\n\"%s\" can mean several things. Ask, or look yourself:" % _say(x.item.name))
			for q: Dictionary in x.item.ask:
				print("   %s -> %s" % [_say(q.question), ", ".join(PackedStringArray(q.terms))])
		elif x.kind == "recipes":
			print("\nSeveral terms together: %s. %s\n    %s\n    -> %s" % [_say(x.item.name), _say(x.item.get("note", "")), x.item.goal, ", ".join(PackedStringArray(x.item.terms))])
		elif x.kind == "craft":
			print("\n%s\n    start with: %s\n    check: %s" % [x.item.name.en, x.item.start, x.item.check])
		else:
			_print(x.item, x == found[0] or x.kind == found[0].kind and x.score > found[0].score * 0.8)
