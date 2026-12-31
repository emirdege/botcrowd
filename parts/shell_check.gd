extends SceneTree
## Plays through the shell with a round that can be won and lost at will, once with ads.json and once with shop.json.
## godot --headless --path . --script res://parts/shell_check.gd     pictures=FOLDER keeps a picture of each screen (needs a window)

const SHELL := preload("shell.gd")
const SAVE := "user://game.json"
const ROUND := """extends ColorRect
signal ended(won, result)
var how := {}
var helped := ""
func _ready():
	color = Color('#3C7A57')
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
func begin(_n, how_): how = how_
func more(gives): helped = gives
"""
var bad := 0
var tried := 0
var shell: Node
var time := 1.8e9
var pictures := ""

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("pictures="):
			pictures = arg.trim_prefix("pictures=")
	_all.call_deferred()

func _all() -> void:
	_forget()
	await _ads()
	_forget()
	await _shop()
	_forget()
	print("BOTCROWD %d of %d right" % [tried - bad, tried])
	quit(1 if bad else 0)

func _ads() -> void:
	await _start("ads")
	_is("a new player starts in the game", shell.at == "game")
	await _end(true)
	_is("the result comes", shell.at == "result" and _has("Next"))
	_is("no home yet", not _has("Home"))
	await _picture("result")
	await _tap("Next")
	_is("the next round", shell.at == "game" and shell._round == 2)
	for i in 5:
		await _end(true)
		await _tap("Next")
	_is("six rounds without an ad", shell.at == "game" and shell.save.data.played == 6)
	await _end(false)
	_is("the ad that helps is offered after a loss", _has("Watch an ad: one more try"))
	await _picture("lost")
	await _tap("Watch an ad: one more try")
	_is("a place for the ad", _has("AD"))
	await _picture("ad")
	await _wait(3.4)
	await _tap("Go on")
	await _wait(0.2)
	_is("the same round goes on with the help", shell.at == "game" and shell.playing.helped == "one more try")
	shell.save.data.seconds += 400
	await _end(true)
	await _end_ad_free("Next", "round 7: no full-screen ad yet")
	await _end(true)
	await _tap("Next")
	_is("after round 8 one comes", _has("AD"))
	await _wait(5.4)
	await _tap("Go on")
	await _end(true)
	await _end_ad_free("Next", "not again before the time is over")
	await _end(true)
	await _tap("Home")
	_is("home", shell.at == "home")
	_is("the daily table is ready", _has("daily table · ready"))
	await _picture("home")
	await _tap("daily table · ready")
	_is("the round knows what it is", shell.playing.how.what == "daily table" and shell.playing.how.seed is int)
	await _end(true)
	await _tap("Home")
	_is("the next one tomorrow", _has("daily table · in 20 h"))
	await _tap("All levels")
	await _picture("levels")
	await _tap("Back")
	await _tap("Shop")
	await _picture("shop")
	await _tap("3.99 $")
	await _wait(0.2)
	_is("bought", "no ads" in shell.save.data.owned and _has("yours"))
	await _tap("Back")
	shell.play(5)
	await _end(true)
	_is("the reward without the ad", _has("one more try") == false and not _has("Watch an ad"))
	await _tap("Home")
	await _tap("Settings")
	await _tap("Less movement")
	_is("a switch", shell.save.data.calm)
	await _picture("settings")
	_is("no button for testing among the player's settings", not _has("Try: away for 8 days") and _has("For testing only"))
	shell.tests["500 coins"] = func() -> void: shell.save.data.coins = 500
	await _tap("For testing only")
	_is("they have a screen of their own", _has("Try: away for 8 days") and _has("500 coins"))
	await _picture("testing")
	await _tap("Back")
	_is("only a debug build has them", "\nvar testing := OS.is_debug_build()" in FileAccess.get_file_as_string("res://parts/shell.gd"))      # this check itself always runs in one
	shell.testing = false      # as in a released game
	shell._settings()
	await _wait(0.2)
	_is("a released game has no way there", not _has("For testing only") and _has("Start over"))
	shell._testing()
	await _wait(0.2)
	_is("and no such screen", not _has("Try: away for 8 days") and not _has("500 coins"))
	await _tap("Start over")
	_is("asks once more", _has("Really? Tap again"))
	await _tap("Really? Tap again")
	_is("begins again and keeps what was paid", shell.at == "game" and shell.save.data.played == 0 and "no ads" in shell.save.data.owned)
	shell.save.data.played = 20
	shell.save.data.seconds += 4000
	await _end(true)
	await _end_ad_free("Next", "no full-screen ad for somebody who paid")

