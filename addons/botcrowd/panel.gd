@tool
extends VBoxContainer
## The panel of plugin.gd. Each test runs in a process of its own: the editor stays free, and a game that crashes takes nothing with it.

const ADAPTER := "res://botcrowd_adapter.gd"
const OUT := "res://botcrowd_out"
## name: [script, options, the report it writes, what it does]
const TESTS := {
	"Simulated players": ["run.gd", [], "report.html", "Bots of different skill play every level. Shows where they lose and why."],
	"Check the adapter": ["check_adapter.gd", [], "", "Tries botcrowd_adapter.gd and says what is wrong with it."],
	"Restarts, calls, broken saves": ["survive.gd", [], "", "Plays at random, starts the game again and again, and damages its save."],
	"Phone and tablet sizes": ["screens.gd", ["pictures=no"], "", "Measures buttons and text on five screen sizes."],
	"30 days of an idle game": ["idle.gd", [], "idle/idle.md", "For idle games: when does nothing new come any more?"],
}
var choice := OptionButton.new()
var start_ := Button.new()
var stop_ := Button.new()
var open_ := Button.new()
var copy := OptionButton.new()
var bar := ProgressBar.new()
var line := Label.new()
var says := RichTextLabel.new()
var pid := -1
var born := 0.0           # when pid was started, in seconds since 1970
var test := ""             # what runs now, or ran last
var state := "idle"        # "idle", "running", "stopping", "done", "failed" or "stopped"
var report := ""           # of this run, never of an older one
var since := 0
var looked := 0
var log_ := ""
var after := []             # what to start when the adapter has passed its check: [name, options]

func _init() -> void:
	name = "Botcrowd"
	custom_minimum_size.y = 220
	var row := HBoxContainer.new()
	for t: String in TESTS:
		choice.add_item(t)
		choice.set_item_tooltip(choice.item_count - 1, TESTS[t][3])
	start_.text = "Start"
	stop_.text = "Stop"
	open_.text = "Open report"
	copy.add_item("No adapter yet: start from...")
	for t: String in ["match3", "platform", "idle"]:
		copy.add_item("the %s template" % t)
	bar.custom_minimum_size.x = 180
	bar.size_flags_vertical = SIZE_SHRINK_CENTER
	for c: Control in [choice, start_, stop_, open_, bar, line, copy]:
		row.add_child(c)
	add_child(row)
	says.size_flags_vertical = SIZE_EXPAND_FILL
	says.selection_enabled = true
	says.text = "Choose a test and press Start. The game is played in the background, without a window, with a save of its own."
	add_child(says)
	start_.pressed.connect(func() -> void: start(choice.get_item_text(choice.selected)))
	stop_.pressed.connect(stop)
	open_.pressed.connect(func() -> void: OS.shell_open(report))
	copy.item_selected.connect(_copy)
	_show()

func _show() -> void:
	var busy := state in ["running", "stopping"]
	start_.disabled = busy
	choice.disabled = busy
	stop_.disabled = state != "running"
	open_.disabled = report == ""
	bar.visible = busy
	copy.visible = not FileAccess.file_exists(ADAPTER)

## "" or the reason why it did not start.
func start(name_: String, options: Array = [], checked := false) -> String:
	if state in ["running", "stopping"]:
		return "a test is running"
	report = ""      # also if it does not start: the old one is not the answer to this press
	var needs: bool = TESTS[name_][0] in ["run.gd", "check_adapter.gd", "idle.gd"]
	if needs and not FileAccess.file_exists(ADAPTER) and not options.any(func(x: String) -> bool: return x.begins_with("adapter=")):
		says.text = "This test needs %s: a script that tells the bots how your game is played. Choose a template on the right, or ask Claude: \"Playtest my game with botcrowd\"." % ADAPTER
		_show()
		return "no adapter"
	if TESTS[name_][0] == "run.gd":      # an idle game has days, not levels
		var file := ADAPTER
		for x: String in options:
			if x.begins_with("adapter="):
				file = x.trim_prefix("adapter=")
		if FileAccess.file_exists(file) and "extends BotcrowdIdleAdapter" in FileAccess.get_file_as_string(file):
			name_ = "30 days of an idle game"
	var dir := ProjectSettings.globalize_path(OUT)
	DirAccess.make_dir_recursive_absolute(dir)
	var hide := FileAccess.open(dir.path_join(".gdignore"), FileAccess.WRITE)
	hide.close()
	log_ = dir.path_join("panel.txt")
	# A report of an earlier run must not pass for the result of this one.
	for old: String in [log_, dir.path_join("progress.txt"), dir.path_join(TESTS[name_][2]) if TESTS[name_][2] else ""]:
		if old and FileAccess.file_exists(old) and DirAccess.remove_absolute(old) != OK:
			says.text = "%s is open in another program. Close it there, then start again." % old
			_show()
			return "an old file is in the way"
	# Bots with a broken adapter give a report that looks real. So the adapter is tried first.
	after = []
	if TESTS[name_][0] in ["run.gd", "idle.gd"] and not checked:
		after = [name_, options]
		options = options.filter(func(x: String) -> bool: return x.begins_with("adapter="))
	test = "Check the adapter" if after else name_
	report = ""
	says.text = TESTS[test][3]
	born = Time.get_unix_time_from_system()
	pid = OS.create_process(OS.get_executable_path(), ["--headless", "--log-file", log_, "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/" + TESTS[test][0], "--", "import=no"] + TESTS[test][1] + options)
	state = "running" if pid > 0 else "failed"
	since = Time.get_ticks_msec()
	bar.value = 0
	line.text = "starts..."
	_show()
	return "" if pid > 0 else "Godot could not be started"

