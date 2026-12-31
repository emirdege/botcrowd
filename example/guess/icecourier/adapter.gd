extends BotcrowdRealtimeAdapter

const Rules := preload("res://example/guess/icecourier/game.gd")

var game: Node
var fault: bool = false
var margin: float = 32.0

func start_game() -> Node:
	for arg in OS.get_cmdline_user_args():
		var pair: PackedStringArray = arg.split("=", true, 1)
		if pair.size() == 2:
			if pair[0] == "fault":
				fault = pair[1] == "yes"
			elif pair[0] == "margin" and pair[1].is_valid_float():
				margin = maxf(0.0, pair[1].to_float())
	game = load("res://example/guess/icecourier/game.gd").new()
	return game

func level_count() -> int:
	return 6

func level_name(level: int) -> String:
	return "Frozen lake %d" % (level + 1)

func begin_level(level: int, _rng: RandomNumberGenerator) -> void:
	release()
	game.setup(level, fault)

func state() -> String:
	return game.s.state

func launch(_t: float, _p: Dictionary, _rng: RandomNumberGenerator) -> void:
	hold(&"ui_accept", true)
	hold(&"ui_accept", false)

func sense() -> Variant:
	return game.s.duplicate(true)

func decide(seen: Variant, p: Dictionary) -> Vector2:
	var q: Dictionary = seen
	if q.state != "playing":
		return Vector2.ZERO
	var target: Vector2 = q.route[int(q.index)]
	var pos: Vector2 = q.pos
	var velocity: Vector2 = q.velocity
	var reserve: float = clampf(margin * float(p.care), 0.0, q.room)
	var free_radius: float = float(q.room) - reserve
	var stop: Vector2 = pos + velocity * (velocity.length() / (2.0 * Rules.BRAKE))
	var error: Vector2 = target - stop
	if error.length() <= free_radius + 2.0:
		return Vector2.ZERO
	var distance: float = maxf(0.0, error.length() - free_radius)
	var wanted: Vector2 = error.normalized() * minf(Rules.SPEED, sqrt(2.0 * Rules.BRAKE * distance))
	var correction: Vector2 = wanted - velocity * 0.4
	if correction.length() < 8.0:
		return Vector2.ZERO
	return correction.normalized()

func predict(seen: Variant, controls: Array, delta: float) -> Variant:
	var q: Dictionary = seen.duplicate(true)
	for c: Vector2 in controls:
		Rules.step(q, c, delta)
	return q

func imagine(seen: Variant, control: Vector2, hold_: float, seconds: float, p: Dictionary) -> float:
	var q: Dictionary = seen.duplicate(true)
	var n: int = maxi(1, ceili(seconds * 60.0))
	for i in range(n):
		var c: Vector2 = control if float(i) / 60.0 < hold_ else decide(q, p)
		Rules.step(q, c, 1.0 / 60.0)
		if q.state == "lost":
			return float(i) / float(n)
		if q.state == "won":
			return 1.0
	return 1.0

func act(control: Vector2) -> void:
	hold(&"ui_left", control.x < -0.3)
	hold(&"ui_right", control.x > 0.3)
	hold(&"ui_up", control.y < -0.3)
	hold(&"ui_down", control.y > 0.3)

func progress() -> float:
	return clampf(float(game.s.time) / (Rules.COUNT * Rules.PERIOD), 0.0, 1.0)

func outcome() -> Dictionary:
	return {"reason": game.s.reason, "seconds": game.s.time, "parcels": game.s.index}

func retry(_t: float) -> void:
	release()
	hold(&"ui_accept", true)
	hold(&"ui_accept", false)
