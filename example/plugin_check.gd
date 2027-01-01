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
	# 40 is ours and was started at second 100. The desktop (7) is older, and its dead parent had the number 40 before us.
	var lines := "40 7 50000\r\n40 41 100200\r\n41 42 100900\r\n40 8\r\n"
	_is("an old process with a used number is not ours", Panel_.younger(lines, 100.0) == PackedStringArray(["40 41 100200", "41 42 100900"]))
	_is("no adapter, no start, but a word about it", p.start("Simulated players") == "no adapter" and "botcrowd_adapter.gd" in p.says.text)
	# From the start to the end.
	_is("it starts", p.start("Simulated players", GAME + ["n=16", "workers=2"]) == "" and p.state == "running")
	_is("not twice at once", p.start("Simulated players", GAME) != "")
	var steps := {}
	var waits: Array[int] = []
	var looks := 0
	var looked := 0
	while p.state == "running":
		await process_frame
		if p.looked != looked:
			looks += 1
			if looked:
				waits.append(p.looked - looked)
			looked = p.looked
		if p.bar.value > 0.0:
			steps[p.bar.value] = true
	_is("it ends and has a report: %s" % p.state, p.state == "done" and p.report.ends_with("report.html") and FileAccess.file_exists(p.report) and not p.open_.disabled)
	# Twice a second, as a person sees it. One longer wait is a busy computer, many are a slow panel, and two seconds are a frozen one.
	waits.sort()
	var usual: int = waits[int(0.95 * (waits.size() - 1))] if waits else 99999
	_is("the bar moved %d times, refreshed %d times, %d ms between two in 95 of 100, %d at most" % [steps.size(), looks, usual, waits[-1] if waits else 0], steps.size() >= 2 and looks > 5 and usual <= 500 and waits[-1] <= 2000)
	_is("the panel shows what the report says", "Worth a look" in p.says.text and "Glacier" in p.says.text)
	p.start("Simulated players")
	_is("a start that is refused takes the old report away", p.report == "" and p.open_.disabled)
	p.start("Simulated players", ["adapter=res://addons/botcrowd/templates/idle/adapter.gd"], true)
	while p.state == "running":
		await process_frame
	_is("an idle game gets its 30 days instead of levels", p.state == "done" and p.report.ends_with("idle.md"))
	# A run that fails must not open the report of the one before.
	p.start("Simulated players", ["adapter=res://example/not_there.gd"])
	while p.state == "running":
		await process_frame
	_is("a broken adapter stops it before any bot plays, no report: %s" % p.state, p.state == "failed" and p.test == "Check the adapter" and p.report == "" and p.open_.disabled)
	var lame := FileAccess.open("res://botcrowd_out/lame_adapter.gd", FileAccess.WRITE)
	lame.store_string("extends \"res://example/botcrowd_adapter.gd\"\nfunc act(_control: Vector2) -> void: pass\n")
	lame.close()
	p.start("Simulated players", ["adapter=res://botcrowd_out/lame_adapter.gd"])
	while p.state == "running":
		await process_frame
	_is("an adapter that presses nothing stops it too: %s" % p.line.text, p.state == "failed" and p.test == "Check the adapter" and "PROBLEM      act()" in p.says.text)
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
		var first: int = p.pid
		var all: Array = Panel_.family(first, p.born)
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
	# Stop at the moment in which the games are being started.
	for i in 3:
		p.start("Simulated players", GAME + ["n=400", "workers=4"], true)
		var begun_ := Time.get_ticks_msec()
		while Time.get_ticks_msec() - begun_ < 250 + 200 * i:
			await process_frame
		var starter: int = p.pid
		p.stop()
		while p.state == "stopping":
			await process_frame
		var rows := _written()
		var others := Panel_.family(starter, p.born).filter(_lives) if OS.get_name() == "Windows" else _ours()
		_is("stopped while games were starting, %d left" % others.size(), others.is_empty())
		OS.delay_msec(1200)
		_is("stopped while games were starting, nobody plays on", _written() == rows)
	# The plugin is turned off while bots play.
	p.start("Simulated players", GAME + ["n=400", "workers=2"], true)
	var begun := Time.get_ticks_msec()
	while Time.get_ticks_msec() - begun < 2000:
		await process_frame
	var last: Array = Panel_.family(p.pid, p.born)
	p.stop()
	OS.delay_msec(500)
	_is("turned off while bots play, nothing left", last.size() >= 3 and not last.any(_lives))
	p.queue_free()
	print("BOTCROWD %d checks, %d wrong" % [tried, bad])
	quit(1 if bad or tried < 10 else 0)

## Where the system forgets who started a process: every test of this project that still runs.
func _ours() -> Array:
	var said := []
	OS.execute("pgrep", ["-f", "botcrowd/(run|runner|realtime).gd"], said)
	return Array(str(said[0]).split("\n", false)).map(func(x: String) -> int: return int(x)).filter(_lives)

## How much the games have written so far. A game that was forgotten goes on writing.
func _written() -> int:
	var n := 0
	for f in DirAccess.get_files_at("res://botcrowd_out"):
		if f.begins_with("worker_"):
			n += FileAccess.get_file_as_bytes("res://botcrowd_out/" + f).size()
	return n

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
