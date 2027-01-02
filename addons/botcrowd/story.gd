extends SceneTree
## Walks every way through a story that branches. No AI and no network.
## godot --headless --path GAME --script res://addons/botcrowd/story.gd -- adapter=res://botcrowd_story.gd
##   minutes=2     at most this long        out=   folder for story.md and story.json (default: botcrowd_out/story)
## Finds: a scene that no way leads to. A place where nothing can be chosen and that is no ending, or from which no ending can be reached.
## A choice after which nothing is ever different, whatever is chosen: also one that the game remembers and never asks for.
## A choice that changes only the next lines is counted and is no finding. When there was no time to walk every way, it says "not known".
## A second process looks at every finding again. Whether a story is good is nothing that this can say.

const KINDS := {"unreachable": "a scene that nobody can reach", "stuck": "the story cannot go on", "same": "a choice that changes nothing"}
const WALKS := 200
const MOST := 150000      # states
var o := {"adapter": "res://botcrowd_story.gd", "minutes": "2", "out": "res://botcrowd_out/story", "again": ""}
var a: Object
var begun := false
var places := {}      # key: {"scene", "options": [open ids], "label", "over", "to": {id: key}, "from": [key, id]}
var waiting := {}     # scene: [keys with something untried]
var tried := {}       # scene: how often something was tried there
var full := false     # every way was walked
var backwards := false
var unsure := ""      # the same state went on differently

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	if "worker=yes" in OS.get_cmdline_user_args():
		return
	var out: String = preload("alone.gd").folder(o.out)
	for file: String in ["story.md", "story.json"]:
		if FileAccess.file_exists(out.path_join(file)):
			DirAccess.remove_absolute(out.path_join(file))      # nothing old may pass for a new answer
	DirAccess.make_dir_recursive_absolute(out.path_join("userdata"))
	OS.set_environment("BOTCROWD", "1")
	for key: String in ["XDG_DATA_HOME", "APPDATA"] + (["HOME"] if OS.get_name() == "macOS" else []):
		OS.set_environment(key, out.path_join("userdata"))
	var code := _child([])
	if code == 0:
		code = _child(["again=" + out.path_join("story.json")])
	quit(code)

func _child(more: Array) -> int:
	var said := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/story.gd", "--", "worker=yes"] + Array(OS.get_cmdline_user_args()) + more, said, true)
	for line: String in str(said[0]).split("\n"):
		if not line.begins_with("Godot Engine"):
			print(line.strip_edges(false, true))
	return code

func _process(_delta: float) -> bool:      # on the first frame, when the game's autoloads are ready
	if not "worker=yes" in OS.get_cmdline_user_args():
		return true
	if begun:      # a script error ended the first try
		quit(1)
		return true
	begun = true
	var script: GDScript = load(o.adapter) if FileAccess.file_exists(o.adapter) else null
	a = script.new() if script and script.can_instantiate() else null
	if a == null or not a.has_method("shown"):
		printerr("BOTCROWD needs adapter= with a script that extends BotcrowdStoryAdapter")
		quit(1)
		return true
	if "options_" in a:      # a game for a check has settings of its own
		a.options_ = o
	quit(_again() if o.again != "" else _look())
	return true

# ---- walking ----

func _start() -> void:
	seed(1)
	a.start()

## A dictionary means the same in any order.
static func _sorted(x: Variant) -> Variant:
	if x is Dictionary:
		var keys: Array = x.keys()
		keys.sort_custom(func(p: Variant, q: Variant) -> bool: return str(p) < str(q))
		return keys.map(func(k: Variant) -> Array: return [k, _sorted(x[k])])
	return x.map(_sorted) if x is Array else x

func _here(from: Array) -> String:
	var all: Array = a.options()
	var key := var_to_str([a.scene(), _sorted(a.state()), a.shown(), all.map(func(x: Dictionary) -> Array: return [x.id, x.get("open", true)])]).md5_text()
	if not places.has(key):
		var open: Array = all.filter(func(x: Dictionary) -> bool: return x.get("open", true)).map(func(x: Dictionary) -> String: return str(x.id))
		if backwards:
			open.reverse()
		var over: bool = a.over()
		places[key] = {"scene": str(a.scene()), "options": [] if over else open, "label": hash([a.scene(), a.shown(), over, all.map(func(x: Dictionary) -> Array: return [x.id, x.get("open", true)])]), "over": over, "to": {}, "from": from}
		if not places[key].options.is_empty():
			waiting.get_or_add(places[key].scene, []).append(key)
	return key

