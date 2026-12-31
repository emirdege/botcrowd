extends BotcrowdRealtimeAdapter

const Game := preload("res://example/guess/laststop/game.gd")
var game: Game
var margin := 40.0

func start_game() -> Node:
	game = load("res://example/guess/laststop/game.gd").new()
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
	return "Express %d" % (level + 1)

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
	var reserve := clampf(margin * float(p.care), 0.0, game.half_zone)
	var gear := float(seen.gear)
	var stop := float(seen.x) + gear * (gear - 1.0) * Game.UNIT * 0.5
	var target := float(seen.goal) + game.half_zone - reserve
	var next_gear := minf(Game.MAX_GEAR, gear + 1.0)
	var coast_stop := float(seen.x) + next_gear * (next_gear + 1.0) * Game.UNIT * 0.5
	if stop >= target - 0.0001:
		return Vector2.DOWN
	if coast_stop > float(seen.goal) + game.half_zone:
		return Vector2.DOWN
	if seen.brake and stop >= float(seen.goal) - game.half_zone + reserve - 0.0001:
		return Vector2.DOWN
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
	hold(&"ui_down", control.y > 0.3)

func progress() -> float:
	if game.live.result == "won":
		return 1.0
	return clampf(float(game.live.x) / (game.stations[-1] + game.half_zone), 0.0, 1.0)

func outcome() -> Dictionary:
	return {"reason": game.live.result, "seconds": float(game.live.ticks) / 60.0, "stops": game.live.station}

func retry(_t: float) -> void:
	release()
	game.prepare(game.level)
