class_name SaveFile
extends RefCounted
## A save that survives a crash in the middle of writing, a damaged file and an update of the game.
##
##   var save := SaveFile.new("user://save.json", 2, {"coins": 0, "levels": [], "sound": true})
##   save.steps[1] = func(old: Dictionary) -> void: old["coins"] = old.get("gold", 0)   # from version 1 to 2
##   save.read()                      # always first. Look at save.found, see below
##   save.data.coins += 5
##   if save.write() != OK: ...       # nothing was lost on disk, but the new coins are not safe yet
##
## - Write after everything the player would hate to lose, and when the game goes to the background. If something changes
##   with every tap, note that it changed and write every two seconds. Not in every frame.
## - New values only need a default. Raise the version when old values change their name or meaning, and add the step.
##   A step that cannot go on returns false. Then, or without the step, the old file stays as it is.
## - After a purchase use write(true): the backup gets it too. Finish the order with the store only when that said OK.
## - All kinds of values that Godot can store are kept as they are, except objects.
##
## The game is out already and saves in its own way? Players must keep everything:
## - a plain JSON file at the same path is read by itself, as version 0. steps[0] changes it. A copy stays as save.json.old.
##   Plain JSON knows only one kind of number, so turn whole numbers inside of lists back with int() in steps[0].
## - anything else: say how to read it. It is asked only when there is no good save of the new kind
##       save.before = func() -> Dictionary:
##           var c := ConfigFile.new()
##           return {"coins": c.get_value("player", "coins", 0)} if c.load("user://player.cfg") == OK else {}
## Try it with a file that the old version of the game really wrote.
##
## What it cannot do: a phone may keep the last write in its memory for a moment, so a sudden power cut can still cost the
## last seconds. The file is lost when the game is removed. And a player can change it, so what is worth money belongs
## on a server or has to be asked from the store again.

## What read() met. With NEWER, LOCKED and STUCK write() refuses, so that a good file is never replaced by an empty game:
## say so instead of starting from zero. After DAMAGED the game starts new, and the damaged files stay beside it.
enum Found { NEW, GOOD, BACKUP, OLD, DAMAGED, NEWER, LOCKED, STUCK }
const ENDS := ["", ".new", ".bak"]

var path := ""
var version := 1
var defaults := {}
var steps := {}            # old version: what to change so that it becomes the next one
var before := Callable()   # reads the save of a game that did not use this file yet
var data := {}
var found := Found.NEW
var odd: Array[String] = []   # values that had another kind than their default, and were not taken over
var number := 0            # counts the writes, so that the newest file is known
var _was_read := false

func _init(path_: String, version_: int, defaults_: Dictionary) -> void:
	path = path_
	version = version_
	defaults = defaults_
	data = defaults.duplicate(true)

func read() -> Found:
	_was_read = true
	data = defaults.duplicate(true)
	odd = []
	number = 0
	found = _read()
	return found

func _read() -> Found:
	var good: Array[Dictionary] = []
	var damaged: Array[String] = []
	for i in ENDS.size():
		if FileAccess.file_exists(path + ENDS[i]):
			var one := _open(path + ENDS[i])
			if one.has("locked"):
				return Found.LOCKED
			if one.is_empty():
				damaged.append(ENDS[i])
				continue
			if one.version > version:   # the player went back to an older game
				return Found.NEWER
			one.end = ENDS[i]
			one.order = one.number * 3 - i
			number = maxi(number, one.number)
			good.append(one)
	good.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.order > b.order)
	var best := {}
	for one in good:
		if not _step(one):
			return Found.STUCK
		one.odd = [] as Array[String]
		one.made = defaults.duplicate(true)
		_take(one.made, one.data, one.odd)
		if best.is_empty() or best.odd.size() > one.odd.size():
			best = one
	if best.is_empty():
		var kept: Variant = before.call() if before.is_valid() else {}
		if not kept is Dictionary or kept.is_empty():
			if damaged.is_empty() or damaged == [".new"]:   # the very first write was cut off
				return Found.NEW
			_put_away(damaged)
			return Found.DAMAGED
		_put_away(damaged)
		_take(data, kept, odd)
		return Found.OLD
	_put_away(damaged)
	data = best.made
	odd = best.odd
	if not odd.is_empty():
		push_warning("Save: another kind of value than the default in ", ", ".join(odd))
	if best.end == ".new":     # the game was closed between two steps of a write. Do the rest
		_move_up()
	if best.version == 0:
		if best.end == "" and not FileAccess.file_exists(path + ".old"):
			DirAccess.copy_absolute(path, path + ".old")
		return Found.OLD
	return Found.BACKUP if best.end == ".bak" else Found.GOOD

