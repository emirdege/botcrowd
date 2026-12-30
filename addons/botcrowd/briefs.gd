extends SceneTree
## Do the briefs of a game fit together, and does what was delivered fit its brief?
## godot --headless --path GAME --script res://addons/botcrowd/briefs.gd
##   briefs=res://briefs   the folder with numbers.json and one .md file for each asset
##   only=hero             look at one brief and what belongs to it
##   pictures=yes          also take pictures of every 3D model and of the poses in its clips. Needs a window (without --headless)
##   out=                  folder for the results (default: botcrowd_out in the project)
## Every asset has one ```json block, which is all that this reads. Small ones can share a file. library/briefs/README.md explains the fields.
## A PROBLEM breaks the game or contradicts another brief. A note is something to look at. Ends with exit code 1 if there are problems.

const Files := preload("brief_files.gd")
const Page := preload("brief_page.gd")
const Alone := preload("alone.gd")
const KINDS := ["character", "animation", "prop", "map", "screen", "effect", "sound"]
const VIEWS := ["side", "top", "third", "first", "board"]
## What each kind can say. Anything else is reported, because a typing mistake would switch off a check.
const FIELDS := {
	"all": ["id", "kind", "file", "source", "licence", "colours", "dimension", "picture"],
	"character": ["role", "height", "width", "triangles", "materials", "texture", "bones", "origin", "clips", "feet", "frame", "columns", "scale", "parts"],
	"animation": ["for", "clips", "feet", "frame", "columns", "scale"],
	"prop": ["size", "height", "triangles", "materials", "texture", "bones", "origin", "collision", "parts", "clips", "scale"],
	"map": ["grid", "pieces", "characters", "gap", "step", "narrow", "length", "seconds", "ahead"],
	"screen": ["start", "touch", "text", "leads_to", "states"],
	"effect": ["on", "seconds", "particles"],
	"sound": ["on", "seconds", "loop", "peak_db", "variants"],
}
const CLIP_FIELDS := ["name", "seconds", "loop", "speed", "events", "reach", "row", "frames", "travels"]

var o := {"briefs": "res://briefs", "only": "", "pictures": "no", "out": "res://botcrowd_out"}
var numbers := {}
var items := {}       # id -> {id, kind, path, spec, found: [[level, text]], measured: {}}
var general: Array = []

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2 and o.has(kv[0]):
			o[kv[0]] = kv[1]
		else:
			printerr("BOTCROWD unknown option ", arg)
	call_deferred("_run")

func _run() -> void:
	if not _read():
		quit(2)
		return
	var derived := derive(numbers)
	for id: String in items:
		_alone(items[id])
	_together()
	var out := Alone.folder(o.out)
	DirAccess.make_dir_recursive_absolute(out)
	var files := Files.new(root, numbers)
	for id: String in items:
		if _wanted(items[id]):
			await files.check(items[id], _owner(items[id]))
			_reference(items[id], out)
	if o.pictures == "yes":
		if DisplayServer.get_name() == "headless":
			print("BOTCROWD no pictures: leave out --headless for them. On Linux without a screen, put xvfb-run -a in front")
		else:
			await Alone.hide_window(self)
			for id: String in items:
				if _wanted(items[id]):
					await files.picture(items[id], _owner(items[id]), out)
	var bad := _tell(derived)
	var file := FileAccess.open(out.path_join("briefs.html"), FileAccess.WRITE)
	file.store_string(Page.html(numbers, derived, items, general))
	print("BOTCROWD the page with everything: ", out.path_join("briefs.html"))
	quit(1 if bad else 0)

func _wanted(item: Dictionary) -> bool:
	return o.only == "" or item.id == o.only or item.spec.get("for", "") == o.only

## Animations belong to a character, and are often in its file.
func _owner(item: Dictionary) -> Dictionary:
	return items[item.spec["for"]] if item.kind == "animation" and items.has(item.spec.get("for", "")) else item