func _untried(key: String) -> String:
	for id: String in places[key].options:
		if not places[key].to.has(id):
			return id
	return ""

func _way(key: String) -> Array:
	var steps := []
	while places[key].from:
		steps.append(places[key].from[1])
		key = places[key].from[0]
	steps.reverse()
	return steps

func walk(until: int) -> void:
	_start()
	_here([])
	while not waiting.is_empty():
		if Time.get_ticks_msec() > until or places.size() > MOST or unsure:
			return
		var scene := ""      # where least was tried, so that new scenes come first when the time is short
		for s: String in waiting:
			if scene == "" or tried.get(s, 0) < tried.get(scene, 0):
				scene = s
		var key: String = waiting[scene][0]
		if _untried(key) == "":
			waiting[scene].pop_front()
			if waiting[scene].is_empty():
				waiting.erase(scene)
			continue
		_start()
		for id: String in _way(key):
			a.choose(id)
		if _here([]) != key:
			unsure = "the same steps led to another place at %s. Is there chance in it, or does start() forget to clear something?" % scene
			return
		while true:
			var id := _untried(key)
			if id == "":
				break
			tried[places[key].scene] = tried.get(places[key].scene, 0) + 1
			if not a.choose(id):
				unsure = "the game refused \"%s\" at %s, and options() said that it is open" % [id, places[key].scene]
				return
			var next := _here([key, id])
			places[key].to[id] = next
			key = next
	full = true

## Shortest ways, now that all ways are known.
func _shorten() -> void:
	var first: String = places.keys()[0]
	var row := [first]
	var seen := {first: true}
	var k := 0
	while k < row.size():
		for id: String in places[row[k]].to:
			var next: String = places[row[k]].to[id]
			if not seen.has(next):
				seen[next] = true
				places[next].from = [row[k], id]
				row.append(next)
		k += 1

# ---- what is wrong ----

## Places that can come before the given ones.
func _before(goals: Array) -> Dictionary:
	var back := {}
	for key: String in places:
		for id: String in places[key].to:
			back.get_or_add(places[key].to[id], []).append(key)
	var seen := {}
	for g: String in goals:
		seen[g] = true
	var row := goals.duplicate()
	while row:
		for p: String in back.get(row.pop_back(), []):
			if not seen.has(p):
				seen[p] = true
				row.append(p)
	return seen

## Two places get the same number when a reader could never tell them apart, whatever comes after.
func _alike() -> Dictionary:
	var now := {}
	for key: String in places:
		now[key] = places[key].label if _untried(key) == "" else hash(key)
	var count := 0
	while true:
		var next := {}
		var kinds := {}
		for key: String in places:
			var ways := []
			for id: String in places[key].to:
				ways.append([id, now[places[key].to[id]]])
			next[key] = hash([now[key], ways])
			kinds[next[key]] = true
		now = next
		if kinds.size() == count:
			return now
		count = kinds.size()
	return now

## Past the places where there is only one way on.
func _meet(key: String) -> String:
	for i in 50:
		if places[key].options.size() != 1 or not places[key].to.has(places[key].options[0]):
			break
		key = places[key].to[places[key].options[0]]
	return key