## `both` puts the same state into the backup as well.
func write(both := false) -> Error:
	if not _was_read:
		push_error("Save: call read() before write(), or an existing save would be lost")
		return ERR_UNCONFIGURED
	if found in [Found.NEWER, Found.LOCKED, Found.STUCK]:
		return ERR_UNAVAILABLE
	for end: String in ENDS:   # did somebody else write in the meantime?
		if FileAccess.file_exists(path + end):
			var there := _open(path + end)
			if there.get("version", 0) > version or there.get("number", 0) > number:
				push_error("Save: there is a newer save on disk. Use one SaveFile for each path")
				return ERR_ALREADY_IN_USE
	var text := JSON.stringify({"version": version, "number": number + 1, "data": JSON.from_native(data)})
	var file := FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"check": text.md5_text(), "botcrowd_save": text}))
	var error := file.get_error()
	file.close()
	if error != OK or _open(path + ".new").get("number", 0) != number + 1:   # read it back: the phone may be full
		return error if error != OK else ERR_FILE_CANT_WRITE
	number += 1                # from here on read() finds the new state, whatever happens
	error = _move_up()
	if error == OK and (both or not FileAccess.file_exists(path + ".bak")):
		error = DirAccess.copy_absolute(path, path + ".bak")
	return error

func _move_up() -> Error:
	if FileAccess.file_exists(path) and not _open(path).is_empty():   # a damaged file never replaces the backup
		var error := DirAccess.rename_absolute(path, path + ".bak")
		if error != OK:
			return error
	return DirAccess.rename_absolute(path + ".new", path)

func _put_away(damaged: Array[String]) -> void:
	for end in damaged:
		if end != ".new":
			DirAccess.rename_absolute(path + end, "%s%s.damaged-%d" % [path, end, Time.get_unix_time_from_system()])

## Empty: damaged. "locked": it is there but cannot be read now, which is not the same.
func _open(file: String) -> Dictionary:
	var f := FileAccess.open(file, FileAccess.READ)
	if f == null:
		return {"locked": true}
	var whole: Variant = _parse(f.get_as_text())
	if not whole is Dictionary or whole.is_empty():
		return {}
	if not whole.has("check") and not whole.has("botcrowd_save"):   # plain JSON from before
		return {"version": 0, "number": 0, "data": whole}
	var text: Variant = whole.get("botcrowd_save")
	if not text is String or whole.get("check") != text.md5_text():
		return {}
	var inside: Variant = _parse(text)
	if not inside is Dictionary or not inside.get("version") is float or not inside.get("number") is float or inside.version < 1:
		return {}
	var kept: Variant = JSON.to_native(inside.get("data"))
	return {"version": int(inside.version), "number": int(inside.number), "data": kept} if kept is Dictionary else {}

func _parse(text: String) -> Variant:
	var json := JSON.new()   # unlike JSON.parse_string(), it does not print an error
	return json.data if json.parse(text) == OK else null

func _step(one: Dictionary) -> bool:
	for v in range(one.version, version):
		if steps.has(v):
			var answer: Variant = steps[v].call(one.data)
			if answer is bool and not answer:
				return false
		elif v > 0:
			push_error("Save: steps[%d] is missing, from version %d to %d" % [v, v, v + 1])
			return false
	return true

## Takes over what fits. A missing value, or one of another kind, keeps its default.
func _take(into: Dictionary, from: Dictionary, wrong: Array[String]) -> void:
	for key: Variant in from:
		if not into.has(key) or into[key] == null or typeof(into[key]) == typeof(from[key]) and not into[key] is Dictionary:
			into[key] = from[key]
		elif into[key] is Dictionary and from[key] is Dictionary:
			_take(into[key], from[key], wrong)
		elif into[key] is int and from[key] is float:
			into[key] = int(from[key])
		elif into[key] is float and from[key] is int:
			into[key] = float(from[key])
		else:
			wrong.append(str(key))