## The picture that shows how it is meant to look goes onto the page before anything is delivered.
func _reference(item: Dictionary, out: String) -> void:
	var path := str(item.spec.get("picture", ""))
	if path == "":
		return
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		Files.note(item, "problem", "the picture %s is not there" % path)
		return
	var name_ := "%s_picture.%s" % [item.id, path.get_extension()]
	var file := FileAccess.open(out.path_join(name_), FileAccess.WRITE)
	file.store_buffer(bytes)
	file.close()
	item.pictures.append(name_)

# ---- reading ----

func _read() -> bool:
	var text := FileAccess.get_file_as_string(o.briefs.path_join("numbers.json"))
	var data: Variant = JSON.parse_string(text) if text else null
	if not data is Dictionary:
		print("BOTCROWD no readable numbers.json in ", o.briefs, ". library/briefs/README.md shows one")
		return false
	numbers = data
	if not str(numbers.get("view", "")) in VIEWS:
		general.append(["problem", "numbers.json: view has to be one of " + ", ".join(VIEWS)])
	if not numbers.get("dimension", "") in ["2d", "3d"]:
		general.append(["problem", "numbers.json: dimension has to be 2d or 3d"])
	_folder(o.briefs)
	if items.is_empty():
		general.append(["note", "there is no brief yet, only the numbers"])
	return true

func _folder(path: String) -> void:
	for name_ in DirAccess.get_files_at(path):
		if name_.ends_with(".md"):
			_brief(path.path_join(name_))
	for name_ in DirAccess.get_directories_at(path):
		_folder(path.path_join(name_))

func _brief(path: String) -> void:
	var text := FileAccess.get_file_as_string(path)
	var from := 0
	for block in RegEx.create_from_string("(?s)```json\\s*\\n(.*?)```").search_all(text):   # none: a page of notes
		_block(path, block.get_string(1), text.substr(from, block.get_start() - from))
		from = block.get_end()

func _block(path: String, block: String, before: String) -> void:
	var json := JSON.new()
	if json.parse(block) != OK or not json.data is Dictionary:
		general.append(["problem", "%s: the json block cannot be read, line %d of the block: %s" % [path, json.get_error_line() + 1, json.get_error_message()]])
		return
	var spec: Dictionary = json.data
	var id := str(spec.get("id", ""))
	var kind := str(spec.get("kind", ""))
	if id == "" or not kind in KINDS:
		general.append(["problem", "%s: needs an id, and a kind that is one of %s" % [path, ", ".join(KINDS)]])
	elif items.has(id):
		general.append(["problem", "%s: the id %s is already used by %s" % [path, id, items[id].path]])
	else:
		items[id] = {"id": id, "kind": kind, "path": path, "spec": spec, "found": [], "measured": {}, "pictures": [], "about": _about(before)}

## The first words under the title that belongs to this block.
func _about(text: String) -> String:
	for line in text.replace("**", "").split("\n"):
		if line.begins_with("#") or line.strip_edges() == "":
			continue
		return line.trim_prefix("- ")
	return ""

# ---- what follows from the numbers ----

