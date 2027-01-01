extends SceneTree
## One command for everything: starts the workers, waits, writes the report.
## godot --headless --path GAME --script res://addons/botcrowd/run.gd -- adapter=res://botcrowd_adapter.gd
##   n=8         players per personality and level
##   losses=8    attempts before a player gives up on a level
##   workers=    games running at once (default: half of the CPU cores)
##   from= to=   only these levels (first level is 0, "to" is not included)
##   minutes=20  stop everything after this long and report what is there
##   mode=journey  new players start at the first level and play on until they leave.
##                 If the game sells something, there are n players for every pair of personality and spending type
##   spenders=free,ads,small,big   spending types for mode=journey
##   personas=novice,impatient,expert   seed=1
##   shaky=yes   also players with very unsteady hands, who find levels that are far too easy (real-time games). With climb=no they
##               play anyway. shaky=no leaves them out, and those who measure as well unless climb=yes says otherwise
##   climb=no    leave out those who measure how unsteady or late a player may be on each level (real-time games). Faster, but a
##               sudden jump then stays hidden if the adapter keeps a wide distance from danger
##   climbers=0  let all who measure play every level. Otherwise two of each kind start, and the rest only play
##               levels where those see a difference
##   turn=gap:4:120   a value from the adapter's knobs() for this run only: name:level:value, the first level is 0. See try.gd
##   choose=hero:archer   everybody takes this option from the adapter's choices(). See choice.gd
##   set=reaction:0.2,error:0.1    these values for every personality
##   scale=error:1.4               every personality's own value times this
##   stuck=20    simulated seconds without progress before a player counts as stuck (real-time games)
##   before=     results of an earlier run, to see what a change did: before=res://botcrowd_out out=res://botcrowd_out/after
##   lang=tr     the language of report.html: a file in addons/botcrowd/words, or lang=res://my_words.json. Default: English
##   out=        folder for the results (default: botcrowd_out in the project)

const Advice := preload("advice.gd")
const Personas := preload("personas.gd")   # by path, so that it also works before the first import

func _initialize() -> void:
	quit(_run())

var _started := Time.get_ticks_msec()      # both rounds together may take minutes=

## Options that are not ours belong to the adapter. Whoever repeats a run needs them too.
func _own(o: Dictionary) -> String:
	var out := ""
	for k: String in o:
		if not k in ["adapter", "n", "losses", "out", "minutes", "workers", "from", "to", "mode", "spenders", "personas", "seed", "set", "scale", "stuck", "before", "import", "shaky", "climb", "climbers", "turn", "choose", "lang"] and o[k] != "":
			out += " %s=%s" % [k, o[k]]
	return out

