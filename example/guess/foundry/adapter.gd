extends BotcrowdRealtimeAdapter

const Rules := preload("res://example/guess/foundry/game.gd")
var game: Rules
var margin: float = 32.0

func start_game() -> Node:
	game = load("res://example/guess/foundry/game.gd").new()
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
	var s: Dictionary = game.data.duplicate(true)
	var side := Rules.visible_side(s)
	var visible: Array[int] = []
	for i in Rules.COUNT:
		visible.append(side if i == s.index else 0)
	s.vents = visible
	return s

func decide(seen: Variant, p: Dictionary) -> Vector2:
	var s: Dictionary = seen
	var side := Rules.visible_side(s)
	var reserve := clampf(margin * float(p.care), 0.0, 85.0)
	var target := 480.0 + side * (90.0 + reserve)
	var stop: float = s.x
	var speed: float = s.vx
	while absf(speed) > 0.01:
		speed = move_toward(speed, 0.0, Rules.BRAKE)
		stop += speed
	var error := target - stop
	if absf(error) <= 3.0:
		return Vector2.ZERO
	return Vector2(signf(error), 0.0)

func _advance(s: Dictionary, c: Vector2) -> void:
	if s.result != "":
		return
	var unknown: bool = s.vents[s.index] == 0
	if unknown and int(s.tick) % Rules.PERIOD == Rules.PERIOD - 1:
		s.result = "unknown"
		return
	Rules.step(s, c.x)

func predict(seen: Variant, controls: Array, _delta: float) -> Variant:
	var s: Dictionary = seen.duplicate(true)
	for c: Vector2 in controls:
		_advance(s, c)
		if s.result != "":
			break
	return s

func imagine(seen: Variant, control: Vector2, hold_time: float, seconds: float, p: Dictionary) -> float:
	var s: Dictionary = seen.duplicate(true)
	var n := maxi(1, roundi(seconds * 60.0))
	for i in n:
		var c := control if i < hold_time * 60.0 else decide(s, p)
		_advance(s, c)
		if s.result == "won" or s.result == "unknown":
			return 1.0
		if s.result != "":
			return float(i) / n
	return 1.0

func act(control: Vector2) -> void:
	hold(&"ui_left", control.x < -0.3)
	hold(&"ui_right", control.x > 0.3)

func progress() -> float:
	return clampf(float(game.data.tick) / (Rules.COUNT * Rules.PERIOD), 0.0, 1.0)

func outcome() -> Dictionary:
	return {"reason": game.data.result, "seconds": float(game.data.tick) / 60.0, "vents": game.data.index}

func retry(_t: float) -> void:
	hold(&"ui_accept", true)
	hold(&"ui_accept", false)
