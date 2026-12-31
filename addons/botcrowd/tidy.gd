extends SceneTree
## Takes botcrowd out of a game again, so that only the files of the game remain. Run it from the botcrowd folder, not from the game:
## godot --headless --path BOTCROWD --script res://addons/botcrowd/tidy.gd -- game=C:/games/mine
##   do=yes      really remove. Without it, it only says what it would do
##   keep=PATH   move the adapters there, a folder outside the game, for the next test. Without it they stay in the game
##   changed=yes also remove files in addons/botcrowd that differ from the ones here: an older copy, or somebody changed them
## Removes the files in addons/botcrowd that are the same as here, botcrowd_out, and the entry of the panel in project.godot.
## Stops if the game itself uses something of botcrowd. Parts that were copied into the game, briefs and journey.json belong to the game.

const HERE := "res://addons/botcrowd"
const PANEL := "\"res://addons/botcrowd/plugin.cfg\""
var o := {"game": "", "do": "no", "keep": "", "changed": "no"}
var game := ""

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2 and o.has(kv[0]):
			o[kv[0]] = kv[1]
		else:
			printerr("BOTCROWD unknown option ", arg)
	quit(_run())

func _run() -> int:
	game = _path(o.game)
	if o.game == "" or not FileAccess.file_exists(game.path_join("project.godot")):
		return _no("game= has to be the folder of the game, the one with project.godot")
	if game == _path(ProjectSettings.globalize_path("res://")) or FileAccess.file_exists(game.path_join("addons/botcrowd/tidy.gd")) and FileAccess.file_exists(game.path_join(".claude-plugin/plugin.json")):
		return _no("this is botcrowd itself, not a game")
	var keep := _path(o.keep) if o.keep else ""
	var alike := func(path: String) -> String: return path.to_lower() if OS.get_name() in ["Windows", "macOS"] else path      # there C:/Games is C:/games
	if keep and (alike.call(keep) + "/").begins_with(alike.call(game) + "/"):
		return _no("keep= has to be a folder outside the game")
	for folder: String in ["addons", "addons/botcrowd", "botcrowd_out"]:
		var above := DirAccess.open(game.path_join(folder).get_base_dir())
		if above and above.is_link(folder.get_file()):
			return _no("%s is a link to another place, so nothing was removed. Take the link away yourself" % folder)
	var settings := FileAccess.get_file_as_string(game.path_join("project.godot"))
	var used := _used("")
	if "addons/botcrowd/" in _without_panel(settings):      # an autoload, for example
		used.append("project.godot")
	if used:
		return _no("the game itself uses botcrowd, so nothing was removed: " + ", ".join(used.slice(0, 5)))
	var ours: Array[String] = []
	var other: Array[String] = []
	for file in _files("addons/botcrowd"):
		(ours if _same(file) or o.changed == "yes" else other).append(file)
	var results := _files("botcrowd_out")
	var adapters := _adapters("")
	print("BOTCROWD %d files of botcrowd, %d results%s" % [ours.size(), results.size(), ", the panel in project.godot" if _without_panel(settings) != settings else ""])
	for file in adapters:
		print("BOTCROWD %s  %s" % ["moves " if keep else "stays ", file + ("" if keep else ", it was written for this game. keep=FOLDER moves it out")])
	for file in other:
		print("BOTCROWD stays   %s, it is not the same as in this botcrowd. changed=yes removes it too" % file)
	if o.do != "yes":
		print("BOTCROWD nothing was removed. do=yes does it")
		return 0
	for file in adapters if keep else []:
		var to := keep.path_join(file)
		if FileAccess.file_exists(to):
			return _no("%s is there already, so nothing was removed" % to)
	for file in adapters if keep else []:
		DirAccess.make_dir_recursive_absolute(keep.path_join(file).get_base_dir())
		if DirAccess.copy_absolute(game.path_join(file), keep.path_join(file)) != OK:
			return _no("%s cannot be written, so nothing was removed" % keep.path_join(file))
	var stuck: Array[String] = []
	for file in ours + results + (adapters if keep else [] as Array[String]):
		for path: String in [game.path_join(file), game.path_join(file + ".uid")]:
			if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
				stuck.append(path.trim_prefix(game + "/"))
	for folder: String in ["addons/botcrowd", "botcrowd_out", "addons"]:
		_empty(folder)
	if _without_panel(settings) != settings:
		var f := FileAccess.open(game.path_join("project.godot"), FileAccess.WRITE)
		f.store_string(_without_panel(settings))
		f.close()
	var rest := _files("addons/botcrowd") + _files("botcrowd_out") + _adapters("")
	print("BOTCROWD %s" % ("only the files of the game are left. Godot forgets the old class names when it imports the next time" if rest.is_empty() else "%d files are still there: %s" % [rest.size(), ", ".join(rest.slice(0, 5))]))
	if stuck:
		return _no("could not remove %s. Is it open in another program?" % ", ".join(stuck.slice(0, 5)))
	return 0

