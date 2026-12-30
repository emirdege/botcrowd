extends SceneTree
## Tries the four parts, also with real restarts and with the game killed while it writes.
## godot --headless --path . --script res://parts/check.gd

const Save := preload("save_file.gd")
const Safe := preload("safe_area.gd")
const Stops := preload("interruptions.gd")
const Store := preload("pretend_store.gd")
const DIR := "user://botcrowd_parts_check"
const PATH := DIR + "/save.json"
var bad := 0
var tried := 0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		_all.call_deferred()
	else:
		call_deferred("_child_" + args[0], args)

func _all() -> void:
	_save()
	_cut_off()
	_updates()
	_before()
	await _killed()
	await _safe()
	await _stops()
	await _store()
	_clean()
	DirAccess.remove_absolute(DIR)
	print("BOTCROWD %d checks, %d wrong" % [tried, bad])
	quit(1 if bad else 0)

func _is(what: String, ok: bool) -> void:
	tried += 1
	if not ok:
		bad += 1
		print("BOTCROWD PROBLEM ", what)

func _clean() -> void:
	DirAccess.make_dir_absolute(DIR)
	for file in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(file))
	if FileAccess.file_exists(Store.SERVER):
		DirAccess.remove_absolute(Store.SERVER)

func _put(end: String, text: String) -> void:
	var f := FileAccess.open(PATH + end, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _text(end := "") -> String:
	return FileAccess.get_file_as_string(PATH + end)

func _new(version := 1, defaults := {"coins": 0, "deep": {"a": 1, "b": 2}, "list": [], "at": Vector2.ZERO}) -> Save:
	return Save.new(PATH, version, defaults)

# ---- the save ----

func _save() -> void:
	_clean()
	var s := _new()
	_is("writing before reading is refused", s.write() != OK and not FileAccess.file_exists(PATH))
	_is("a new player gets the defaults", s.read() == Save.Found.NEW and s.data.coins == 0)
	s.data.coins = 7
	_is("writing works", s.write() == OK)
	_put("", "x")
	_is("the very first save has a backup already", s.read() == Save.Found.BACKUP and s.data.coins == 7)
	s.write()
	s.data.coins = 9007199254740993   # more than JSON can hold as a number
	s.data.deep.a = 5
	s.data.list = [1, 2.5, "x", {7: "seven"}]
	s.data.at = Vector2(3, 4)
	_is("writing again works", s.write() == OK)
	var t := _new()
	_is("every value comes back as it was", t.read() == Save.Found.GOOD and t.data == s.data and t.data.list[0] is int and t.data.list[3].has(7))
	s.data.coins = 9
	s.write()
	s.data.coins = 10
	s.write()
	var whole := _text()
	for part: String in ["", whole.left(whole.length() / 2), "null", "[]", "{}", whole.replace("i:10", "i:99"), whole.replace("\\\"version\\\":1", "\\\"version\\\":0"), "{\"botcrowd_save\":\"{}\"}"]:
		_put("", part)
		_is("a damaged save (%s) falls back to the one before" % part.left(12), t.read() == Save.Found.BACKUP and t.data.coins == 9)
	_is("writing after damage works", t.write() == OK and t.read() == Save.Found.GOOD and t.data.coins == 9)
	t.data.coins = 11
	_is("an important write reaches the backup too", t.write(true) == OK and _text() == _text(".bak"))
	_is("a second writer with an old state is refused", s.write() == ERR_ALREADY_IN_USE and _new().read() == Save.Found.GOOD and t.read() == Save.Found.GOOD and t.data.coins == 11)
	_put("", "x")
	_put(".bak", "x")
	_is("both damaged: defaults, and the damaged files are kept", t.read() == Save.Found.DAMAGED and t.data.coins == 0 and Array(DirAccess.get_files_at(DIR)).any(func(f: String) -> bool: return ".json.damaged-" in f))

## The game ends between two steps of a write.
func _cut_off() -> void:
	_clean()
	var s := _new()
	s.read()
	s.data.coins = 1
	s.write()
	var one := _text()
	s.data.coins = 2
	s.write()
	var two := _text()
	for case: Array in [["only the new file", "", two, "", 2], ["the new file and the backup", "", two, one, 2], ["a new file cut in half", one, two.left(50), one, 1], ["the new file finished, the old one still there", one, two, "", 2]]:
		_clean()
		for i in 3:
			if case[i + 1] != "":
				_put(["", ".new", ".bak"][i], case[i + 1])
		var t := _new()
		_is("ended while writing, %s" % case[0], t.read() == Save.Found.GOOD and t.data.coins == case[4])
		_is("and writing goes on after it, %s" % case[0], t.write() == OK and _new().read() == Save.Found.GOOD)
	_clean()
	_put(".new", two.left(50))
	_is("the very first write cut off is a new game", _new().read() == Save.Found.NEW)

func _updates() -> void:
	_clean()
	var old := _new(1, {"gold": 3, "coins": "three"})
	old.read()
	old.write()
	var next := _new(2, {"coins": 0, "gems": 1})
	var kept := _text()
	print("BOTCROWD (one error about a missing step is expected now)")
	_is("a forgotten step stops, and nothing is overwritten", next.read() == Save.Found.STUCK and next.write() != OK and _text() == kept)
	next.steps[1] = func(_d: Dictionary) -> bool: return false
	_is("so does a step that cannot go on", next.read() == Save.Found.STUCK and next.write() != OK and _text() == kept)
	next.steps[1] = func(d: Dictionary) -> void: d["coins"] = d.gold; d.erase("gold")
	_is("an old save is changed step by step and gets new defaults", next.read() == Save.Found.GOOD and next.data.coins == 3 and next.data.gems == 1 and not next.data.has("gold"))
	next.write()
	old = _new(1, {"gold": 0})
	_is("an older game does not overwrite a newer save", old.read() == Save.Found.NEWER and old.write() != OK and next.read() == Save.Found.GOOD)
	_clean()
	var a := _new(1, {"coins": 5})
	a.read()
	a.write()
	a.data.coins = "many"
	a.write()
	var b := _new(1, {"coins": 0})
	_is("a value of a wrong kind takes the file that fits", b.read() == Save.Found.BACKUP and b.data.coins == 5)

## A game that is out already, and saved in its own way.
func _before() -> void:
	_clean()
	_put("", '{"gold": 137, "best": 41, "own": ["hat"]}')
	var s := _new(1, {"coins": 0, "best": 0})
	s.steps[0] = func(old: Dictionary) -> void: old["coins"] = int(old.get("gold", 0))
	_is("a plain JSON save from before is taken over", s.read() == Save.Found.OLD and s.data.coins == 137 and s.data.best == 41 and s.data.own == ["hat"])
	s.data.coins += 1
	_is("and saved in the new way, with a copy of the old file", s.write() == OK and s.read() == Save.Found.GOOD and s.data.coins == 138 and "137" in _text(".old"))
	_clean()
	var t := _new(1, {"coins": 0})
	t.before = func() -> Dictionary: return {"coins": 5}
	_is("a save of another kind is read by the game's own function", t.read() == Save.Found.OLD and t.data.coins == 5)
	t.write()
	t.before = func() -> Dictionary: return {"coins": 0}
	_is("but never instead of a good new one", t.read() == Save.Found.GOOD and t.data.coins == 5)

## Another process writes as fast as it can and is killed in the middle, many times.
func _killed() -> void:
	_clean()
	var last := 0
	var whole := true
	var forward := true
	for i in 12:
		var pid := _child(["write"])
		var began := Time.get_ticks_msec()
		while not FileAccess.file_exists(DIR + "/started") and Time.get_ticks_msec() - began < 20000:
			await create_timer(0.01).timeout
		await create_timer(0.02 + 0.013 * i).timeout
		OS.kill(pid)
		await create_timer(0.1).timeout
		DirAccess.remove_absolute(DIR + "/started")
		var s := _new(1, {"a": 0, "b": 0, "fill": ""})
		whole = whole and s.read() == Save.Found.GOOD and s.data.a == s.data.b
		forward = forward and s.data.a > last
		last = s.data.a
	_is("killed 12 times while writing, the save is whole each time", whole)
	_is("and never older than the last one seen", forward)

func _child(args: Array) -> int:
	return OS.create_process(OS.get_executable_path(), ["--headless", "--no-header", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://parts/check.gd", "--"] + args)

func _child_write(_args: Array) -> void:
	var s := _new(1, {"a": 0, "b": 0, "fill": ""})
	s.read()
	s.data.fill = "x".repeat(100000)
	while true:
		s.data.a += 1
		s.data.b += 1
		if s.write() == OK and not FileAccess.file_exists(DIR + "/started"):
			FileAccess.open(DIR + "/started", FileAccess.WRITE).close()

# ---- safe area ----

func _safe() -> void:
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.size = Vector2i(400, 800)
	var area := Safe.new()
	area.extra = 10
	root.add_child(area)
	await process_frame
	var one := root.get_screen_transform().get_scale().y
	_is("it fills the screen", area.size.is_equal_approx(root.get_visible_rect().size))
	_is("without a cut-out only the wanted distance is left", area.get_theme_constant("margin_top") == 10)
	root.set_meta("pretend_safe_area", Rect2i(30, 60, 350, 700))
	area.fit()
	var right := true
	for side: Array in [["left", 30], ["top", 60], ["right", 20], ["bottom", 40]]:
		var more: float = area.get_theme_constant("margin_" + side[0]) - 10 - side[1] / one
		right = right and more > -0.02 and more < 1.02
	_is("the cut-out is added on all four sides, in the units of the interface", right)
	root.remove_meta("pretend_safe_area")
	area.free()

# ---- interruptions ----

func _stops() -> void:
	var s := Stops.new()
	root.add_child(s)
	var n := {"save": 0, "pause": 0, "resume": 0, "leave": 0, "closed": 0}
	s.save_now.connect(func() -> void: n.save += 1)
	s.paused.connect(func() -> void: n.pause += 1)
	s.resumed.connect(func() -> void: n.resume += 1)
	s.leave_asked.connect(func() -> void: n.leave += 1)
	s.can_pause = func() -> bool: return true
	s.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	s.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await process_frame
	_is("home button: saved both times, paused once", n.save == 2 and n.pause == 1 and paused)
	s.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_is("coming back does not start the game by itself", paused)
	s.back()
	_is("back goes on with the game and closes the menu", not paused and n.resume == 1)
	s.back()
	_is("back in the game pauses it", paused)
	s.resume()
	await process_frame
	_is("no menu appears when the pause is over already", n.pause == 1)
	s.back_steps.append(func() -> void: n.closed += 1)
	s.back()
	_is("back closes what is open first", n.closed == 1 and not paused)
	paused = true
	s.back()
	_is("back does not end a pause that the game made itself", paused)
	paused = false
	s.can_pause = func() -> bool: return false
	s.back()
	_is("back in the menu asks before leaving", n.leave == 1)
	s.can_pause = Callable()
	s.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_is("without can_pause it only saves", not paused and n.save == 3)
	s.free()

# ---- store ----

## A game that does it right. Each start of it is a new process, as on a phone.
func _child_shop(args: Array) -> void:
	var save := _new(1, {"coins": 0, "no_ads": false, "orders": []})
	save.read()
	var store := Store.new()
	store.delay = 0.0
	root.add_child(store)
	store.purchased.connect(func(product: String, order: String) -> void:
		if product == "no_ads":
			save.data.no_ads = true
		elif not order in save.data.orders:
			save.data.orders.append(order)
			save.data.coins += 100
		if save.write(true) == OK:
			store.finish(order))
	store.look()
	match args[1]:
		"buy":
			store.answers = [args[3]] as Array[String]
			await store.buy(args[2], args[2] == "no_ads")
		"approve":
			store.approve()
			store.look()
		"restore":
			store.restore()
	OS.kill(OS.get_process_id())   # no goodbye

func _start(args: Array) -> Dictionary:
	var pid := _child(["shop"] + args)
	while OS.is_process_running(pid):
		await create_timer(0.02).timeout
	var s := _new(1, {"coins": 0, "no_ads": false, "orders": []})
	s.read()
	return s.data

func _store() -> void:
	_clean()
	var coins := 0
	for part: Array in [["ok", 100], ["twice", 100], ["cancelled", 0], ["offline", 0], ["killed", 0]]:
		var after: Dictionary = await _start(["buy", "coins_100", part[0]])
		_is("%s gives %d coins" % part, after.coins - coins == part[1])
		coins = after.coins
	_is("closed after paying: exactly once at the next start", (await _start(["look"])).coins == coins + 100 and (await _start(["look"])).coins == coins + 100)
	coins += 100
	_is("pending gives nothing yet", (await _start(["buy", "coins_100", "pending"])).coins == coins)
	_is("and the coins once it is paid", (await _start(["approve"])).coins == coins + 100)
	coins += 100
	_is("what is kept for ever works, also when it was paid late", not (await _start(["buy", "no_ads", "pending"])).no_ads and (await _start(["approve"])).no_ads)
	_put("", "x")
	var second: Dictionary = await _start(["look"])
	_is("a damaged save after a purchase costs nothing", second.coins == coins and second.no_ads)
	for end in ["", ".bak"]:
		DirAccess.remove_absolute(PATH + end)
	var fresh: Dictionary = await _start(["restore"])
	_is("a new phone gets back what is kept for ever, and no spent coins", fresh.no_ads and fresh.coins == 0)

	var s := Store.new()
	s.delay = 0.0
	root.add_child(s)
	var seen: Array = []
	s.failed.connect(func(product: String, why: String) -> void: seen.append([product, why]))
	await s.buy("no_ads", true)
	_is("it cannot be bought a second time", seen == [["no_ads", "owned"]])
	seen.clear()
	s.buy("coins_100")
	await s.buy("coins_100")
	_is("two quick taps are one purchase", seen == [["coins_100", "busy"]])
	await create_timer(0.05).timeout
	seen.clear()
	s.ad_done.connect(func(_k: String, ok: bool) -> void: seen.append(ok))
	s.answers = ["stopped", "offline", "ok"] as Array[String]
	for i in 3:
		await s.show_ad("extra_life")
	_is("only an ad seen to the end gives a reward, and every ad answers", seen == [false, false, true])
	s.free()
