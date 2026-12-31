extends BotcrowdRealtimeAdapter

const GameScript := preload("res://example/guess/bastion/game.gd")
var game: GameScript
var margin := 0.22

func start_game() -> Node:
	game = load("res://example/guess/bastion/game.gd").new()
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
	return "Bastion %d" % (level + 1)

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
	var incoming := float(a.angles[a.blocked])
	var error := angle_difference(float(a.angle), incoming)
	var tolerance := maxf(GameScript.TURN, float(a.arc) - margin * _p.care)
	if absf(error) <= tolerance:
		return Vector2.ZERO
	return Vector2(signf(error), 0.0)

func predict(seen: Variant, controls: Array, delta: float) -> Variant:
	var a: Dictionary = seen.duplicate(true)
	var ticks := 0
	for i in controls.size():
		var c: Vector2 = controls[i]
		var turn := GameScript.turn_for(c)
		var end_tick := roundi((i + 1) * delta * 60.0)
		while ticks < end_tick:
			GameScript.step(a, turn)
			ticks += 1
	return a

func imagine(seen: Variant, control: Vector2, hold_: float, seconds: float, p: Dictionary) -> float:
	var a: Dictionary = seen.duplicate(true)
	var n := maxi(1, roundi(seconds * 60.0))
	var fixed := roundi(hold_ * 60.0)
	for i in n:
		var c := control if i < fixed else decide(a, p)
		GameScript.step(a, GameScript.turn_for(c))
		if a.result == "won":
			return 1.0
		if a.result != "":
			return float(i) / n
	return 1.0

func act(control: Vector2) -> void:
	hold(&"ui_accept", false)
	var turn := GameScript.turn_for(control)
	hold(&"ui_left", turn < 0)
	hold(&"ui_right", turn > 0)

func progress() -> float:
	return clampf(float(game.s.tick) / (GameScript.COUNT * GameScript.PERIOD), 0.0, 1.0)

func outcome() -> Dictionary:
	return {"reason": game.s.result, "seconds": float(game.s.tick) / 60.0, "blocked": game.s.blocked}
