extends SceneTree
## The panel of the editor plugin without the editor: the same start(), stop() and _process() that its buttons use.
## godot --headless --path . --script res://example/plugin_check.gd
##   times=10   starts and stops in a row (default: 3)

const Panel_ := preload("res://addons/botcrowd/panel.gd")
const GAME := ["adapter=res://example/botcrowd_adapter.gd"]
var tried := 0
var bad := 0

func _process(_delta: float) -> bool:
	return false

func _initialize() -> void:
	var times := 3
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("times="):
			times = int(arg.trim_prefix("times="))
	await process_frame
	var p: Control = Panel_.new()
	root.add_child(p)
	p.set_process(true)
	_is("no adapter, no start, but a word about it", p.start("Simulated players") == "no adapter" and "botcrowd_adapter.gd" in p.says.text)
	# From the start to the end.
	_is("it starts", p.start("Simulated players", GAME + ["n=16", "workers=2"]) == "" and p.state == "running")
	_is("not twice at once", p.start("Simulated players", GAME) != "")
	var steps := {}
	while p.state == "running":
		await process_frame
		if p.bar.value > 0.0:
			steps[p.bar.value] = true
	_is("it ends and has a report: %s" % p.state, p.state == "done" and p.report.ends_with("report.html") and FileAccess.file_exists(p.report) and not p.open_.disabled)
	_is("the bar moved, %d times" % steps.size(), steps.size() >= 2)
	_is("the panel shows what the report says", "Worth a look" in p.says.text and "Glacier" in p.says.text)
	# A run that fails must not open the report of the one before.
	p.start("Simulated players", ["adapter=res://example/not_there.gd"])
	while p.state == "running":
		await process_frame
	_is("a broken adapter stops it before any bot plays, no report: %s" % p.state, p.state == "failed" and p.test == "Check the adapter" and p.report == "" and p.open_.disabled)
	# Stop, again and again, with nothing left behind.
	var slowest := 0
	var left := 0
	for i in times:
		p.start("Simulated players", GAME + ["n=400", "workers=2"])
		var t := Time.get_ticks_msec()
		while p.test != "Simulated players":
			await process_frame
		t = Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < 1500 + 250 * (i % 4):
			await process_frame
		var all: Array = Panel_.family(p.pid)
		_is("it has games of its own to stop: %d processes" % all.size(), all.size() >= 3)
		t = Time.get_ticks_msec()
		p.stop()
		while p.state == "stopping" and Time.get_ticks_msec() - t < 10000:
			await process_frame
		slowest = maxi(slowest, Time.get_ticks_msec() - t)
		OS.delay_msec(200)
		for pid: int in all:
			left += int(_lives(pid))
		_is("stopped, no report", p.state == "stopped" and p.report == "")
	_is("%d times stopped, %d processes left, %.1f s at most" % [times, left, slowest / 1000.0], left == 0 and slowest < 5000)
	# The plugin is turned off while bots play.
	p.start("Simulated players", GAME + ["n=400", "workers=2"], true)
	var begun := Time.get_ticks_msec()
	while Time.get_ticks_msec() - begun < 2000:
		await process_frame
	var last: Array = Panel_.family(p.pid)
	p.stop()
	OS.delay_msec(500)
	_is("turned off while bots play, nothing left", last.size() >= 3 and not last.any(_lives))
	p.queue_free()
	print("BOTCROWD %d checks, %d wrong" % [tried, bad])
	quit(1 if bad or tried < 10 else 0)

## Grandchildren are not known to Godot, so ask the system.
func _lives(pid: int) -> bool:
	var said := []
	if OS.get_name() == "Windows":
		OS.execute("tasklist.exe", ["/FI", "PID eq %d" % pid, "/NH"], said)
		return " %d " % pid in str(said[0])
	return OS.execute("kill", ["-0", str(pid)], said, true) == 0 and not _is_dead(pid)

## A process that has ended but was not collected yet still answers. It does nothing any more.
func _is_dead(pid: int) -> bool:
	var said := []
	OS.execute("ps", ["-o", "stat=", "-p", str(pid)], said)
	return str(said[0]).strip_edges().begins_with("Z")

func _is(what: String, ok: bool) -> void:
	tried += 1
	print("%s  %s" % ["ok   " if ok else "WRONG", what])
	bad += int(not ok)
