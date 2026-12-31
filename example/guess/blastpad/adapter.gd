extends BotcrowdRealtimeAdapter

const Game := preload("res://example/guess/blastpad/game.gd")
var game: Game
var margin := 38.0

func start_game() -> Node:
	game = load("res://example/guess/blastpad/game.gd").new()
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
	return "Detonation %d" % (level + 1)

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
	if seen.left <= 0:
		return Vector2.ZERO
	var at: Vector2 = seen.at
	var mine: Vector2 = seen.mine
	var reserve := clampf(margin * float(p.care), 0.0, 800.0)
	var desired := Game.RADIUS + reserve
	var away := at - mine
	if away.length() >= desired:
		return ((at - Game.CENTER) / Game.REACH).clamp(Vector2(-1, -1), Vector2.ONE)
	var best := at
	var best_score := -INF
	var low := Game.CENTER - Game.REACH
	var high := Game.CENTER + Game.REACH
	for i in 16:
		var direction := Vector2.from_angle(TAU * i / 16.0)
		var available := 10000.0
		if absf(direction.x) > 0.0001:
			var edge_x := high.x if direction.x > 0.0 else low.x
			available = minf(available, (edge_x - mine.x) / direction.x)
		if absf(direction.y) > 0.0001:
			var edge_y := high.y if direction.y > 0.0 else low.y
			available = minf(available, (edge_y - mine.y) / direction.y)
		if available < Game.RADIUS:
			continue
		var distance := minf(desired, (available + Game.RADIUS) * 0.5)
		var target := (mine + direction * distance).clamp(low, high)
		var travel := at.distance_to(target)
		var clearance := target.distance_to(mine) - Game.RADIUS
		var score := minf(clearance, reserve) * 0.4 - travel - target.distance_to(Game.CENTER) * 0.08
		if score > best_score:
			best_score = score
			best = target
	return ((best - Game.CENTER) / Game.REACH).clamp(Vector2(-1, -1), Vector2.ONE)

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
	var point := game.screen_point(control)
	if not _down:
		press(point)
	else:
		drag(point)

func progress() -> float:
	return clampf(float(game.live.ticks) / Game.DURATION, 0.0, 1.0)

func outcome() -> Dictionary:
	return {"reason": game.live.result, "seconds": float(game.live.ticks) / 60.0}

func retry(_t: float) -> void:
	release()
	game.prepare(game.level)
