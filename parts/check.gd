extends SceneTree
## Tries the four parts. godot --headless --path . --script res://parts/check.gd
## Copy it into a game together with a part, and change it until it checks that game's own data.

const Save := preload("save_file.gd")
const Safe := preload("safe_area.gd")
const Stops := preload("interruptions.gd")
const Store := preload("pretend_store.gd")
const PATH := "user://botcrowd_parts_check.json"
var bad := 0
var tried := 0

func _initialize() -> void:
	_all.call_deferred()

func _all() -> void:
	_save()
	await _safe()
	await _stops()
	await _store()
	print("BOTCROWD %d checks, %d wrong" % [tried, bad])
	quit(1 if bad else 0)

func _is(what: String, ok: bool) -> void:
	tried += 1
	if not ok:
		bad += 1
		print("BOTCROWD PROBLEM ", what)

func _clean() -> void:
	for end: String in ["", ".bak", ".new", ".damaged"]:
		if FileAccess.file_exists(PATH + end):
			DirAccess.remove_absolute(PATH + end)

func _put(end: String, text: String) -> void:
	var f := FileAccess.open(PATH + end, FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _save() -> void:
	_clean()
	var s := Save.new(PATH, 1, {"coins": 0, "name": "", "deep": {"a": 1, "b": 2}})
	_is("a new player gets the defaults", s.read() == Save.Found.NEW and s.data.coins == 0)
	s.data.coins = 7
	s.data.deep.a = 5
	_is("writing works", s.write() == OK)
	s.data.coins = 9
	_is("writing again works", s.write() == OK)
	var t := Save.new(PATH, 1, {"coins": 0, "name": "", "deep": {"a": 1, "b": 2}})
	_is("reading gives the last values, whole numbers stay whole", t.read() == Save.Found.GOOD and t.data.coins == 9 and t.data.coins is int and t.data.deep.a == 5)
	var whole := FileAccess.get_file_as_string(PATH)
	for part: String in ["", whole.left(whole.length() / 2), "null", "[]", "{}", whole.replace("9", "8")]:
		_put("", part)
		_is("a damaged save (%s) falls back to the one before" % part.left(12), t.read() == Save.Found.BACKUP and t.data.coins == 7)
	_is("writing after damage keeps the good backup", t.write() == OK and t.read() == Save.Found.GOOD and FileAccess.file_exists(PATH + ".bak"))
	_put("", "x")
	_put(".bak", "x")
	_is("both damaged: defaults, and the damaged file is kept", t.read() == Save.Found.DAMAGED and t.data.coins == 0 and FileAccess.file_exists(PATH + ".damaged"))
	_clean()
	var old := Save.new(PATH, 1, {"gold": 3, "coins": "three"})
	old.write()
	var next := Save.new(PATH, 2, {"coins": 0, "gems": 1})
	next.steps[1] = func(d: Dictionary) -> void: d["coins"] = d.gold; d.erase("gold")
	_is("an old save is changed step by step and gets new defaults", next.read() == Save.Found.GOOD and next.data.coins == 3 and next.data.gems == 1 and not next.data.has("gold"))
	next.write()
	old = Save.new(PATH, 1, {"gold": 0})
	_is("an older game does not overwrite a newer save", old.read() == Save.Found.NEWER and old.write() != OK and next.read() == Save.Found.GOOD)
	_before()

## A game that is out already, and saved in its own way.
func _before() -> void:
	var path := "user://check_before.json"
	for end in ["", ".bak", ".old", ".new", ".damaged"]:
		DirAccess.remove_absolute(path + end)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string('{"gold": 137, "best": 41, "own": ["hat"]}')
	f.close()
	var s := Save.new(path, 1, {"coins": 0, "best": 0})
	s.steps[0] = func(old: Dictionary) -> void: old["coins"] = old.get("gold", 0)
	_is("a plain JSON save from before is taken over", s.read() == Save.Found.OLD and s.data.coins == 137 and s.data.best == 41 and s.data.own == ["hat"])
	s.data.coins += 1
	_is("and saved in the new way, with a copy of the old file", s.write() == OK and s.read() == Save.Found.GOOD and s.data.coins == 138 and FileAccess.get_file_as_string(path + ".old").contains("137"))
	var t := Save.new(path, 1, {"coins": 0})
	t.before = func() -> Dictionary: return {"coins": 5}
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path + ".bak")
	_is("a save of another kind is read by the game's own function", t.read() == Save.Found.OLD and t.data.coins == 5)
	t.write()
	t.before = func() -> Dictionary: return {"coins": 0}
	_is("but never instead of a good new one", t.read() == Save.Found.GOOD and t.data.coins == 5)
	_clean()

