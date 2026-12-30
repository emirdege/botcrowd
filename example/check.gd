extends SceneTree
## Loads every script of the addon, then sends the bots through the example twice and looks at what they found.
## godot --headless --path . --script res://example/check.gd

const ADDON := "res://addons/botcrowd"
const OUT := "res://botcrowd_out/check"
const WORST := "Level 6 (Glacier)"
var bad := 0
var tried := 0

func _initialize() -> void:
	for file in DirAccess.get_files_at(ADDON):
		if file.get_extension() == "gd":
			var script: GDScript = load(ADDON.path_join(file))
			_is(file + " loads", script != null and script.can_instantiate())
	# Another number of games at once must not change anything either.
	var first := _play("first", 2)
	var again := _play("again", 1)
	_is("no script errors and no stuck games", "No stuck games or script errors seen." in first)
	_is("nobody finishes level 6, which is broken on purpose", "\n| %s | 0/8 | 0/8 | 0/8 |" % WORST in first)
	var spot := RegEx.create_from_string("\\n- Level 2 \\(Orchard\\): (\\d+) of \\1 losses happen between 30% and 35%")
	_is("every loss in level 2 is at its narrow gap", spot.search(first) != null)
	for level: String in ["Level 1 (Meadow)", "Level 3 (Harbour)", "Level 5 (Lighthouse)"]:
		_is("everybody finishes " + level, "\n| %s | 8/8 | 8/8 | 8/8 |" % level in first)
	_is("the same seed gives the same numbers", first == again)
	print("BOTCROWD %d checks, %d wrong" % [tried, bad])
	quit(1 if bad else 0)

## The summary without the line that says how long it took.
func _play(name_: String, workers: int) -> String:
	var out := OUT.path_join(name_)
	var file := out.path_join("summary.md")
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(file)
	var said := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", ADDON + "/run.gd", "--", "workers=%d" % workers, "out=" + out], said, true)
	_is("run.gd ends well, %s time" % name_, code == 0)
	if code != 0:
		print("".join(said).right(3000))
	var lines := FileAccess.get_file_as_string(file).split("\n") if FileAccess.file_exists(file) else PackedStringArray()
	if lines.size() < 3:
		return ""
	lines.remove_at(1)
	return "\n".join(lines)

func _is(what: String, ok: bool) -> void:
	tried += 1
	if not ok:
		bad += 1
		print("BOTCROWD PROBLEM not true: ", what)
