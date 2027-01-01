extends SceneTree
## Five tools whose right answer is known before they run, because the question is small enough to work out by hand:
## plan.gd, grow.gd, find.gd, release.gd and night.gd.
## godot --headless --path . --script res://example/answers_check.gd        only=plan   one of them

const Alone := preload("res://addons/botcrowd/alone.gd")
const TOOLS := "res://addons/botcrowd/"
var out := ""
var bad := 0
var tried := 0

func _initialize() -> void:
	out = Alone.folder("res://botcrowd_out/answers")
	Alone.clear(out)
	Alone.folder("res://botcrowd_out/answers")
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("only="):
			only = arg.get_slice("=", 1)
	for test: String in ["plan", "grow", "find", "release", "night"]:
		if only in ["", test]:
			call("_" + test)
	print("BOTCROWD %d checks, %d wrong" % [tried, bad])
	quit(1 if bad else 0)

# ---- plan.gd: a plan says how many regular players win at the first try. With patience=1 only they get past. ----

func _plan() -> void:
	var one := func(args: Array) -> Dictionary: return _rows(_tool("plan.gd", ["n=2000", "out=" + out.path_join("plan.md")] + args)[1], 1)
	var r: Dictionary = one.call(["plan=50", "patience=1"])
	_near("half of the players pass a level that half should pass", _number(r, "regular", 2), 50, 5)
	_is("beginners pass it less often and experts more often: %s" % [r], _number(r, "novice", 2) < _number(r, "regular", 2) - 5 and _number(r, "regular", 2) < _number(r, "expert", 2) - 5)
	_near("a tenth fails a level that a tenth should fail", _number(one.call(["plan=90", "patience=1"]), "regular", 2), 90, 4)
	_near("two such levels in a row", _number(one.call(["plan=50x2", "patience=1"]), "regular", 2), 25, 5)
	_near("20 points of help after the first loss: 5% + 95% x 25%", _number(one.call(["plan=5", "patience=2", "help=20"]), "regular", 2), 29, 6)
	_is("most leave at the peak", r.size() > 0 and str(one.call(["plan=95x20", "peak=10:60:15", "patience=1"]).get("regular", ["", "", "", "", "", ""])[5]).begins_with("20"))
	_near("60 levels that nearly everybody wins, a minute each, are an hour", _number(one.call(["plan=99x60", "minutes=1"]), "regular", 4), 1.0, 0.11)
	_is("a plan that cannot be read is no plan", _tool("plan.gd", ["plan=120x3", "out=" + out.path_join("plan.md")])[0] == 1)

# ---- grow.gd: one model gets twice as strong every day, the other each time 600 seconds of play are paid. ----

func _grow() -> void:
	var cards := out.path_join("cards")
	_put(cards.path_join("daily.md"), "---\ntitle: Daily\nmodel: daily.gd\n---\n")
	_put(cards.path_join("daily.gd"), "extends BotcrowdGrowth\nvar p := 1.0\nfunc power() -> float: return p\nfunc new_day() -> void:\n\tp *= 2.0\n\thighlights += 1\n")
	_put(cards.path_join("paid.md"), "---\ntitle: Paid\nmodel: paid.gd\n---\n")
	_put(cards.path_join("paid.gd"), "extends BotcrowdGrowth\nvar p := 1.0\nfunc power() -> float: return p\nfunc pass_time(s: float, online: bool) -> void: money += s if online else 0.0\nfunc choices() -> Array[Dictionary]: return [{\"id\": 1, \"price\": 600.0, \"gain\": 1.0}]\nfunc take(_id: Variant) -> void:\n\tp *= 2.0\n\thighlights += 1\n")
	var text: String = _tool("grow.gd", ["cards=" + cards, "days=30", "n=3", "out=" + out.path_join("growth.md")])[1]
	var daily := {}
	var paid := {}
	for line: Array in _table(text):
		if line[0] in ["Daily", "Paid"]:
			(daily if line[0] == "Daily" else paid)[line[1]] = line
	# habit, day 1, day 7, highlights in week 1, in the last week, visits with nothing to do, compared with devoted
	_same("one doubling a day: 1 and 7 of 30", daily.get("quick"), ["Daily", "quick", "3%", "23%", "1.0", "1.0", "100%", "100%"])
	_same("5 minutes a day pay every second day", paid.get("quick"), ["Paid", "quick", "0%", "20%", "0.4", "0.6", "50%", "4%"])
	_same("30 minutes a day pay three times", paid.get("regular"), ["Paid", "regular", "3%", "23%", "3.0", "3.0", "0%", "25%"])
	_same("two hours a day pay twelve times", paid.get("devoted"), ["Paid", "devoted", "3%", "23%", "12.0", "12.0", "0%", "100%"])