func _safe() -> void:
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND   # with "keep", black bars already cover the cut-out
	root.size = Vector2i(400, 800)
	var area := Safe.new()
	area.extra = 10
	root.add_child(area)
	await process_frame
	var scale := root.get_screen_transform().get_scale().y
	_is("it fills the screen", area.size.is_equal_approx(root.get_visible_rect().size))
	_is("without a cut-out only the wanted distance is left", area.get_theme_constant("margin_top") == 10)
	root.set_meta("pretend_safe_area", Rect2i(0, 60, 400, 700))
	area.fit()
	_is("the cut-out is added, in the units of the interface", absi(area.get_theme_constant("margin_top") - 10 - roundi(60 / scale)) <= 1 and absi(area.get_theme_constant("margin_bottom") - 10 - roundi(40 / scale)) <= 1)
	root.remove_meta("pretend_safe_area")
	area.free()

func _stops() -> void:
	var s := Stops.new()
	root.add_child(s)
	var n := {"save": 0, "pause": 0, "leave": 0, "closed": 0}
	s.save_now.connect(func() -> void: n.save += 1)
	s.paused.connect(func() -> void: n.pause += 1)
	s.leave_asked.connect(func() -> void: n.leave += 1)
	s.can_pause = func() -> bool: return true
	s.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	s.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await process_frame
	_is("a call saves once and pauses once", n.save == 1 and n.pause == 1 and paused)
	s.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_is("coming back does not start the game by itself", paused)
	s.back()
	_is("back goes on with the game", not paused)
	s.back()
	_is("back in the game pauses it", paused)
	s.resume()
	s.back_steps.append(func() -> void: n.closed += 1)
	s.back()
	_is("back closes what is open first", n.closed == 1 and not paused)
	s.can_pause = func() -> bool: return false
	s.back()
	_is("back in the menu asks before leaving", n.leave == 1)
	s.free()

## A game that does it right: remembers the orders it has paid out, in the same save as the coins.
func _store() -> void:
	var s := Store.new()
	s.delay = 0.0
	root.add_child(s)
	var game := {"coins": 0, "orders": []}
	s.purchased.connect(func(_p: String, order: String) -> void:
		if not order in game.orders:
			game.orders.append(order)
			game.coins += 100
		if not order.begins_with("restored"):
			s.finish(order))
	for part: Array in [["ok", 100], ["twice", 100], ["cancelled", 0], ["offline", 0]]:
		var before: int = game.coins
		s.answers = [part[0]] as Array[String]
		await s.buy("coins_100")
		_is("%s gives %d coins" % part, game.coins - before == part[1])
	s.answers = ["killed"] as Array[String]
	var had: int = game.coins
	await s.buy("coins_100")
	_is("closed in the middle: nothing yet", game.coins == had)
	s.look()
	s.look()
	_is("closed in the middle: exactly once at the next start", game.coins == had + 100)
	s.answers = ["pending"] as Array[String]
	await s.buy("coins_100")
	s.look()
	_is("pending gives nothing", game.coins == had + 100)
	s.approve()
	s.look()
	_is("pending gives it once it is paid", game.coins == had + 200 and s.open.is_empty())
	var seen: Array = []
	s.ad_done.connect(func(_k: String, ok: bool) -> void: seen.append(ok))
	s.answers = ["stopped", "ok"] as Array[String]
	await s.show_ad("extra_life")
	await s.show_ad("extra_life")
	_is("an ad stopped early gives no reward", seen == [false, true])
	s.free()
