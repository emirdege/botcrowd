extends SceneTree
## Leave it on overnight, read one page in the morning. Runs all the tests, then goes on with other random players.
## godot --headless --path GAME --script res://addons/botcrowd/night.gd -- hours=8 go="Play>Pause"
##   hours=8      stop after this long
##   calm=60      or stop earlier, when so many rounds in a row found nothing new
##   go= scene=   which screens to look at, as for screens.gd
##   window=no    open no window at all. Otherwise it opens outside the visible screen, for the pictures
##   links=ok     go on although the game opens web pages
##   out=         folder for the results (default: botcrowd_out in the project)
## One game runs at a time, or half of the CPU cores if there is a botcrowd_adapter.gd. The page night.md is written
## again after every step, so it is there even if the computer is switched off. It uses saves of its own.

const Alone := preload("alone.gd")
const HERE := "res://addons/botcrowd/"
var o := {"hours": "8", "calm": "60", "go": "", "scene": "", "window": "yes", "links": "", "out": "res://botcrowd_out"}
var out := ""
var began := Time.get_ticks_msec()
var steps: Array[String] = []
var found := {}     # problem without its numbers: {text, part, times, seeds}
var started_on := Time.get_date_string_from_system()
var rounds := 0
var state := "still running"

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2 and o.has(kv[0]):
			o[kv[0]] = kv[1]
		else:
			printerr("BOTCROWD unknown option ", arg)
	quit(_night())

func _night() -> int:
	out = Alone.folder(o.out)
	var links := PackedStringArray(["links=ok"] if o.links == "ok" else [])
	if o.links != "ok" and Alone.code().values().any(func(text: String) -> bool: return "shell_open" in text):
		print("BOTCROWD stopped before the start: the game can open web pages, and a random player may press that button all night. Skip it when OS.has_environment(\"BOTCROWD\"), or pass links=ok")
		return 1
	print("BOTCROWD night: up to %s hours. The page is %s" % [o.hours, out.path_join("night.md")])
	_step("Settings for the stores", "release.gd", [])
	var screens := PackedStringArray()
	for key: String in ["go", "scene"]:
		if o[key] != "":
			screens.append(key + "=" + o[key])
	if o.window == "no":
		screens.append("pictures=no")
	_step("Every screen, with texts 40% longer", "screens.gd", screens + PackedStringArray(["longer=1.4"]))
	_step("Every screen", "screens.gd", screens)
	_step("Speed", "speed.gd", links + PackedStringArray(["window=no"] if o.window == "no" else []))
	if FileAccess.file_exists("res://botcrowd_adapter.gd"):
		_step("The crowd of simulated players", "run.gd", ["n=20", "minutes=%d" % clampi(int(float(o.hours) * 15), 5, 60)])
	var calm := 0
	while _hours() < float(o.hours) and calm < int(o.calm):
		rounds += 1
		var before := found.size()
		# Short rounds find what goes wrong at the start, long ones what grows slowly.
		var args := PackedStringArray(["seed=%d" % rounds, "seconds=%d" % [120, 300, 900][rounds % 3]]) + links
		if o.scene != "" and not "," in o.scene:
			args.append("scene=" + o.scene)
		_collect(_tool("survive.gd", args), rounds)
		calm = 0 if found.size() > before else calm + 1
		_write()
		if rounds % 10 == 0:
			print("BOTCROWD %d rounds, %.1f hours, %d different problems in random play" % [rounds, _hours(), found.size()])
	state = "stopped early, because %d rounds in a row found nothing new" % calm if calm >= int(o.calm) else "finished"
	_write()
	print("BOTCROWD night: %s after %.1f hours and %d rounds. %d different problems in random play. Screens, settings and speed are on the page too. Read %s" % [state, _hours(), rounds, found.size(), out.path_join("night.md")])
	return 1 if not found.is_empty() else 0

func _hours() -> float:
	return (Time.get_ticks_msec() - began) / 3600000.0

func _tool(name_: String, args: PackedStringArray) -> String:
	var result := Alone.run(HERE + name_, out.path_join("night_step.log"), args, ["--headless"], 3600.0)
	return result[1] + ("\nBOTCROWD   PROBLEM %s did not answer for an hour and was stopped" % name_ if result[0] == Alone.HANG else "")

func _step(title: String, name_: String, args: PackedStringArray) -> void:
	print("BOTCROWD ", title)
	var lines := PackedStringArray()
	for line in _tool(name_, args).split("\n"):
		if line.begins_with("BOTCROWD ") or line.begins_with("SCRIPT ERROR") or line.begins_with("REPORT"):
			lines.append(line.trim_prefix("BOTCROWD ").strip_edges(false))
	steps.append("## %s\n\n```\n%s\n```\n" % [title, "\n".join(lines)])
	if name_ == "screens.gd" and "longer=1.4" in args and FileAccess.file_exists(out.path_join("screens.png")):
		DirAccess.rename_absolute(out.path_join("screens.png"), out.path_join("screens_longer.png"))   # the next step makes a new one
	_write()

func _collect(text: String, seed_: int) -> void:
	var part := ""
	var numbers := RegEx.create_from_string("\\d+(\\.\\d+)?")
	for line in text.split("\n"):
		if line.begins_with("BOTCROWD   PROBLEM "):
			var what := line.trim_prefix("BOTCROWD   PROBLEM ").strip_edges()
			if what.ends_with(" times)"):
				what = what.left(what.rfind("(")).strip_edges()
			# The line of a script says where it is. Other numbers change from round to round.
			var key := what.get_slice(" ", 0) + numbers.sub(what, "#", true) if what.begins_with("res://") else numbers.sub(what, "#", true)
			var one: Dictionary = found.get_or_add(key, {"text": what, "parts": {}, "seeds": []})
			one.parts[part] = true
			if not seed_ in one.seeds:
				one.seeds.append(seed_)
		elif line.begins_with("BOTCROWD PROBLEM  "):
			part = line.trim_prefix("BOTCROWD PROBLEM  ").strip_edges().lstrip("0123456789 ").trim_prefix("seconds of ")
		elif line.begins_with("BOTCROWD CRASH"):
			var what := "the game ended by itself during: " + line.trim_prefix("BOTCROWD CRASH").strip_edges().get_slice(": the game", 0)
			var one: Dictionary = found.get_or_add(numbers.sub(what, "#", true), {"text": what, "parts": {"crash": true}, "seeds": []})
			one.seeds.append(seed_)

func _write() -> void:
	var text := "# The night of %s\n\n%s. %d rounds of random play in %.1f hours, Godot %s on %s.\n\n" % [started_on, state.capitalize() if state != "" else "", rounds, _hours(), Engine.get_version_info().string, OS.get_name()]
	text += "## Problems in random play\n\n"
	if found.is_empty():
		text += "None in these rounds. That does not prove that there are none.\n\n"
	else:
		text += "| Seen in | Problem | Where | Play it again |\n|---|---|---|---|\n"
		var all: Array = found.values()
		all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.seeds.size() > b.seeds.size())
		for one: Dictionary in all:
			text += "| %d of %d | %s | %s | `survive.gd -- seed=%d seconds=%d` |\n" % [one.seeds.size(), rounds, one.text.replace("|", "/"), ", ".join(one.parts.keys()), one.seeds[0], [120, 300, 900][one.seeds[0] % 3]]
		text += "\n"
	text += "\n".join(steps)
	var file := FileAccess.open(out.path_join("night.md"), FileAccess.WRITE)
	file.store_string(text)
	file.close()