func _shop() -> void:
	await _start("shop")
	for i in 5:
		await _end(false)
		if i < 4:
			await _tap("Again")
	_is("no new rule after losses alone", not _has("New: trade") and shell._count("trade") == 0)
	_is("after five losses an easier way", _has("An easier one"))
	await _tap("An easier one")
	_is("and it is easy", shell.playing.how.get("easy", false))
	shell.stops.pause()
	await _wait(0.1)
	_is("pause", paused and _has("Go on"))
	await _picture("pause")
	await _tap("Go on")
	_is("goes on", not paused and shell.at == "game")
	shell.save.data.seconds = 77.0
	shell._keep()
	shell.queue_free()
	await _wait(0.1)
	time += 86400.0 * 9
	await _start("shop")
	_is("welcome after nine days", shell.at == "welcome" and shell.save.data.seconds == 77.0)
	await _picture("welcome")
	await _tap("Play")
	_is("with an easy round", shell.playing.how.get("easy", false))
	shell._home()
	await _wait(0.1)
	await _tap("Shop")
	shell.store.answers.assign(["offline"])
	await _tap("1.99 $")
	await _wait(0.2)
	_is("no network, nothing owned", shell.save.data.owned.is_empty() and _has("That did not work. Nothing was charged"))
	shell.rounds = 3
	shell.play(3)
	await _end(true)
	_is("the last level leads home", _has("Home") and not _has("Next"))
	shell.forget()
	_is("forgets everything for a test", shell.save.data.played == 0 and not FileAccess.file_exists(SAVE + ".bak"))
	for l: String in SHELL.SAY:
		_is("all words in " + l, SHELL.SAY[l].keys() == SHELL.SAY.en.keys())

func _start(what: String) -> void:
	var script := GDScript.new()
	script.source_code = ROUND
	script.reload()
	var one := ColorRect.new()
	one.set_script(script)
	var scene := PackedScene.new()
	scene.pack(one)
	one.free()
	shell = SHELL.new()
	shell.game = scene
	shell.plan = "res://library/journey/%s.json" % what
	shell.now = func() -> float: return time
	root.add_child(shell)
	shell.save.data.language = "en"
	await _wait(0.1)

func _end(won: bool) -> void:
	shell.playing.emit_signal("ended", won, {"stars": 2 if won else 0, "coins": 10 if won else 0, "line": "One cup stood in the wrong place."})
	await _wait(0.03)

func _end_ad_free(button: String, what: String) -> void:
	await _tap(button)
	_is(what, shell.at == "game" and not _has("AD"))

func _all_of(kind: String) -> Array:
	return shell._root.find_children("*", kind, true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())

func _has(text: String) -> bool:
	return (_all_of("Button") + _all_of("Label")).any(func(n: Node) -> bool: return n.text == text or n.text.begins_with(text + " ·"))

func _tap(text: String) -> void:
	for b: Button in _all_of("Button"):
		if (b.text == text or b.text.begins_with(text + " ·")) and not b.disabled:
			b.pressed.emit()
			await _wait(0.03)
			return
	_is("there is a button " + text, false)

func _picture(what: String) -> void:
	if pictures:
		await _wait(0.4)
		root.get_texture().get_image().save_png(pictures.path_join(what + ".png"))

func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout

func _is(what: String, ok: bool) -> void:
	tried += 1
	if not ok:
		bad += 1
		print("WRONG %s (at %s: %s)" % [what, shell.at, ", ".join(PackedStringArray((_all_of("Button") + _all_of("Label")).map(func(n: Node) -> String: return n.text)))])

func _forget() -> void:
	if is_instance_valid(shell):
		shell.free()
	for end: String in ["", ".new", ".bak"]:
		DirAccess.remove_absolute(SAVE + end)
	DirAccess.remove_absolute("user://pretend_store.cfg")