## Everything that is decided once speed, jump, size and camera are. Values are {key: [number, unit, what it means]}.
static func derive(n: Dictionary) -> Dictionary:
	var d := {}
	var p := Files.of(n, "player")
	var u := "m" if n.get("dimension", "") == "3d" else "px"
	var speed := Files.num(p, "speed")
	var height := Files.num(p, "height")
	var shown := Files.num(Files.of(n, "camera"), "height_shown")
	var screen: Array = Files.list(n, "screen") if Files.list(n, "screen").size() == 2 else [720, 1280]
	var small := minf(screen[0], screen[1])
	var jump := Files.num(p, "jump_height")
	var apex := Files.num(p, "jump_apex")
	if jump > 0 and apex > 0:
		var gravity := 2.0 * jump / (apex * apex)
		var air := apex + sqrt(2.0 * jump / (gravity * maxf(Files.num(p, "fall", 1.0), 0.1)))
		d.gravity = [gravity, u + "/s²", "gravity while rising (2h/t²)"]
		d.takeoff = [2.0 * jump / apex, u + "/s", "upward speed at the start of a jump (2h/t)"]
		d.air = [air, "s", "time in the air, back to the same height"]
		d.step = [jump * 0.8, u, "highest step that feels easy, 80% of the jump"]
		if speed > 0:
			d.reach = [speed * air, u, "longest jump at full speed, between the same heights"]
			d.gap = [speed * air * 0.75, u, "widest gap that feels easy, 75% of the longest jump"]
	if Files.num(p, "width") > 0:
		d.passage = [Files.num(p, "width") * 1.5, u, "narrowest passage, 1.5 times the body"]
	if shown > 0:
		var per := float(screen[1]) / shown      # pixels of the base screen for one unit
		if height > 0:
			d.on_screen = [height / shown * 100.0, "%", "of the screen height is the player"]
			# 1440 px is the short side of a sharp phone. Art smaller than this looks soft there.
			d.art = [ceilf(height * per * 1440.0 / small), "px", "height of the player on a sharp phone (1440 px wide). Art of this height is never blurred"]
			if n.get("dimension", "") == "3d" and Files.num(p, "width") > 0:
				# Google: keep triangles above 10 pixels in area. Half of them face away.
				d.triangles = [roundf(d.art[0] * d.art[0] * Files.num(p, "width") / height / 10.0 * 2.0 / 100.0) * 100.0, "", "triangles for the player are enough: with more, each is smaller than 10 pixels on that phone"]
		if speed > 0 and n.get("view", "") in ["side", "top"]:
			var along := float(screen[0]) / per if n.view == "side" else minf(screen[0], screen[1]) / per
			d.warning = [along / 2.0 / speed, "s", "between seeing something at the edge of the screen and touching it"]
	d.touch = [ceilf(48.0 * small / 360.0), "px", "smallest side of a button on the base screen (48 dp on a phone 360 dp wide)"]
	d.text = [ceilf(11.0 * small / 360.0), "px", "smallest text on the base screen"]
	d.telegraph = [Files.num(n, "reaction", 0.3) + 0.1, "s", "shortest warning before an enemy hits: reaction time and a little more"]
	return d

# ---- each brief by itself ----

func _alone(item: Dictionary) -> void:
	var spec: Dictionary = item.spec
	for key: String in spec:
		if not key in FIELDS.all and not key in FIELDS[item.kind]:
			Files.note(item, "note", "\"%s\" is not a field of a %s, so nothing checks it" % [key, item.kind])
	if spec.get("source", "make") in ["free", "bought"] and str(spec.get("licence", "")) == "":
		Files.note(item, "problem", "taken from somewhere else, but no licence is written down")
	for name_: Variant in Files.list(spec, "colours"):
		if not Files.of(numbers, "palette").has(name_):
			Files.note(item, "problem", "uses the colour \"%s\", which is not in the palette of numbers.json" % name_)
	var names := {}
	for clip: Variant in Files.list(spec, "clips"):
		if not clip is Dictionary or str(clip.get("name", "")) == "" or Files.num(clip, "seconds") <= 0:
			Files.note(item, "problem", "every clip needs a name and its seconds")
			continue
		if names.has(clip.name):
			Files.note(item, "problem", "two clips are called " + clip.name)
		names[clip.name] = true
		for key: String in clip:
			if not key in CLIP_FIELDS:
				Files.note(item, "note", "\"%s\" in the clip %s is not a known field, so nothing checks it" % [key, clip.name])
		for event: String in Files.of(clip, "events"):
			if Files.num(clip.events, event, -1) < 0 or Files.num(clip.events, event) > Files.num(clip, "seconds"):
				Files.note(item, "problem", "%s: the event \"%s\" at %s s is outside the clip of %s s" % [clip.name, event, clip.events[event], clip.seconds])

# ---- the briefs against the numbers and each other ----

func _clips(id: String) -> Array:
	var all: Array = []
	for other: Dictionary in items.values():
		if other.id == id or other.kind == "animation" and other.spec.get("for", "") == id:
			for clip: Variant in Files.list(other.spec, "clips"):
				if clip is Dictionary and clip.get("name"):
					all.append(clip)
	return all

func _needs(item: Dictionary, id: String, what: String) -> bool:
	if items.has(id):
		return true
	Files.note(item, "problem", "%s \"%s\", which has no brief" % [what, id])
	return false

