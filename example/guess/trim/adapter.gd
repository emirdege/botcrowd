extends BotcrowdRealtimeAdapter

const Game := preload("res://example/guess/trim/game.gd")
var game: Game
var margin := 42.0

func start_game() -> Node:
	game = load("res://example/guess/trim/game.gd").new()
	for arg: String in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() != 2:
			continue
		if kv[0] == "fault":
			game.fault = kv[1] == "yes"
		elif kv[0] == "margin" and kv[1].is_valid_float():
			margin = kv[1].to_float()
	return game

func level_count() -> int:
	return 6

func level_name(level: int) -> String:
	return "Crosswind %d" % (level + 1)

func begin_level(level: int, _rng: RandomNumberGenerator) -> void:
	release()
	game.prepare(level)

func state() -> String:
	return game.state

func launch(_t: float, _p: Dictionary, _rng: RandomNumberGenerator) -> void:
	game.start()

func sense() -> Variant:
	return game.live.duplicate(true)

func decide(seen: Variant, p: Dictionary) -> Vector2:
	var reserve := clampf(margin * float(p.care), 0.0, game.limit)
	var band := game.limit - reserve
	var v := float(seen.v)
	var x := float(seen.x)
	var wind := float(seen.wind)
	var braking := maxf(0.01, Game.PUSH - signf(v) * wind)
	var stop := x + v * absf(v) / (2.0 * braking)
	var ahead := x + v * 8.0 + wind * 30.0
	if maxf(stop, ahead) > band and v > -0.5:
		return Vector2.LEFT
	if minf(stop, ahead) < -band and v < 0.5:
		return Vector2.RIGHT
	if absf(x) > band * 0.6:
		var wanted := clampf(-x * 0.045, -1.5, 1.5)
		var error := wanted - v * Game.DAMP - wind
		if absf(error) > Game.PUSH * 0.5:
			return Vector2(signf(error), 0.0)
	return Vector2.ZERO

func predict(seen: Variant, controls: Array, delta: float) -> Variant:
	var s: Dictionary = seen.duplicate(true)
	var frames := 0.0
	for c: Vector2 in controls:
		frames += delta * 60.0
		while frames >= 0.999999:
			game.step(s, c)
			frames -= 1.0
	return s

func imagine(seen: Variant, control: Vector2, hold_: float, seconds: float, p: Dictionary) -> float:
	var s: Dictionary = seen.duplicate(true)
	var n := maxi(0, roundi(seconds * 60.0))
	for i in n:
		game.step(s, control if i < hold_ * 60.0 else decide(s, p))
		if s.result == "won":
			return 1.0
		if s.result != "":
			return float(i) / n
	return 1.0

func act(control: Vector2) -> void:
	hold(&"ui_left", control.x < -0.3)
	hold(&"ui_right", control.x > 0.3)

func progress() -> float:
	return clampf(float(game.live.ticks) / Game.DURATION, 0.0, 1.0)

func outcome() -> Dictionary:
	return {"reason": game.live.result, "seconds": float(game.live.ticks) / 60.0}

func retry(_t: float) -> void:
	release()
	game.prepare(game.level)