func _no(why: String) -> int:
	printerr("BOTCROWD ", why)
	return 1

static func _path(path: String) -> String:
	return ProjectSettings.globalize_path(path).replace("\\", "/").simplify_path().trim_suffix("/")

## Godot writes a .uid beside each script. It belongs to the script, and stays if that stays.
func _same(file: String) -> bool:
	var script := file.trim_suffix(".uid")
	var here := HERE.path_join(script.trim_prefix("addons/botcrowd/"))
	return FileAccess.file_exists(here) and (_text(here) == _text(game.path_join(script)) or not FileAccess.file_exists(game.path_join(script)))

## git may write other line ends on Windows.
static func _text(path: String) -> String:
	return FileAccess.get_file_as_bytes(path).get_string_from_utf8().replace("\r", "")

func _files(folder: String) -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open(game.path_join(folder))
	if dir == null:
		return out
	dir.include_hidden = true
	for file in dir.get_files():
		out.append(folder.path_join(file))
	for sub in dir.get_directories():
		if not dir.is_link(sub):
			out += _files(folder.path_join(sub))
	return out

## The game's own scripts, without addons, results and hidden folders.
func _scripts(folder: String) -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(game.path_join(folder)):
		if file.get_extension() in ["gd", "cs", "tscn", "tres"]:
			out.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(game.path_join(folder)):
		if not sub.begins_with(".") and not folder.path_join(sub) in ["addons/botcrowd", "botcrowd_out"]:
			out += _scripts(folder.path_join(sub))
	return out

## An adapter, or a model for contest.gd and grow.gd, is known by what it extends. They are no part of the game itself.
func _adapters(folder: String) -> Array[String]:
	var out: Array[String] = []
	var kind := RegEx.create_from_string("(?m)^extends +(Botcrowd\\w*Adapter|BotcrowdTouchAreas|\"res://addons/botcrowd/(\\w*adapter|touch_areas|challenge|growth)\\.gd\")")
	for file in _scripts(folder):
		if file.get_extension() == "gd" and (file.get_file() == "botcrowd_adapter.gd" or kind.search(FileAccess.get_file_as_string(game.path_join(file))) != null):
			out.append(file)
	return out

## Files of the game that would break without botcrowd: by path, by class name or by the uid of one of its files.
func _used(folder: String) -> Array:
	var adapters := _adapters(folder)
	var ids := _files("addons/botcrowd").filter(func(file: String) -> bool: return file.ends_with(".uid")).map(func(file: String) -> String: return FileAccess.get_file_as_string(game.path_join(file)).strip_edges())
	return Array(_scripts(folder)).filter(func(file: String) -> bool:
		var text := FileAccess.get_file_as_string(game.path_join(file))
		var code := "\n".join(Array(text.split("\n")).filter(func(l: String) -> bool: return not l.strip_edges().begins_with("#")))
		return not file in adapters and ("addons/botcrowd/" in code or RegEx.create_from_string("\\bBotcrowd[A-Z]\\w*").search(code) != null or ids.any(func(id: String) -> bool: return id != "" and id in code)))

func _empty(folder: String) -> void:
	var dir := DirAccess.open(game.path_join(folder))
	if dir == null:
		return
	dir.include_hidden = true
	if folder != "addons":
		for sub in dir.get_directories():
			if not dir.is_link(sub):
				_empty(folder.path_join(sub))
	if dir.get_files().is_empty() and dir.get_directories().is_empty():
		DirAccess.remove_absolute(game.path_join(folder))

## The list of panels without ours, and nothing else that may mention it. The whole part goes if nothing else was in it.
static func _without_panel(settings: String) -> String:
	var part := RegEx.create_from_string("(?s)(?:^|\\n)\\[editor_plugins\\].*?(?=\\n\\[|$)").search(settings)
	if part == null or not PANEL in part.get_string():
		return settings
	var list := part.get_string()
	for piece: String in [", " + PANEL, PANEL + ", ", PANEL]:
		if piece in list:
			list = list.replace(piece, "")
			break
	list = RegEx.create_from_string("\\[editor_plugins\\]\\s*enabled=PackedStringArray\\(\\)\\s*").sub(list, "")
	return settings.substr(0, part.get_start()) + list + settings.substr(part.get_end())