func _together() -> void:
	var d := derive(numbers)
	var heard := {}
	var u := "m" if numbers.get("dimension", "") == "3d" else "px"
	for item: Dictionary in items.values():
		match item.kind:
			"character": _character(item, d)
			"animation": _needs(item, str(item.spec.get("for", "")), "animates")
			"map": _map(item, d, u)
			"screen": _screen(item, d)
			"effect", "sound":
				for on: Variant in (item.spec.on if item.spec.get("on") is Array else [item.spec.get("on", "")]):
					heard[str(on)] = true
					_trigger(item, str(on))
				if item.kind == "effect" and Files.num(Files.of(numbers, "budget"), "particles") > 0 and Files.num(item.spec, "particles") > Files.num(numbers.budget, "particles"):
					Files.note(item, "problem", "%d particles, the budget is %d" % [item.spec.particles, numbers.budget.particles])
	_ways()
	var silent := PackedStringArray()
	for item: Dictionary in items.values():
		if item.kind == "character":
			for clip: Dictionary in _clips(item.id):
				for event: String in Files.of(clip, "events"):
					var name_ := "%s.%s.%s" % [item.id, clip.name, event]
					if not heard.has(name_):
						silent.append(name_)
	if not silent.is_empty():
		general.append(["note", "nothing is heard or seen at: " + ", ".join(silent)])
	_colours()

func _character(item: Dictionary, d: Dictionary) -> void:
	var p := Files.of(numbers, "player")
	var fastest := 0.0
	for clip: Dictionary in _clips(item.id):
		fastest = maxf(fastest, Files.num(clip, "speed"))
		var contact := Files.num(Files.of(clip, "events"), "contact", -1)
		if contact >= 0 and item.spec.get("role", "") == "enemy" and contact < d.telegraph[0]:
			Files.note(item, "problem", "%s hits after %.2f s. A player needs %.2f s to see it and answer" % [clip.name, contact, d.telegraph[0]])
		var aim := Files.num(Files.of(clip, "events"), "aim", -1)
		if aim >= 0 and contact >= 0 and item.spec.get("role", "") == "enemy" and contact >= d.telegraph[0] and contact - aim < d.telegraph[0]:
			Files.note(item, "problem", "%s stops following the player only %.2f s before it hits. A player needs %.2f s to get away" % [clip.name, contact - aim, d.telegraph[0]])
		if contact > 0.2 and item.spec.get("role", "") == "player":
			Files.note(item, "note", "%s hits %.2f s after the button. Above about 0.2 s it feels late, unless that weight is wanted" % [clip.name, contact])
		var height := Files.num(item.spec, "height")
		if Files.num(clip, "speed") > 0 and height > 0 and numbers.dimension == "3d":
			var stride := Files.num(clip, "speed") * Files.num(clip, "seconds") / height
			if stride < 0.5 or stride > 2.8:
				var good := 1.3 * height / Files.num(clip, "speed")
				Files.note(item, "note", "%s: one cycle covers %.1f body heights, so the steps look %s. About %.2f s would look natural" % [clip.name, stride, "tiny and hurried" if stride < 0.5 else "like giant leaps", good])
	if item.spec.get("role", "") != "player":
		return
	for key: String in ["height", "width"]:
		if Files.num(p, key) > 0 and Files.num(item.spec, key) > 0 and absf(Files.num(p, key) - Files.num(item.spec, key)) > Files.num(p, key) * 0.02:
			Files.note(item, "problem", "%s is %s here and %s in numbers.json" % [key, item.spec[key], p[key]])
	if fastest > 0 and Files.num(p, "speed") > 0 and absf(fastest - Files.num(p, "speed")) > Files.num(p, "speed") * 0.05:
		Files.note(item, "problem", "the fastest clip moves at %s, the player in numbers.json at %s. The feet would slide" % [fastest, p.speed])