func _look() -> int:
	var t0 := Time.get_ticks_msec()
	walk(t0 + int(float(o.minutes) * 60000.0))
	if unsure:
		printerr("BOTCROWD cannot walk this story: ", unsure)
		return 1
	_shorten()
	var findings := []
	var reached := {}
	var endings := {}
	for key: String in places:
		var p: Dictionary = places[key]
		reached[p.scene] = true
		if p.over and (not endings.has(p.scene) or _way(key).size() < endings[p.scene].size()):
			endings[p.scene] = _way(key)
	var never: Array = a.scenes().map(func(s: Variant) -> String: return str(s)).filter(func(s: String) -> bool: return not reached.has(s))
	if full:
		for s: String in never:
			findings.append({"kind": "unreachable", "where": s, "steps": []})
	# Nothing can be chosen, and it is no ending.
	var dead: Array = places.keys().filter(func(k: String) -> bool: return places[k].options.is_empty() and not places[k].over)
	var said := {}
	for key: String in dead:
		if not said.has(places[key].scene) or said[places[key].scene].steps.size() > _way(key).size():
			said[places[key].scene] = {"kind": "stuck", "where": places[key].scene, "steps": _way(key), "loop": false}
	findings.append_array(said.values())
	# Round and round without an ending.
	var fine := _before(places.keys().filter(func(k: String) -> bool: return places[k].over or places[k].options.is_empty() or _untried(k) != ""))
	var rings := []
	for key: String in places:
		if not fine.has(key):
			var mine := {}
			var row := [key]
			while row:      # all that can still come
				var k: String = row.pop_back()
				for id: String in places[k].to:
					if not mine.has(places[places[k].to[id]].scene + places[k].to[id]):
						mine[places[places[k].to[id]].scene + places[k].to[id]] = places[places[k].to[id]].scene
						row.append(places[k].to[id])
			var scenes := {}
			for s: String in mine.values():
				scenes[s] = true
			var old := rings.filter(func(r: Dictionary) -> bool: return r.scenes.has_all(scenes.keys()) or scenes.has_all(r.scenes.keys()))
			if old:
				old[0].scenes.merge(scenes)
				if _way(key).size() < old[0].steps.size():
					old[0].merge({"where": places[key].scene, "steps": _way(key)}, true)
			elif rings.size() < 20:
				rings.append({"kind": "stuck", "where": places[key].scene, "steps": _way(key), "loop": true, "scenes": scenes})
	for r: Dictionary in rings:
		r.scenes = r.scenes.keys()
		findings.append(r)
	# Whatever is chosen, nothing is ever different. It counts only when that is so each time this choice is offered.
	var alike := _alike()
	var choices := {}
	for key: String in places:
		var p: Dictionary = places[key]
		if p.options.size() < 2:
			continue
		var c: Dictionary = choices.get_or_add(p.scene, {"same": true, "words": true, "known": true, "steps": _way(key), "options": p.options})
		c.known = c.known and _untried(key) == ""
		var after := {}
		var met := {}
		for id: String in p.to:
			after[alike[p.to[id]]] = true
			met[alike[_meet(p.to[id])]] = true
		c.same = c.same and after.size() == 1
		c.words = c.words and met.size() == 1
		if _way(key).size() < c.steps.size():
			c.steps = _way(key)
			c.options = p.options
	var words := []
	var unknown := 0
	for s: String in choices:
		var c: Dictionary = choices[s]
		if not c.known:
			unknown += 1
		elif c.same:
			findings.append({"kind": "same", "where": s, "steps": c.steps, "options": c.options})
		elif c.words:
			words.append(s)
	var found := {"findings": findings, "full": full, "places": places.size(), "scenes": reached.size(), "never": never, "endings": endings, "choices": choices.size(), "unknown": unknown, "words": words, "left_out": a.left_out(), "seconds": (Time.get_ticks_msec() - t0) / 1000.0}
	var to := FileAccess.open(ProjectSettings.globalize_path(o.out).path_join("story.json"), FileAccess.WRITE)
	to.store_string(JSON.stringify(found))
	to.close()
	return 0

# ---- a second look in a new process, and the report ----

func _to(steps: Array) -> bool:
	_start()
	for id: String in steps:
		if not a.choose(id):
			return false
	return true

func _open() -> Array:
	return a.options().filter(func(x: Dictionary) -> bool: return x.get("open", true)).map(func(x: Dictionary) -> String: return str(x.id))

## What a reader sees on one way after these steps, chosen by chance with this seed.
func _trail(steps: Array, luck: int, most := 60) -> Array:
	var out := []
	if not _to(steps):
		return ["refused %d" % randi()]
	var rng := RandomNumberGenerator.new()
	rng.seed = luck
	for i in most:
		var open := _open()
		out.append([a.scene(), a.shown(), a.over(), open])
		if a.over() or open.is_empty():
			break
		a.choose(open[rng.randi() % open.size()])
	return out