# ---- find.gd: counted here a second time, in another way. ----

func _find() -> void:
	var games := Array(FileAccess.get_file_as_string("res://library/games.tsv").replace("\r", "").split("\n", false)).slice(1).map(func(l: String) -> PackedStringArray: return l.split("\t"))
	var with := func(tags: Array, without := "?") -> Array: return games.filter(func(g: PackedStringArray) -> bool: return tags.all(func(t: String) -> bool: return ";%s;" % t in ";%s;" % g[5]) and not ";%s;" % without in ";%s;" % g[5])
	var both: Array = with.call(["Puzzle", "Horror"])
	var said: String = _tool("find.gd", ["tags=puzzle, Horror"])[1]
	_is("%d games are puzzles and horror" % both.size(), both.size() > 5 and "%d games fit." % both.size() in said)
	var shown := _table(said).filter(func(l: Array) -> bool: return l.size() == 6 and l[1].is_valid_int())
	_is("every game it shows is one of them", shown.size() >= 5 and shown.all(func(l: Array) -> bool: return both.any(func(g: PackedStringArray) -> bool: return g[0].strip_edges() == l[0])))
	_is("skip= leaves out", "%d games fit." % with.call(["Puzzle", "Horror"], "Indie").size() in _tool("find.gd", ["tags=Puzzle,Horror", "skip=Indie"])[1])
	said = _tool("find.gd", ["like=Vampire Survivors", "n=5"])[1]
	_is("a game is not like itself, but like others with its rare tags", said.begins_with("Vampire Survivors (") or "\nVampire Survivors (" in said)
	shown = _table(said).filter(func(l: Array) -> bool: return l.size() == 6 and l[1].is_valid_int())
	_is("and those are bullet games: %s" % [shown.map(func(l: Array) -> String: return l[0])], shown.size() >= 5 and shown.all(func(l: Array) -> bool: return l[0] != "Vampire Survivors") and shown.slice(0, 5).filter(func(l: Array) -> bool: return "Bullet" in l[5] or "Rogue" in l[5]).size() >= 4)
	var word := RegEx.create_from_string("(?i)(^|[ :;\\-])merge")
	var phones := Array(FileAccess.get_file_as_string("res://library/phone_games.tsv").replace("\r", "").split("\n", false)).slice(1).map(func(l: String) -> PackedStringArray: return l.split("\t")).filter(func(c: PackedStringArray) -> bool: return word.search(c[0] + ";" + c[7]) != null)
	said = _tool("find.gd", ["phone=Merge"])[1]
	_is("%d phone games are about merging" % phones.size(), phones.size() > 5 and "%d phone games have" % phones.size() in said)
	_is("a tag that does not exist is named", _tool("find.gd", ["tags=Puzzel"])[0] == 1 and "no tag \"Puzzel\"" in _tool("find.gd", ["tags=Puzzel"])[1])

# ---- release.gd: a project with ten things wrong, and the same one without them. ----