func _map(item: Dictionary, d: Dictionary, u: String) -> void:
	var spec: Dictionary = item.spec
	for pair: Array in [["gap", "gap", "reach", "gap"], ["step", "step", "", "step"]]:
		var asked := Files.num(spec, pair[0])
		if asked <= 0:
			continue
		if not d.has(pair[1]):
			Files.note(item, "note", "a %s of %s %s cannot be checked: numbers.json says nothing about the jump" % [pair[3], asked, u])
			continue
		var most: float = d[pair[2]][0] if pair[2] else Files.num(Files.of(numbers, "player"), "jump_height")
		if asked > most:
			Files.note(item, "problem", "the largest %s is %.2f %s, the player reaches only %.2f" % [pair[3], asked, u, most])
		elif asked > d[pair[1]][0] + 0.001:
			Files.note(item, "note", "a %s of %.2f %s is possible, but hard: above %.2f. Fine as a challenge, not at the start" % [pair[3], asked, u, d[pair[1]][0]])
	if d.has("passage") and Files.num(spec, "narrow") > 0 and Files.num(spec, "narrow") < Files.num(Files.of(numbers, "player"), "width"):
		Files.note(item, "problem", "the player does not fit through the narrowest passage of %s %s" % [spec.narrow, u])
	elif d.has("passage") and Files.num(spec, "narrow") > 0 and Files.num(spec, "narrow") < d.passage[0]:
		Files.note(item, "note", "the narrowest passage leaves little room: %s %s, comfortable is %.2f" % [spec.narrow, u, d.passage[0]])
	var speed := Files.num(Files.of(numbers, "player"), "speed")
	if Files.num(spec, "length") > 0 and Files.num(spec, "seconds") > 0 and speed > 0 and Files.num(spec, "length") / speed > Files.num(spec, "seconds"):
		Files.note(item, "problem", "%s %s at %s %s/s take %.0f s without a stop, the brief says %s s" % [spec.length, u, speed, u, Files.num(spec, "length") / speed, spec.seconds])
	if Files.num(spec, "ahead") > 0 and speed > 0 and Files.num(spec, "ahead") / speed < d.telegraph[0]:
		Files.note(item, "problem", "danger is seen %.2f s ahead, a player needs %.2f s" % [Files.num(spec, "ahead") / speed, d.telegraph[0]])
	var triangles := 0.0
	var draws := 0.0
	for group: String in ["pieces", "characters"]:
		for id: String in Files.of(spec, group):
			if not _needs(item, id, "uses"):
				continue
			var used: Dictionary = items[id].spec
			triangles += Files.num(used, "triangles") * Files.num(spec[group], id)
			draws += maxf(Files.num(used, "materials"), 1) * Files.num(spec[group], id)
			var grid := Files.num(spec, "grid")
			if group == "pieces" and grid > 0 and Files.list(used, "size").size() >= 2 and used.get("source", "make") == "make":
				for i in [0, 2] if Files.list(used, "size").size() == 3 else [0, 1]:
					var fit := float(used.size[i]) / grid * 4.0
					if absf(fit - roundf(fit)) > 0.01 and used.get("origin", "") == "corner":
						Files.note(item, "problem", "%s is %s %s long and does not fit the grid of %s" % [id, used.size[i], u, grid])
	if triangles > 0:
		item.measured["triangles in view, at most"] = int(triangles)
	var budget := Files.of(numbers, "budget")
	if Files.num(budget, "triangles") > 0 and triangles > Files.num(budget, "triangles"):
		Files.note(item, "problem", "%d triangles together, the budget is %d" % [triangles, budget.triangles])
	if Files.num(budget, "draw_calls") > 0 and draws > Files.num(budget, "draw_calls"):
		Files.note(item, "note", "up to %d draw calls, the budget is %d. Put repeated pieces into a MultiMesh or a GridMap, or give them one shared material" % [draws, budget.draw_calls])

func _screen(item: Dictionary, d: Dictionary) -> void:
	for touch: Variant in Files.list(item.spec, "touch"):
		if touch is Dictionary and Files.list(touch, "size").size() == 2 and minf(touch.size[0], touch.size[1]) < d.touch[0]:
			Files.note(item, "problem", "\"%s\" is %d x %d px, too small for a thumb: at least %d" % [touch.get("name", ""), touch.size[0], touch.size[1], d.touch[0]])
	for text: Variant in Files.list(item.spec, "text"):
		if text is Dictionary and Files.num(text, "size") > 0 and Files.num(text, "size") < d.text[0]:
			Files.note(item, "problem", "the text \"%s\" is %d px, too small to read on a phone: at least %d" % [text.get("name", ""), text.size, d.text[0]])
	for id: Variant in Files.list(item.spec, "leads_to"):
		_needs(item, str(id), "leads to")

