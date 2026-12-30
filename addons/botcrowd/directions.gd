extends SceneTree
## Picks professional directions that really differ from each other, for how a game looks or feels.
## godot --headless --path . --script res://addons/botcrowd/directions.gd -- kind=look mood="cozy,folk"
##   kind=   look, move (action: running, jumping, fighting) or touch (cards, tiles, buttons)
##   mood=   any of the words that the command lists when it is called without options
##   dim=2d  leave out looks that need 3D, dim=3d the other way round
##   skip=   names that were already shown
##   name=   one direction, for example name="Linocut"
##   n=3     how many

const DATA := "res://library/directions.tsv"

func _initialize() -> void:
	quit(_run())

func _run() -> int:
	var o := preload("cards.gd").options({"kind": "", "mood": "", "dim": "", "skip": "", "name": "", "n": "3"})
	var all := _read()
	if o.name != "":
		all = all.filter(func(d: Dictionary) -> bool: return d.name.to_lower() == o.name.to_lower())
		_show(all)
		return 0 if not all.is_empty() else 1
	var moods := {}
	for d in all:
		for m: String in d.mood.split(";"):
			moods[m] = true
	var skip := _words(o.skip)
	var want := _words(o.mood)
	for m in want:
		if not m in moods:
			print("No mood \"%s\", searching without it." % m)
	if not o.kind in ["look", "move", "touch"]:
		print("Give me kind=look, kind=move or kind=touch. Moods: ", ", ".join(moods.keys()))
		return 1
	all = all.filter(func(d: Dictionary) -> bool: return d.kind == o.kind and (o.dim == "" or d.dimension in ["any", o.dim]) and not d.name.to_lower() in skip)
	for d in all:
		d.fit = randf()   # equal ones change places, so not every game gets the same answer
		for m: String in d.mood.split(";"):
			d.fit += 2.0 if m in want else 0.0
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.fit > b.fit)
	var chosen: Array[Dictionary] = []
	var families := {}
	for once: bool in [true, false]:   # one of each family first
		for d in all:
			if chosen.size() < int(o.n) and not d in chosen and not (once and families.has(d.family)):
				chosen.append(d)
				families[d.family] = true
	_show(chosen)
	return 0

func _show(list: Array[Dictionary]) -> void:
	for d in list:
		print("\n%s\n  In plain words: %s\n  Rules: %s\n  In Godot: %s\n  Watch out: %s" % [d.name, d.plain, d.rules, d.godot, d.care])

func _words(text: String) -> Array:
	return Array(text.to_lower().split(",", false)).map(func(t: String) -> String: return t.strip_edges())

func _read() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var f := FileAccess.open(DATA, FileAccess.READ)
	var head := f.get_csv_line("\t")
	while not f.eof_reached():
		var c := f.get_csv_line("\t")
		if c.size() == head.size():
			var d := {}
			for i in head.size():
				d[head[i]] = c[i]
			out.append(d)
	return out