const FINE := """config_version=5
[application]
config/name="Small"
run/main_scene="res://main.tscn"
config/icon="res://icon.png"
[display]
window/size/viewport_width=720
window/size/viewport_height=1280
window/stretch/mode="canvas_items"
window/stretch/aspect="expand"
window/handheld/orientation=1
[rendering]
renderer/rendering_method="gl_compatibility"
renderer/rendering_method.mobile="gl_compatibility"
"""
const FINE_EXPORT := """[preset.0]
name="Android"
platform="Android"
[preset.0.options]
gradle_build/use_gradle_build=true
gradle_build/export_format=1
gradle_build/target_sdk="36"
architectures/arm64-v8a=true
version/name="1.0"
package/unique_name="org.small.game"
launcher_icons/main_192x192="res://icon.png"
launcher_icons/adaptive_foreground_432x432="res://icon.png"
permissions/internet=true
[preset.1]
name="iOS"
platform="iOS"
[preset.1.options]
application/app_store_team_id="ABCDE12345"
application/bundle_identifier="org.small.game"
application/min_ios_version="15.0"
icons/icon_1024x1024="res://icon.png"
"""
const FINE_CODE := """extends Node2D
var area := DisplayServer.get_display_safe_area()
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch: print(e.position)
"""
## what release.gd has to say: [file, what is there, what is written instead]
const PLANTED := {
	"STOP  the picture does not grow": ["project.godot", "window/stretch/mode=\"canvas_items\"", ""],
	"STOP  the phone is held sideways": ["project.godot", "window/handheld/orientation=1", "window/handheld/orientation=0"],
	"STOP  nothing in the game answers to touch": ["main.gd", "InputEventScreenTouch: print(e.position)", "InputEventKey: pass"],
	"look  the game never asks where the camera cut-out is": ["main.gd", "DisplayServer.get_display_safe_area()", "0"],
	"STOP  the game would target Android API 33": ["export_presets.cfg", "target_sdk=\"36\"", "target_sdk=\"33\""],
	"STOP  the format is APK": ["export_presets.cfg", "export_format=1", "export_format=0"],
	"STOP  arm64-v8a is off": ["export_presets.cfg", "arm64-v8a=true", "arm64-v8a=false"],
	"STOP  the package name is": ["export_presets.cfg", "package/unique_name=\"org.small.game\"", "package/unique_name=\"com.example.game\""],
	"STOP  application/app_store_team_id is empty": ["export_presets.cfg", "ABCDE12345", ""],
	"STOP  min_ios_version is 11.0": ["export_presets.cfg", "min_ios_version=\"15.0\"", "min_ios_version=\"11.0\""],
}

func _release() -> void:
	var files := {"project.godot": FINE, "export_presets.cfg": FINE_EXPORT, "main.gd": FINE_CODE}
	var said := _project("release_fine", files, "release.gd", [])
	_is("nothing stops a game that has everything: " + said.right(700), "BOTCROWD 0 would stop a release, 0 to look at" in said)
	for what: String in PLANTED:
		var p: Array = PLANTED[what]
		_is("%s is really there" % p[1], files[p[0]].count(p[1]) == 1)
		files[p[0]] = files[p[0]].replace(p[1], p[2])
	said = _project("release_broken", files, "release.gd", [])
	for what: String in PLANTED:
		_is("found: " + what, "BOTCROWD " + what in said)
	_is("and nothing else: " + said.right(1500), "BOTCROWD 9 would stop a release, 1 to look at" in said)

# ---- night.gd: a game with one button. In the broken one it has a mistake that shows after some taps. ----

