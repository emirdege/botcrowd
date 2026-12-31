extends BotcrowdRealtimeAdapter

const Rules := preload("res://example/guess/squash/game.gd")
var game: Rules
var margin: float = 30.0

func start_game() -> Node:
	game = load("res://example/guess/squash/game.gd").new()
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
	var remaining := Rules.LEG * 2 - int(s.tick) % (Rules.LEG * 2)
	var landing := Rules.reflect_y(s.y + s.vy * remaining)
	var reserve := clampf(margin * float(p.care), 0.0, s.radius)
	var slack: float = s.radius - reserve
	var target := clampf(s.paddle, landing - slack, landing + slack)
	return Vector2(0.0, clampf((target - 270.0) / 210.0, -1.0, 1.0))

func predict(seen: Variant, controls: Array, _delta: float) -> Variant:
	var s: Dictionary = seen.duplicate(true)
	for c: Vector2 in controls:
		Rules.step(s, 270.0 + c.y * 210.0)
	return s

func imagine(seen: Variant, control: Vector2, hold_time: float, seconds: float, p: Dictionary) -> float:
	var s: Dictionary = seen.duplicate(true)
	var n := maxi(1, roundi(seconds * 60.0))
	for i in n:
		var c := control if i < hold_time * 60.0 else decide(s, p)
		Rules.step(s, 270.0 + c.y * 210.0)
		if s.result == "won":
			return 1.0
		if s.result != "":
			return float(i) / n
	return 1.0

func act(control: Vector2) -> void:
	var at := Vector2(110.0, 270.0 + control.y * 210.0) * game.scale
	if not _down:
		press(at)
	else:
		drag(at)

func progress() -> float:
	return clampf(float(game.data.tick) / (Rules.HITS * Rules.LEG * 2), 0.0, 1.0)

func outcome() -> Dictionary:
	return {"reason": game.data.result, "seconds": float(game.data.tick) / 60.0, "returns": game.data.hits}

func retry(_t: float) -> void:
	hold(&"ui_accept", true)
	hold(&"ui_accept", false)
