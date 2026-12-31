extends BotcrowdRealtimeAdapter

const GameScript := preload("res://example/guess/orchard/game.gd")
var game: GameScript
var margin := 32.0

func start_game() -> Node:
	game = load("res://example/guess/orchard/game.gd").new()
	for arg: String in OS.get_cmdline_user_args():
		var pair := arg.split("=", true, 1)
		if pair.size() != 2:
			continue
		if pair[0] == "fault":
			game.fault = pair[1] == "yes"
		elif pair[0] == "margin" and pair[1].is_valid_float():
			margin = maxf(0.0, pair[1].to_float())
	return game

func level_count() -> int:
	return 6

func level_name(level: int) -> String:
	return "Orchard %d" % (level + 1)

func begin_level(level: int, _rng: RandomNumberGenerator) -> void:
	release()
	game.prepare(level)

func state() -> String:
	return game.phase

func launch(_t: float, _p: Dictionary, _rng: RandomNumberGenerator) -> void:
	hold(&"ui_accept", true)

func retry(_t: float) -> void:
	hold(&"ui_accept", true)

func sense() -> Variant:
	return game.s.duplicate(true)

func decide(seen: Variant, _p: Dictionary) -> Vector2:
	var a: Dictionary = seen
	if a.result != "":
		return Vector2.ZERO
	var fruit: Vector2 = a.drops[a.caught]
	var landing := fruit.x + fruit.y
	var room := maxf(0.0, float(a.width) - margin * _p.care)
	var target := clampf(float(a.x), landing - room, landing + room)
	return Vector2((target - GameScript.CENTER) / GameScript.REACH, 0.0)

func predict(seen: Variant, controls: Array, delta: float) -> Variant:
	var a: Dictionary = seen.duplicate(true)
	var ticks := 0
	for i in controls.size():
		var c: Vector2 = controls[i]
		var end_tick := roundi((i + 1) * delta * 60.0)
		while ticks < end_tick:
			GameScript.step(a, c.x)
			ticks += 1
	return a

func imagine(seen: Variant, control: Vector2, hold_: float, seconds: float, p: Dictionary) -> float:
	var a: Dictionary = seen.duplicate(true)
	var n := maxi(1, roundi(seconds * 60.0))
	var fixed := roundi(hold_ * 60.0)
	for i in n:
		var c := control if i < fixed else decide(a, p)
		GameScript.step(a, c.x)
		if a.result == "won":
			return 1.0
		if a.result != "":
			return float(i) / n
	return 1.0

func act(control: Vector2) -> void:
	hold(&"ui_accept", false)
	var at := Vector2(GameScript.CENTER + GameScript.REACH * clampf(control.x, -1.0, 1.0), 465.0)
	if not _down:
		press(at)
	else:
		drag(at)

func progress() -> float:
	return clampf(float(game.s.tick) / (GameScript.COUNT * GameScript.PERIOD), 0.0, 1.0)

func outcome() -> Dictionary:
	return {"reason": game.s.result, "seconds": float(game.s.tick) / 60.0, "caught": game.s.caught}
