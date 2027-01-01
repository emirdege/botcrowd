extends SceneTree
## Does survive.gd say that a broken save costs all progress, and only then?
## godot --headless --path . --script res://example/save/check.gd
const Alone := preload("res://addons/botcrowd/alone.gd")
## "nowhere": a random player gets nowhere, and the tool has to say that it could not see it. Files whose damage costs the progress. "random" has another number at every start and no copy either.
const GONE := {"nowhere": [], "no_copy": ["save.json"], "copy": [], "none": [], "settings": ["save.json"], "random": ["save.json"]}

func _initialize() -> void:
	var out := Alone.folder("res://botcrowd_out/save_check")
	var pipes := {}
	for kind: String in GONE:
		pipes[kind] = OS.execute_with_pipe(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/survive.gd", "--", "scene=res://example/save/%s.tscn" % kind, "seconds=20", "restarts=4", "links=ok", "out=" + out.path_join(kind)])
	var wrong := 0
	for kind: String in GONE:
		var text := ""
		while OS.is_process_running(pipes[kind].pid) or pipes[kind].stdio.get_length() > 0:
			var line: String = pipes[kind].stdio.get_line()
			if line == "" and not OS.is_process_running(pipes[kind].pid):
				break
			text += line + "\n"
		var got := {}
		var file := ""
		for line in text.split("\n"):
			if " start with " in line:
				file = line.get_slice(" start with ", 1).get_slice(" ", 0)
			elif "WARNING the progress is gone" in line:
				got[file] = got.get(file, 0) + 1
		var told: bool = "made no progress" in text
		var right: bool = told == (kind == "nowhere") and got.keys() == GONE[kind] and got.values().all(func(n: int) -> bool: return n == 2) and OS.get_process_exit_code(pipes[kind].pid) == 0
		wrong += int(not right)
		print("%s  %s: warned about %s" % ["ok    " if right else "WRONG ", kind, got])
		if not right:
			print(text)
	print("BOTCROWD %d games, %d wrong" % [GONE.size(), wrong])
	quit(1 if wrong else 0)