func _run() -> int:
	var o := {"adapter": "res://botcrowd_adapter.gd", "n": "8", "losses": "8", "out": "res://botcrowd_out", "minutes": "20", "workers": str(maxi(1, OS.get_processor_count() / 2))}
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	if not FileAccess.file_exists(o.adapter) and not "adapter=" in " ".join(OS.get_cmdline_user_args()):
		o.adapter = "res://example/botcrowd_adapter.gd"   # this repo itself, straight after cloning
	if not FileAccess.file_exists(o.adapter):
		printerr("BOTCROWD no adapter found. Write res://botcrowd_adapter.gd or pass adapter=res://your_adapter.gd")
		return 1
	var out := ProjectSettings.globalize_path(o.out)
	DirAccess.make_dir_recursive_absolute(out)
	FileAccess.open(out.path_join(".gdignore"), FileAccess.WRITE).close()
	for old in DirAccess.get_files_at(out):   # only files this script writes
		if old.begins_with("worker_") and old.get_extension() in ["jsonl", "log", "count"] or old in ["knobs.json", "choices.json"]:
			DirAccess.remove_absolute(out.path_join(old))
	var project := ProjectSettings.globalize_path("res://")
	# Saves of the games being tested go to a folder of their own, never to the player's.
	OS.set_environment("BOTCROWD", "1")
	var realtime := preload("alone.gd").realtime(o.adapter)
	if realtime and o.get("mode", "sweep") == "sweep" and not o.has("personas"):
		o.personas = "novice,impatient,expert"
		var climb: bool = o.get("climb", "no" if o.get("shaky", "") == "no" else "yes") != "no"      # with shaky=no alone only people play
		if o.get("shaky", "yes" if not climb else "no") != "no":
			o.personas += ",shaky"
		if climb:
			o.personas += "," + ",".join(Personas.CLIMBERS.keys())
			if not o.has("climbers"):
				o.climbers = str(Advice.FEW)
	var personas: Dictionary = Personas.REALTIME if realtime else Personas.ALL
	var wrong := Personas.wrong_option(personas, o.get("set", ""))
	if wrong == "":
		wrong = Personas.wrong_option(personas, o.get("scale", ""))
	if wrong == "" and o.get("import", "") != "no":   # calibrate.gd starts this many times and imports once
		wrong = preload("alone.gd").import(project)
	if wrong != "":
		printerr("BOTCROWD ", wrong)
		return 1
	# The project names the version it was made with; another one may rewrite files or behave differently.
	var here := "%d.%d" % [Engine.get_version_info().major, Engine.get_version_info().minor]
	for feature: String in ProjectSettings.get_setting("application/config/features", PackedStringArray()):
		if feature.is_valid_float() and feature != here:
			print("BOTCROWD note: this project was made with Godot %s and you are running %s" % [feature, here])
	var count := maxi(1, int(o.workers))
	var t0 := Time.get_ticks_msec()
	var late := _play(o, out, realtime, 0, "")
	var all := count
	var sent := {}      # "hands 3": [the octave where they started, "a" or "b": who was there last]
	# The second round may itself raise a doubt, beside a level that only the first few have measured. Then another one measures that.
	# Every second climber goes first. The others follow only where the doubt is still there, so most of the time a healthy level is left
	# after three. This ends: the same climbers are never sent twice to the same level.
	while not late and int(o.get("climbers", "0")) > 0:
		var where := Advice.doubtful(preload("report.gd")._read(out))
		var go := {}
		for kind: String in where:
			for l: int in where[kind]:
				var key := "%s %d" % [kind, l]
				if not sent.has(key):
					sent[key] = [where[kind][l], "a"]
				elif sent[key][1] == "a":
					sent[key][1] = "b"
				else:
					continue
				go.get_or_add(kind, []).append("%d@%s@%s" % [l, sent[key][0], sent[key][1]])
		if go.is_empty():
			break
		late = _play(o, out, realtime, all, ",".join(go.keys().map(func(kind: String) -> String: return "%s:%s" % [kind, ":".join(go[kind])])))
		all += count
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	var unfinished := 0
	for w in all:
		if not "BOTCROWD attempts=" in FileAccess.get_file_as_string(out.path_join("worker_%d.log" % w)):
			unfinished += 1
	var written: String = preload("report.gd").write(out, {"minutes": secs / 60.0, "workers": count, "games": all, "mode": o.get("mode", "sweep"), "lang": o.get("lang", ""), "unfinished": unfinished, "before": ProjectSettings.globalize_path(o.get("before", "")) if o.get("before", "") != "" else "", "late": late, "adapter": o.adapter + _own(o)})
	if written == "":
		printerr("BOTCROWD no results. The first problems in ", out.path_join("worker_0.log"), ":")
		var shown := 0
		for line in FileAccess.get_file_as_string(out.path_join("worker_0.log")).split("\n"):
			if shown < 6 and ("ERROR" in line or "BOTCROWD no levels" in line or line.strip_edges().begins_with("at:")):
				printerr("  ", line.strip_edges())
				shown += 1
		if "\"Botcrowd" in FileAccess.get_file_as_string(out.path_join("worker_0.log")):
			printerr("BOTCROWD Godot does not know the new classes yet. Run this once, then try again: godot --headless --path . --import")
		return 1
	print(written)
	var rounds := 0
	for w in all:
		for m in RegEx.create_from_string("BOTCROWD attempts=(\\d+)").search_all(FileAccess.get_file_as_string(out.path_join("worker_%d.log" % w))):
			rounds += int(m.get_string(1))
	preload("alone.gd").played("run.gd", "the levels, %d rounds by simulated players, adapter %s%s" % [rounds, o.adapter, ", %d of %d workers did not finish" % [unfinished, all] if unfinished else ""])
	return 1 if unfinished else 0

## Starts the workers and waits for them. first: the number of the first one, more: only these climbers, see realtime.gd. True: out of time.
func _play(o: Dictionary, out: String, realtime: bool, first: int, more: String) -> bool:
	var pids: Array[int] = []
	var count := maxi(1, int(o.workers))
	for w in count:
		var data := out.path_join("userdata").path_join(str(w))
		var name_ := out.path_join("worker_%d" % (first + w))
		DirAccess.make_dir_recursive_absolute(data)
		for key: String in ["XDG_DATA_HOME", "APPDATA"] + (["HOME"] if OS.get_name() == "macOS" else []):
			OS.set_environment(key, data)
		var args: Array = ["--headless", "--log-file", name_ + ".log"]
		if realtime:
			args += ["--fixed-fps", "60"]
		args += ["--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/%s.gd" % ("realtime" if realtime else "runner"), "--"]
		for k: String in o:
			if not k in ["out", "workers", "minutes", "before", "import", "shaky", "climb", "lang"]:
				args.append("%s=%s" % [k, o[k]])
		args += ["worker=%d" % w, "workers=%d" % count, "more=" + more, "out=" + name_ + ".jsonl"]
		if OS.get_name() in ["Linux", "macOS"]:   # stay out of the way of other programs
			pids.append(OS.create_process("nice", ["-n", "10", OS.get_executable_path()] + args))
		else:
			pids.append(OS.create_process(OS.get_executable_path(), args))
	var late := false
	while pids.any(func(p: int) -> bool: return OS.is_process_running(p)):
		OS.delay_msec(50)
		var through := [0, 0]
		for w in count:
			var file := out.path_join("worker_%d.count" % (first + w))
			var part := FileAccess.get_file_as_string(file).split(" ") if FileAccess.file_exists(file) else PackedStringArray()
			if part.size() == 2:
				through[0] += int(part[0])
				through[1] += int(part[1])
		var tell := FileAccess.open(out.path_join("progress.txt"), FileAccess.WRITE)
		if tell:
			tell.store_string("%d %d" % through)
			tell.close()
		if Time.get_ticks_msec() - _started > float(o.minutes) * 60000.0:
			late = true
			for p in pids:
				if OS.is_process_running(p):
					OS.kill(p)
			break
	for w in count:
		if FileAccess.file_exists(out.path_join("worker_%d.count" % (first + w))):
			DirAccess.remove_absolute(out.path_join("worker_%d.count" % (first + w)))
	return late
