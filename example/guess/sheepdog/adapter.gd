extends BotcrowdRealtimeAdapter

const Rules := preload("res://example/guess/sheepdog/game.gd")

var game: Node
var fault: bool = false
var margin: float = 24.0

func start_game() -> Node:
	for arg in OS.get_cmdline_user_args():
		var pair: PackedStringArray = arg.split("=", true, 1)
		if pair.size() == 2:
			if pair[0] == "fault":
				fault = pair[1] == "yes"
			elif pair[0] == "margin" and pair[1].is_valid_float():
				margin = maxf(0.0, pair[1].to_float())
	game = load("res://example/guess/sheepdog/game.gd").new()
	return game

func level_count() -> int:
	return 6

func level_name(level: int) -> String:
	return "Pasture %d" % (level + 1)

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
	var index: int = q.round
	var sheep: Vector2 = q.sheep
	var wind: Vector2 = q.winds[index]
	var start: Vector2 = q.starts[index]
	var reserve: float = clampf(margin * float(p.care), 0.0, q.room)
	var target: Vector2 = start.normalized() * (float(q.room) - reserve)
	var wanted: Vector2 = ((target - sheep) * 3.4 - wind).limit_length(135.0)
	var dog: Vector2
	if wanted.length() < 0.1:
		dog = sheep + Vector2(155.0, 0.0)
	else:
		dog = sheep - wanted.normalized() * (150.0 - wanted.length() * 0.5)
	return (dog / Rules.PAD).clamp(Vector2(-1, -1), Vector2.ONE)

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
	var point: Vector2 = Rules.CENTER + control * Rules.PAD
	if not _down:
		press(point)
	else:
		drag(point)

func progress() -> float:
	return clampf(float(game.s.time) / (Rules.ROUND_TIME * Rules.COUNT), 0.0, 1.0)

func outcome() -> Dictionary:
	return {"reason": game.s.reason, "seconds": game.s.time, "penned": game.s.round}

func retry(_t: float) -> void:
	release()
	hold(&"ui_accept", true)
	hold(&"ui_accept", false)
