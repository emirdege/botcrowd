extends SceneTree
## Does dodge.gd see attacks nobody slow gets away from, and keep quiet about a fair one?
## godot --headless --path . --script res://example/dodge/check.gd

## fault: [ends with, what it says]
const CASES := {
	"": [0, "it follows the player until 0.50 s, the last moment to run is 1.10 s"],
	"late": [1, "who waits until it stops following has only 0.00 s left"],
	"short": [1, "who starts to run later than 0.17 s is hit"],
	"wide": [1, "nobody gets away"],
	"trap": [1, "PROBLEM stomp, trap"],
	"misses": [2, "NOT MEASURED stomp, open"],
}

func _initialize() -> void:
	var wrong := 0
	for fault: String in CASES:
		var said := []
		var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/dodge.gd", "--", "adapter=res://example/dodge/arena.gd", "fault=" + fault], said, true)
		var right: bool = code == CASES[fault][0] and CASES[fault][1] in said[0] and not "SCRIPT ERROR" in said[0]
		wrong += int(not right)
		print("%s %s: ended with %d" % ["ok    " if right else "WRONG ", fault if fault else "fair", code])
		if not right:
			print(said[0])
	print("BOTCROWD %d attacks, %d wrong" % [CASES.size(), wrong])
	quit(1 if wrong else 0)
