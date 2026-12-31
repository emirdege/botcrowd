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
	for file: String in ["botcrowd_adapter.gd", "botcrowd_adapter.gd.uid"]:      # as if nobody had tested it yet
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
	_is("without do=yes nothing happens: " + said[1], said[0] == 0 and _list("") == with)
	# What it must not do.
	_put("uses.gd", "extends Node\nconst P := preload(\"res://addons/botcrowd/personas.gd\")\n")
	said = _tidy(["do=yes"])
	_is("it stops if the game uses botcrowd: " + said[1], said[0] == 1 and "uses.gd" in said[1] and _list("").size() == with.size() + 1)
	DirAccess.remove_absolute(game.path_join("uses.gd"))
	_is("not into the game itself", _tidy(["do=yes", "keep=" + game.path_join("kept")])[0] == 1 and _list("") == with)
	_is("never out of botcrowd itself", _tidy(["do=yes", "game=" + ProjectSettings.globalize_path("res://")])[0] == 1 and FileAccess.file_exists("res://addons/botcrowd/tidy.gd"))
	var mine := FileAccess.get_file_as_string("res://addons/botcrowd/personas.gd") + "# mine\n"
	_put("addons/botcrowd/personas.gd", mine)
	said = _tidy(["do=yes"])
	var left := _list("")
	for file: String in before:
		left.erase(file)
	var names := left.keys().filter(func(f: String) -> bool: return f.get_extension() != "uid")
	names.sort()
	_is("what somebody changed or wrote stays, and is named: %s" % [names], names == ["addons/botcrowd/personas.gd", "botcrowd_adapter.gd"] and "personas.gd" in said[1] and "botcrowd_adapter.gd" in said[1])
	# And the whole way.
	said = _tidy(["do=yes", "changed=yes", "keep=" + out.path_join("kept")])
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
