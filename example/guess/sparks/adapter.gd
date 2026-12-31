extends BotcrowdRealtimeAdapter

const Rules := preload("res://example/guess/sparks/game.gd")
var game: Rules
var margin: float = 24.0

func start_game() -> Node:
	game = load("res://example/guess/sparks/game.gd").new()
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
	var spot: Vector2 = s.spots[s.index]
	var reserve := clampf(margin * float(p.care), 0.0, s.radius)
	var slack: float = s.radius - reserve
	var offset: Vector2 = s.hand - spot
	var target := spot + offset.limit_length(slack)
	return ((target - Rules.CENTER) / Rules.RANGE).clamp(Vector2(-1, -1), Vector2.ONE)

func predict(seen: Variant, controls: Array, _delta: float) -> Variant:
	var s: Dictionary = seen.duplicate(true)
	for c: Vector2 in controls:
		Rules.step(s, Rules.CENTER + c * Rules.RANGE)
	return s

func imagine(seen: Variant, control: Vector2, hold_time: float, seconds: float, p: Dictionary) -> float:
	var s: Dictionary = seen.duplicate(true)
	var n := maxi(1, roundi(seconds * 60.0))
	for i in n:
		var c := control if i < hold_time * 60.0 else decide(s, p)
		Rules.step(s, Rules.CENTER + c * Rules.RANGE)
		if s.result == "won":
			return 1.0
		if s.result != "":
			return float(i) / n
	return 1.0

func act(control: Vector2) -> void:
	var at := (Rules.CENTER + control * Rules.RANGE) * game.scale
	if not _down:
		press(at)
	else:
		drag(at)

func progress() -> float:
	return clampf(float(game.data.tick) / (Rules.COUNT * Rules.PERIOD), 0.0, 1.0)

func outcome() -> Dictionary:
	return {"reason": game.data.result, "seconds": float(game.data.tick) / 60.0, "cooling": game.data.cool}

func retry(_t: float) -> void:
	hold(&"ui_accept", true)
	hold(&"ui_accept", false)
