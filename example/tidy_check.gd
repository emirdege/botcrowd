extends SceneTree
## tidy.gd takes botcrowd out of a game again: afterwards the list of files is the same as before it came, and nothing else is touched.
## godot --headless --path . --script res://example/tidy_check.gd

const Alone := preload("res://addons/botcrowd/alone.gd")
var bad := 0
var tried := 0
var game := ""
var out := ""

func _initialize() -> void:
	out = Alone.folder("res://botcrowd_out/tidy")
	Alone.clear(out)
	Alone.folder("res://botcrowd_out/tidy")
	game = out.path_join("scrap-quilt")
	_copy("res://showcase/scrap-quilt", game)
	for file: String in ["botcrowd_adapter.gd", "botcrowd_adapter.gd.uid", "touch_areas.gd", "touch_areas.gd.uid"]:      # as if nobody had tested it yet
		if FileAccess.file_exists(game.path_join(file)):
			DirAccess.remove_absolute(game.path_join(file))
	_put("addons/other/other.gd", "extends Node\n")      # somebody else's addon
	_is("the game can be imported", Alone.import(game) == "")      # Godot makes its own files now
	var before := _list("")
	var settings := FileAccess.get_file_as_string(game.path_join("project.godot"))
	# Botcrowd comes, is used, and its panel gets turned on.
	_copy("res://addons/botcrowd", game.path_join("addons/botcrowd"))
	_put("botcrowd_adapter.gd", "extends BotcrowdRealtimeAdapter\n")
	_is("it can be imported with botcrowd", Alone.import(game) == "")
	OS.execute(OS.get_executable_path(), ["--headless", "--path", game, "--script", "res://addons/botcrowd/survive.gd", "--", "seconds=5"])
	_put("project.godot", settings + "\n[editor_plugins]\n\nenabled=PackedStringArray(\"res://addons/botcrowd/plugin.cfg\")\n")
	var with := _list("")
	_is("the tools left something: %d files" % (with.size() - before.size()), with.size() > before.size() + 40 and with.keys().any(func(f: String) -> bool: return f.begins_with("botcrowd_out/")))
	var said := _tidy([])
	var now := FileAccess.get_file_as_string(game.path_join("project.godot"))
	_is("without do=yes nothing happens: " + said[1], said[0] == 0 and _list("") == with and "botcrowd/plugin.cfg" in now)
	# What it must not do.
	_put("uses.gd", "extends Node\nconst P := preload(\"res://addons/botcrowd/personas.gd\")\n")
	said = _tidy(["do=yes"])
	_is("it stops if the game uses botcrowd: " + said[1], said[0] == 1 and "uses.gd" in said[1] and _list("").size() == with.size() + 1)
	for code: String in ["const P := preload(\"addons/botcrowd/personas.gd\")", "const P := preload(\"%s\")" % FileAccess.get_file_as_string(game.path_join("addons/botcrowd/personas.gd.uid")).strip_edges()]:
		_put("uses.gd", "extends Node\n" + code + "\n")
		_is("also if it is written like this: " + code, _tidy(["do=yes"])[0] == 1 and _list("").size() == with.size() + 1)
	DirAccess.remove_absolute(game.path_join("uses.gd"))
	_put("project.godot", now + "\n[autoload]\n\nHelp=\"*res://addons/botcrowd/personas.gd\"\n")
	_is("and if project.godot starts something of it", _tidy(["do=yes"])[0] == 1 and _list("") == with)
	_put("project.godot", now)
	if OS.get_name() in ["Windows", "macOS"]:
		_is("not into the game either if it is written in other letters", _tidy(["do=yes", "keep=" + game.to_upper().path_join("kept")])[0] == 1 and _list("") == with)
	else:      # links need special rights on Windows
		var far := out.path_join("far")
		DirAccess.make_dir_recursive_absolute(far)
		DirAccess.copy_absolute(game.path_join("project.godot"), far.path_join("diary.txt"))
		DirAccess.rename_absolute(game.path_join("botcrowd_out"), out.path_join("results"))
		DirAccess.open(game).create_link(far, game.path_join("botcrowd_out"))
		_is("it does not follow a link out of the game", _tidy(["do=yes"])[0] == 1 and FileAccess.file_exists(far.path_join("diary.txt")))
		DirAccess.remove_absolute(game.path_join("botcrowd_out"))
		DirAccess.rename_absolute(out.path_join("results"), game.path_join("botcrowd_out"))
	_is("not into the game itself", _tidy(["do=yes", "keep=" + game.path_join("kept")])[0] == 1 and _list("") == with)
	_is("never out of botcrowd itself", _tidy(["do=yes", "game=" + ProjectSettings.globalize_path("res://")])[0] == 1 and FileAccess.file_exists("res://addons/botcrowd/tidy.gd"))
	_put("ui/touch_areas.gd", "extends Control\n")      # a file of the game that only has the same name
	var mine := FileAccess.get_file_as_string("res://addons/botcrowd/personas.gd") + "# mine\n"
	_put("addons/botcrowd/personas.gd", mine)
	said = _tidy(["do=yes"])
	var left := _list("")
	for file: String in before:
		left.erase(file)
	var names := left.keys().filter(func(f: String) -> bool: return f != "botcrowd_adapter.gd.uid")
	names.sort()
	_is("what somebody changed or wrote stays, and is named: %s" % [names], names == ["addons/botcrowd/personas.gd", "addons/botcrowd/personas.gd.uid", "botcrowd_adapter.gd", "ui/touch_areas.gd"] and "personas.gd" in said[1] and "botcrowd_adapter.gd" in said[1])
	var tidy: Script = load("res://addons/botcrowd/tidy.gd")
	var custom := "[mine]\n\npath=\"res://addons/botcrowd/plugin.cfg\"\n"
	_is("the same words elsewhere in project.godot stay", tidy._without_panel(custom) == custom and tidy._without_panel(custom + "\n[editor_plugins]\n\nenabled=PackedStringArray(\"res://addons/botcrowd/plugin.cfg\")\n").strip_edges() == custom.strip_edges())
	# And the whole way.
	said = _tidy(["do=yes", "changed=yes", "keep=" + out.path_join("kept")])
	_is("a file of the game with the name of ours is still there", FileAccess.file_exists(game.path_join("ui/touch_areas.gd")))
	Alone.clear(game.path_join("ui"))
	DirAccess.remove_absolute(game.path_join("ui"))
	_is("every file is as it was before: %s" % said[1], said[0] == 0 and _list("") == before)
	_is("the settings are as they were", FileAccess.get_file_as_string(game.path_join("project.godot")).strip_edges() == settings.strip_edges())
	_is("the adapter is kept outside", FileAccess.file_exists(out.path_join("kept/botcrowd_adapter.gd")))
	_is("the game still imports", Alone.import(game) == "")
	print("BOTCROWD %d files in the game before, %d with botcrowd, %d after" % [before.size(), with.size(), _list("").size()])
	print("BOTCROWD %d checks, %d wrong" % [tried, bad])
	quit(1 if bad else 0)

func _tidy(args: Array) -> Array:
	var said := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/tidy.gd", "--", "game=" + game] + args, said, true)
	return [code, "".join(said)]

## Every file and what is in it, without Godot's own cache. project.godot is compared by itself.
func _list(folder: String) -> Dictionary:
	var all := {}
	var dir := DirAccess.open(game.path_join(folder))
	dir.include_hidden = true
	for file in dir.get_files():
		all[folder.path_join(file)] = "" if file == "project.godot" else FileAccess.get_md5(game.path_join(folder).path_join(file))
	for sub in dir.get_directories():
		if sub != ".godot":
			all.merge(_list(folder.path_join(sub)))
	return all

func _put(file: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(game.path_join(file).get_base_dir())
	var f := FileAccess.open(game.path_join(file), FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _copy(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	var dir := DirAccess.open(from)
	dir.include_hidden = true
	for file in dir.get_files():
		DirAccess.copy_absolute(from.path_join(file), to.path_join(file))
	for folder in dir.get_directories():
		if folder != ".godot":
			_copy(from.path_join(folder), to.path_join(folder))

func _is(what: String, ok: bool) -> void:
	tried += 1
	if not ok:
		bad += 1
		print("BOTCROWD PROBLEM not true: ", what)
