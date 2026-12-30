class_name SaveFile
extends RefCounted
## A save that survives a crash in the middle of writing, a damaged file and an update of the game.
##
##   var save := SaveFile.new("user://save.json", 2, {"coins": 0, "levels": [], "sound": true})
##   save.steps[1] = func(old: Dictionary) -> void: old["coins"] = old.get("gold", 0)   # from version 1 to 2
##   save.read()
##   save.data.coins += 5
##   save.write()
##
## Write after everything the player would hate to lose, and when the game goes to the background. Not in every frame.
## It is plain text: a player can change it. That matters only if scores are compared online, and then a server has to decide.

enum Found { NEW, GOOD, BACKUP, DAMAGED, NEWER }

var path := ""
var version := 1
var defaults := {}
var steps := {}            # old version: what to change so that it becomes the next one
var data := {}
var found := Found.NEW     # what read() met. Tell the player about DAMAGED and NEWER

func _init(path_: String, version_: int, defaults_: Dictionary) -> void:
	path = path_
	version = version_
	defaults = defaults_
	data = defaults.duplicate(true)

func read() -> Found:
	data = defaults.duplicate(true)
	var any := false
	for file: String in [path, path + ".bak"]:
		if not FileAccess.file_exists(file):
			continue
		any = true
		var old: Variant = _parse(file)
		if old == null:
			continue
		if int(old.version) > version:   # the player went back to an older game. Do not touch the newer save
			found = Found.NEWER
			return found
		for v in range(int(old.version), version):
			if steps.has(v):
				steps[v].call(old.data)
		_take(data, old.data)
		found = Found.GOOD if file == path else Found.BACKUP
		return found
	found = Found.DAMAGED if any else Found.NEW
	if found == Found.DAMAGED:   # keep it, perhaps it can be repaired
		DirAccess.rename_absolute(path, path + ".damaged")
	return found

func write() -> Error:
	if found == Found.NEWER:
		return ERR_UNAVAILABLE
	var text := JSON.stringify(data)
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"version": version, "check": text.md5_text(), "data": text}))
	var error := file.get_error()
	file.close()
	if error != OK or _parse(path + ".new") == null:   # a full phone writes half a file without complaining
		return error if error != OK else ERR_FILE_CANT_WRITE
	if _parse(path) != null:   # never replace a good backup by a damaged save
		DirAccess.rename_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(path + ".new", path)

func _parse(file: String) -> Variant:
	if not FileAccess.file_exists(file):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file)) != OK or not json.data is Dictionary:
		return null
	var whole: Dictionary = json.data
	if not whole.get("data") is String or whole.get("check") != whole.data.md5_text() or json.parse(whole.data) != OK or not json.data is Dictionary:
		return null
	return {"version": whole.get("version", 1), "data": json.data}

## Takes over what fits. A missing value, or one of another kind, keeps its default. JSON knows only one kind of number.
func _take(into: Dictionary, from: Dictionary) -> void:
	for key: Variant in from:
		if not into.has(key):
			into[key] = from[key]
		elif into[key] is Dictionary and from[key] is Dictionary:
			_take(into[key], from[key])
		elif into[key] is int and from[key] is float:
			into[key] = int(from[key])
		elif typeof(into[key]) == typeof(from[key]):
			into[key] = from[key]