func _shows(f: Dictionary) -> bool:
	match f.kind:
		"unreachable":      # all ways once more, the other way round
			if places.is_empty():
				backwards = true
				walk(Time.get_ticks_msec() + int(float(o.minutes) * 60000.0))
			return full and not places.values().any(func(p: Dictionary) -> bool: return p.scene == f.where)
		"stuck":
			if not _to(f.steps) or a.scene() != f.where:
				return false
			if not f.loop:
				return not a.over() and _open().is_empty()
			return range(WALKS).all(func(i: int) -> bool: return not _trail(f.steps, i)[-1][2])
		"same":
			if not _to(f.steps) or a.scene() != f.where:
				return false
			for i in WALKS:
				var first := _trail(f.steps + [f.options[0]], i)
				for id: String in f.options.slice(1):
					if _trail(f.steps + [id], i) != first:
						return false
			return true
	return false

func _again() -> int:
	var found: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(o.again))
	var t0 := Time.get_ticks_msec()
	var kept: Array = found.findings.filter(_shows)
	found.dropped = found.findings.size() - kept.size()
	found.findings = kept
	found.seconds += (Time.get_ticks_msec() - t0) / 1000.0
	var t := ["# The ways through the story", "", "%d scenes reached in %d different situations, %d choices, %d endings." % [found.scenes, found.places, found.choices, found.endings.size()]]
	if not found.full:
		t.append("**Not every way was walked:** the time was over. What is missing below is not known, and not fine. More time: minutes=%d" % ceili(2.0 * float(o.minutes)))
	for f: Dictionary in kept:
		t += ["", "## %s: %s" % [KINDS[f.kind], f.where], ""]
		if f.kind == "unreachable":
			t.append("- It is in the data, and none of all ways leads there. A second walk in another order did not find it either.")
			continue
		t.append("- **Shortest way there:** %s" % (" > ".join(f.steps) if f.steps else "it is the beginning"))
		if f.kind == "same":
			t.append("- Options: %s. Whatever is chosen, everything that can be read and chosen afterwards is the same, each time this choice is offered. Chosen and read on again in a new process, %d times." % [", ".join(f.options), WALKS])
		elif f.loop:
			t.append("- From here on no ending can be reached. The reader goes round in: %s." % ", ".join(f.scenes.slice(0, 8)))
		else:
			t.append("- Nothing can be chosen here, and it is no ending. Played again in a new process, it showed again.")
	if kept.is_empty():
		t += ["", "Nothing found. That holds only for what was walked, see the end."]
	t += ["", "## Endings", ""]
	for e: String in found.endings:
		t.append("- %s: shortest way %d steps" % [e, found.endings[e].size()])
	if found.words:
		t += ["", "## Choices that change only the next lines", "", "%s. Often meant so. For a person to judge." % ", ".join(found.words)]
	t += ["", "## Not tested", ""]
	if not found.full and found.never:
		t.append("- Not reached in this time, whether they can be reached is not known: %s." % ", ".join(found.never.slice(0, 20)))
	if found.unknown:
		t.append("- %d choices were not followed to the end." % found.unknown)
	if found.dropped:
		t.append("- %d suspicions did not show again in a new process and are left out." % found.dropped)
	for x in found.left_out:
		t.append("- %s" % x)
	t.append("- Whether the story is good, moving or makes sense, and whether the texts are right.")
	var dir := ProjectSettings.globalize_path(o.out)
	for file: Array in [["story.md", "\n".join(t) + "\n"], ["story.json", JSON.stringify(found)]]:
		var to := FileAccess.open(dir.path_join(file[0]), FileAccess.WRITE)
		to.store_string(file[1])
		to.close()
	print("\n".join(t))
	preload("alone.gd").played("story.gd", "the story, %d situations, %d findings" % [found.places, kept.size()])
	print("BOTCROWD %d findings in %.1f seconds%s. Written to %s" % [kept.size(), found.seconds, "" if found.full else ", not every way was walked", dir.path_join("story.md")])
	return 0
