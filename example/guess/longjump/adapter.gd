extends BotcrowdRealtimeAdapter

const Game := preload("res://example/guess/longjump/game.gd")
var game: Game
var margin := 44.0

func start_game() -> Node:
	game = load("res://example/guess/longjump/game.gd").new()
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
	return "Fissures %d" % (level + 1)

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
	if seen.air > 0 or seen.held:
		return Vector2.ZERO
	for gap: Vector2 in game.holes:
		if gap.y <= seen.x:
			continue
		var room := Game.SPEED * Game.AIR - (gap.y - gap.x)
		var reserve := clampf(margin * float(p.care), 0.0, room * 0.5)
		if gap.x - float(seen.x) <= reserve:
			return Vector2.UP
		break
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
	hold(&"ui_accept", control.y < -0.5)

func progress() -> float:
	return clampf(float(game.live.x) / Game.FINISH, 0.0, 1.0)

func outcome() -> Dictionary:
	return {"reason": game.live.result, "seconds": float(game.live.ticks) / 60.0}

func retry(_t: float) -> void:
	release()
	game.prepare(game.level)
