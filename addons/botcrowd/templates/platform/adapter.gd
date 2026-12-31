extends BotcrowdRealtimeAdapter
## A platform game, or anything else in which a figure runs and jumps in Godot's own physics.
## Copy this file and change the lines marked with "YOURS".

const Player := preload("player.gd")      # YOURS: the script with speed, jump and gravity
const FLOOR := 520.0
var game: Node

func start_game() -> Node:
	game = load(get_script().resource_path.get_base_dir().path_join("game.tscn")).instantiate()      # YOURS: your scene
	return game

func level_count() -> int:
	return game.levels.size()      # YOURS

func begin_level(level: int, _rng: RandomNumberGenerator) -> void:
	game.start(level)      # YOURS

## "ready", "playing", "won" or "lost"
func state() -> String:
	return game.state      # YOURS

## What the player sees now. New numbers each time, never the node itself: a node would go on changing.
func sense() -> Variant:
	return {"at": game.player.position, "speed": game.player.velocity, "floor": game.player.is_on_floor()}      # YOURS

## What a perfect player would do: x to run, y below 0 to jump.
func decide(seen: Variant, p: Dictionary) -> Vector2:
	var danger := INF
	for g: Array in game.levels[game.level].ground:      # YOURS: the next edge or obstacle in front of the figure
		if g[1] > seen.at.x and g[1] < game.levels[game.level].flag:
			danger = minf(danger, g[1])
	for x: float in game.levels[game.level].spikes:
		if x + 20 > seen.at.x:
			danger = minf(danger, x - 30)
	return Vector2(1.0, -1.0 if danger - seen.at.x < 45.0 * p.care else 0.0)      # p.care: other distances are tried too

## Turns the wish into keys. The bot's hand shakes, so do not react to small values.
func act(control: Vector2) -> void:
	hold(&"ui_right", control.x > 0.3)      # YOURS: the names of your input actions
	hold(&"ui_left", control.x < -0.3)
	hold(&"ui_accept", control.y < -0.5)

## Where the figure will be after these controls. The bot needs it because its hand answers late.
func predict(seen: Variant, controls: Array, delta: float) -> Variant:
	var s: Dictionary = seen.duplicate()
	for c: Vector2 in controls:
		_step(s, c, delta)
	return s

## What if I hold this and then go on as planned? Share of the time that the figure survives.
func imagine(seen: Variant, control: Vector2, hold_: float, seconds: float, p: Dictionary) -> float:
	var s: Dictionary = seen.duplicate()
	var steps := int(seconds * 30.0)
	for i in steps:
		_step(s, control if i < hold_ * 30.0 else decide(s, p), 1.0 / 30.0)
		if s.at.x > game.levels[game.level].flag:      # YOURS: how it ends well. Without this the bot fears what comes after the end
			return 1.0
		if s.at.y > FLOOR + 60:      # YOURS: how it ends badly
			return float(i) / steps
		for x: float in game.levels[game.level].spikes:
			if absf(s.at.x - x) < 30 and s.at.y > FLOOR - 45:
				return float(i) / steps
	return 1.0

## The figure's own movement in short, without the physics engine. Exact enough for half a second.
func _step(s: Dictionary, c: Vector2, delta: float) -> void:
	s.speed.y += Player.GRAVITY * delta
	if s.floor and c.y < -0.5:
		s.speed.y = -Player.JUMP
	s.at += Vector2((1.0 if c.x > 0.3 else -1.0 if c.x < -0.3 else 0.0) * Player.SPEED, s.speed.y) * delta
	s.floor = false
	for g: Array in game.levels[game.level].ground:
		var top: float = FLOOR - g[2] - Player.SIZE.y / 2
		if s.at.x > g[0] - 18 and s.at.x < g[1] + 18 and s.at.y >= top and s.at.y < top + 30 and s.speed.y >= 0.0:
			s.at.y = top
			s.speed.y = 0.0
			s.floor = true

func progress() -> float:
	return clampf(game.player.position.x / game.levels[game.level].flag, 0.0, 1.0)      # YOURS

func outcome() -> Dictionary:
	return {"reason": game.reason, "seconds": snappedf(game.time, 0.01)}      # YOURS

func retry(t: float) -> void:
	hold(&"ui_accept", t > 0.5 and t < 0.6)      # YOURS: how a player starts again

func new_player(_rng: RandomNumberGenerator) -> void: pass      # YOURS: an empty save, if the game has one

# ---- optional: what the report and try.gd may suggest to change ----
func knobs(level: int) -> Array:
	var widest := 0.0
	var ground: Array = game.levels[level].ground
	for i in range(1, ground.size()):
		widest = maxf(widest, ground[i][0] - ground[i - 1][1])
	return [{"id": "hole", "what": "the widest hole in the ground", "value": widest, "unit": "px", "min": 20, "max": 400, "step": 1, "easier": -1}]

func turn(level: int, id: String, value: float) -> void:
	var ground: Array = game.levels[level].ground
	for i in range(1, ground.size()):
		if id == "hole" and (ground[i][0] - ground[i - 1][1] > value or ground[i][0] - ground[i - 1][1] == knobs(level)[0].value):
			ground[i][0] = ground[i - 1][1] + value