## Can every screen be reached, and left again?
func _ways() -> void:
	var screens := items.values().filter(func(i: Dictionary) -> bool: return i.kind == "screen")
	if screens.is_empty():
		return
	var open: Array = screens.filter(func(i: Dictionary) -> bool: return i.spec.get("start", false) == true).map(func(i: Dictionary) -> String: return i.id)
	if open.is_empty():
		general.append(["note", "no screen says \"start\": true, so it is not checked whether all can be reached"])
		return
	var seen := {}
	while not open.is_empty():
		var id: String = open.pop_back()
		if not seen.has(id) and items.has(id):
			seen[id] = true
			open.append_array(Files.list(items[id].spec, "leads_to"))
	for item: Dictionary in screens:
		if not seen.has(item.id):
			Files.note(item, "problem", "no other screen leads here")
		if Files.list(item.spec, "leads_to").is_empty():
			Files.note(item, "problem", "there is no way out of this screen")

func _trigger(item: Dictionary, on: String) -> void:
	var part := on.split(".")
	if part[0] == "game" and part.size() == 2:
		return   # an event of the rules, such as game.match
	if part.size() < 2 or not items.has(part[0]):
		Files.note(item, "problem", "starts on \"%s\". Write hero.attack.contact, menu.play or game.win, with ids that have a brief" % on)
		return
	var target: Dictionary = items[part[0]]
	if target.kind == "screen":
		if not Files.list(target.spec, "touch").any(func(t: Variant) -> bool: return t is Dictionary and t.get("name") == part[1]):
			Files.note(item, "problem", "starts on %s, but the screen %s has no \"%s\" to touch" % [on, part[0], part[1]])
		return
	for clip: Dictionary in _clips(part[0]):
		if clip.name == part[1] and (part.size() == 2 or Files.of(clip, "events").has(part[2])):
			return
	Files.note(item, "problem", "starts on %s, which no clip of %s has" % [on, part[0]])

static func bright(c: Color) -> float:
	return c.srgb_to_linear().get_luminance()

func _colours() -> void:
	var palette := Files.of(numbers, "palette")
	for name_: String in palette:
		if not Color.html_is_valid(str(palette[name_])):
			general.append(["problem", "the colour \"%s\" is not a code such as #E8B04A" % name_])
			return
	if palette.has("hero") and palette.has("ground"):
		var a := bright(Color.html(palette.hero))
		var b := bright(Color.html(palette.ground))
		var contrast := (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)
		if contrast < 3.0:
			general.append(["note", "hero and ground are close in brightness (%.1f to 1). What matters will be hard to find on a phone in the sun. 3 to 1 is a good start" % contrast])

# ---- the answer ----

func _tell(derived: Dictionary) -> int:
	print("BOTCROWD what follows from the numbers:")
	for key: String in derived:
		print("   %9s %-5s %s" % [snappedf(derived[key][0], 0.01), derived[key][1], derived[key][2]])
	var bad := 0
	for one: Array in general:
		bad += int(one[0] == "problem")
		print("BOTCROWD %s %s" % ["PROBLEM" if one[0] == "problem" else "note", one[1]])
	var here := 0
	for item: Dictionary in items.values():
		here += int(item.measured.get("here", false) and item.spec.has("file"))
		for one: Array in item.found:
			bad += int(one[0] == "problem")
			print("BOTCROWD %s %s: %s" % ["PROBLEM" if one[0] == "problem" else "note", item.id, one[1]])
	var due := items.values().filter(func(i: Dictionary) -> bool: return i.spec.has("file")).size()
	print("BOTCROWD %d briefs, %d of %d files delivered, %d problem%s" % [items.size(), here, due, bad, "" if bad == 1 else "s"])
	return bad
