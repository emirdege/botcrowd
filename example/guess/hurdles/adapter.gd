extends BotcrowdRealtimeAdapter

const Rules := preload("res://example/guess/hurdles/game.gd")
var game: Rules
var margin: float = 0.18

func start_game() -> Node:
	game = load("res://example/guess/hurdles/game.gd").new()
	for arg: String in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2:
			if kv[0] == "fault":
				game.fault = kv[1] == "yes"
			elif kv[0] == "margin" and kv[1].is_valid_float():
				margin = maxf(0.0, kv[1].to_float())
	return game

func level_count() -> int:
	return 6

func begin_level(level: int, _rng: RandomNumberGenerator) -> void:
	game.setup(level)

func state() -> String:
	return game.phase

func launch(_t: float, _p: Dictionary, _rng: RandomNumberGenerator) -> void:
	hold(&"ui_accept", true)
	hold(&"ui_accept", false)

func sense() -> Variant:
	return game.data.duplicate(true)

func decide(seen: Variant, p: Dictionary) -> Vector2:
	var s: Dictionary = seen
	if s.result != "":
		return Vector2.ZERO
	var index := floori(float(s.tick) / Rules.PERIOD)
	var beat := int(s.tick) % Rules.PERIOD
	var until := Rules.ARRIVAL - beat
	var width: int = s.width
	var room := Rules.CLEAR_TO - Rules.CLEAR_FROM - width + 1
	var reserve := clampf(margin * float(p.care) * 60.0, 0.0, float(room) * 0.5)
	if until <= -width:
		return Vector2.ZERO
	if s.beams[index]:
		if s.age < 0 and not s.up and until <= Rules.CLEAR_FROM + roundi(reserve):
			return Vector2.UP
		return Vector2.ZERO
	if until <= roundi(reserve):
		return Vector2.DOWN
	return Vector2.ZERO

func predict(seen: Variant, controls: Array, _delta: float) -> Variant:
	var s: Dictionary = seen.duplicate(true)
	for c: Vector2 in controls:
		Rules.step(s, c.y)
	return s

func imagine(seen: Variant, control: Vector2, hold_time: float, seconds: float, p: Dictionary) -> float:
	var s: Dictionary = seen.duplicate(true)
	var n := maxi(1, roundi(seconds * 60.0))
	for i in n:
		var c := control if i < hold_time * 60.0 else decide(s, p)
		Rules.step(s, c.y)
		if s.result == "won":
			return 1.0
		if s.result != "":
			return float(i) / n
	return 1.0

func act(control: Vector2) -> void:
	hold(&"ui_up", control.y < -0.3)
	hold(&"ui_down", control.y > 0.3)

func progress() -> float:
	return clampf(float(game.data.tick) / (Rules.COUNT * Rules.PERIOD), 0.0, 1.0)

func outcome() -> Dictionary:
	return {"reason": game.data.result, "seconds": float(game.data.tick) / 60.0}

func retry(_t: float) -> void:
	hold(&"ui_accept", true)
	hold(&"ui_accept", false)