## Ends the test with all games that it has started.
func stop() -> void:
	if state != "running":
		return
	after = []
	end_all(pid, born)
	state = "stopping"
	since = Time.get_ticks_msec()
	line.text = "stops..."
	_show()

## The first one goes first, so that it cannot start another game while the others are being ended.
## Windows remembers who started a process after the starter is gone. Elsewhere that is lost, so there each one is halted, asked for its children, and ended last.
static func end_all(first: int, born_: float) -> void:
	if OS.get_name() == "Windows":
		OS.kill(first)
		var gone := [first]
		for again in 5:
			var more := family(first, born_).filter(func(p: int) -> bool: return not p in gone)
			if more.is_empty():
				return
			for p: int in more:
				OS.kill(p)
			gone += more
		return
	for p: int in family(first, born_, true):
		OS.kill(p)

## This process and all that came from it, the youngest first. born_: when it was started.
## Windows gives the number of a process that has ended to a new one. The desktop itself (explorer.exe) was started by a process that is long
## gone: if our game got its number, the desktop would look like a child of ours and would be ended. So nothing older than born_ is ours.
static func family(first: int, born_: float, halt := false) -> Array:
	var out := [first]
	var said := []
	if OS.get_name() == "Windows":
		OS.execute("powershell.exe", ["-NoProfile", "-Command", "Get-CimInstance Win32_Process -OperationTimeoutSec 5 -Property ProcessId,ParentProcessId,CreationDate | Where-Object { $_.CreationDate } | ForEach-Object { [string]$_.ParentProcessId + ' ' + $_.ProcessId + ' ' + [long](($_.CreationDate.ToUniversalTime().Ticks - 621355968000000000) / 10000) }"], said)
	var pairs := younger(str(said[0]), born_) if said else PackedStringArray()
	var i := 0
	while i < out.size():
		if OS.get_name() != "Windows":
			if halt:
				OS.execute("kill", ["-STOP", str(out[i])])
			said = []
			OS.execute("pgrep", ["-P", str(out[i])], said)
			pairs = PackedStringArray(Array(str(said[0]).split("\n", false)).map(func(p: String) -> String: return "%d %s" % [out[i], p]))
		for p in pairs:
			if int(p.get_slice(" ", 0)) == out[i] and int(p.get_slice(" ", 1)) > 0 and not int(p.get_slice(" ", 1)) in out:
				out.append(int(p.get_slice(" ", 1)))
		i += 1
	out.reverse()
	return out

## Of lines with "parent child milliseconds since 1970", those that were started after born_.
static func younger(text: String, born_: float) -> PackedStringArray:
	return PackedStringArray(Array(text.replace("\r", "").split("\n", false)).filter(func(l: String) -> bool: return l.get_slice_count(" ") == 3 and float(l.get_slice(" ", 2)) >= born_ * 1000.0 - 50.0))

func _process(_delta: float) -> void:
	if not state in ["running", "stopping"] or Time.get_ticks_msec() - looked < 300:
		return
	looked = Time.get_ticks_msec()
	if OS.is_process_running(pid):
		if state == "stopping" and Time.get_ticks_msec() - since > 2000:
			end_all(pid, born)
		_progress()
		return
	var text := FileAccess.get_file_as_string(log_) if FileAccess.file_exists(log_) else ""
	var path := ProjectSettings.globalize_path(OUT).path_join(TESTS[test][2])
	if state == "stopping":
		state = "stopped"
		line.text = "stopped"
	else:
		if TESTS[test][2] and FileAccess.file_exists(path):
			report = path
		state = "done" if OS.get_process_exit_code(pid) == 0 else "failed"
		line.text = "done after %d s" % ((Time.get_ticks_msec() - since) / 1000) if state == "done" else "found problems, or did not get to the end"
		if state == "done" and after:
			var next := after
			start(next[0], next[1], true)
			return
		if after:
			line.text = "The adapter has to be repaired first"
	says.text = _short(text)
	if report.ends_with("report.html"):
		var summary := FileAccess.get_file_as_string(report.get_base_dir().path_join("summary.md"))
		says.text = summary.get_slice("## Hardest", 0).strip_edges()
	pid = -1
	_show()

## How many rounds there will be nobody knows, since a level can be lost and tried again. So the bar counts how many of
## "this player on this level" are through.
func _progress() -> void:
	var seconds := (Time.get_ticks_msec() - since) / 1000
	if TESTS[test][0] != "run.gd" or state == "stopping":
		line.text = "%d s" % seconds if state == "running" else "stops..."
		bar.indeterminate = true
		return
	var dir := ProjectSettings.globalize_path(OUT)
	var file := dir.path_join("progress.txt")
	var part := FileAccess.get_file_as_string(file).split(" ") if FileAccess.file_exists(file) else PackedStringArray()
	bar.indeterminate = part.size() != 2 or int(part[1]) == 0
	if not bar.indeterminate:
		bar.value = 100.0 * int(part[0]) / int(part[1])
		line.text = "%d s" % seconds

func _short(text: String) -> String:
	var lines: Array = Array(text.replace("\r", "").split("\n")).filter(func(l: String) -> bool: return l != "" and not l.begins_with("Godot Engine") and not l.begins_with("   at:"))
	return "\n".join(lines.slice(-60))

func _copy(i: int) -> void:
	if i == 0 or FileAccess.file_exists(ADAPTER):
		return
	var t: String = ["match3", "platform", "idle"][i - 1]
	DirAccess.copy_absolute(ProjectSettings.globalize_path("res://addons/botcrowd/templates/%s/adapter.gd" % t), ProjectSettings.globalize_path(ADAPTER))
	says.text = "%s is there. Open it, change every line marked with \"YOURS\", then start \"Check the adapter\"." % ADAPTER
	EditorInterface.get_resource_filesystem().scan()
	_show()