func _night() -> void:
	var code := "extends Control\nvar taps := 0\nfunc _ready() -> void:\n\tset_anchors_preset(PRESET_FULL_RECT)\n\tvar b := Button.new()\n\tb.text = \"Tap\"\n\tb.position = Vector2(60, 300)\n\tb.size = Vector2(600, 600)\n\tb.pressed.connect(_tap)\n\tadd_child(b)\nfunc _tap() -> void:\n\ttaps += 1\n"
	for broken: bool in [false, true]:
		var name_ := "night_broken" if broken else "night_fine"
		var said := _project(name_, {"project.godot": FINE, "main.gd": code + ("\tif taps == 5: get_node(\"Gone\").queue_free()\n" if broken else "")}, "night.gd", ["hours=0.02", "calm=1", "window=no"])
		var file := out.path_join(name_ + "/botcrowd_out/night.md")
		var page := FileAccess.get_file_as_string(file) if FileAccess.file_exists(file) else said
		for step: String in ["Settings for the stores", "Every screen", "Speed"]:
			_is("%s: the page has the part %s" % [name_, step], "\n## %s\n" % step in page)
		if broken:
			var line: Array = Array(page.split("\n")).filter(func(l: String) -> bool: return "main.gd:13" in l)
			_is("the mistake is on the page once, with a way to play it again: " + page.left(900), line.size() == 1 and line[0].begins_with("| ") and "`survive.gd -- seed=1 seconds=300`" in line[0])
		else:
			_is("a healthy game has a quiet night: " + page.left(900), "None in these rounds" in page and "1 rounds in a row found nothing new" in page.to_lower())

# ---- helpers ----

func _tool(name_: String, args: Array, project := "res://") -> Array:
	var said := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path(project), "--script", TOOLS + name_, "--"] + args, said, true)
	return [code, "".join(said).replace("\r", "")]

## A small game with the addon in it.
func _project(name_: String, files: Dictionary, tool_: String, args: Array) -> String:
	var folder := out.path_join(name_)
	_copy(TOOLS.trim_suffix("/"), folder.path_join("addons/botcrowd"))
	_put(folder.path_join("main.tscn"), "[gd_scene load_steps=2 format=3]\n[ext_resource type=\"Script\" path=\"res://main.gd\" id=\"1\"]\n[node name=\"Main\" type=\"%s\"]\nscript = ExtResource(\"1\")\n" % ("Control" if "extends Control" in files["main.gd"] else "Node2D"))
	Image.create_empty(64, 64, false, Image.FORMAT_RGB8).save_png(folder.path_join("icon.png"))
	for file: String in files:
		_put(folder.path_join(file), files[file])
	_is("%s can be imported" % name_, Alone.import(folder) == "")
	return _tool(tool_, args, folder)[1]

## The rows of all tables in a text, without spaces around the words.
func _table(text: String) -> Array:
	return Array(text.split("\n")).filter(func(l: String) -> bool: return l.begins_with("| ")).map(func(l: String) -> Array: return Array(l.trim_prefix("|").trim_suffix("|").split("|")).map(func(c: String) -> String: return c.strip_edges()))

## Those with one name in a column, by that name. Only the first of each.
func _rows(text: String, column: int) -> Dictionary:
	var all := {}
	for line: Array in _table(text):
		if line.size() == 6 and not all.has(line[column]):
			all[line[column]] = line
	return all

func _number(rows: Dictionary, name_: String, column: int) -> float:
	return float(str(rows[name_][column]).trim_suffix("%")) if rows.has(name_) else -1000.0

func _near(what: String, got: float, wanted: float, off: float) -> void:
	_is("%s: %s, and %s was expected" % [what, got, wanted], absf(got - wanted) <= off)

func _same(what: String, got: Variant, wanted: Array) -> void:
	_is("%s: %s, and %s was expected" % [what, got, wanted], got is Array and got == wanted)

func _put(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _copy(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for file in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(file), to.path_join(file))
	for folder in DirAccess.get_directories_at(from):
		_copy(from.path_join(folder), to.path_join(folder))

func _is(what: String, ok: bool) -> void:
	tried += 1
	if not ok:
		bad += 1
		print("BOTCROWD PROBLEM not true: ", what)
