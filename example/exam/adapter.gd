extends "res://example/botcrowd_adapter.gd"
## Eight levels from a seed that people can finish, and at most one fault in one of them. Options, given to run.gd:
##   exam=1   fault=impossible   severity=1 to 3 (1 is the least obvious)   place=0 to 7
## The same exam= without fault= gives the healthy twin: everything else is the same.

const Game := preload("res://example/exam/game.gd")
var o := {"exam": "1", "fault": "", "severity": "1", "place": "0", "shop": "", "margin": ""}

func start_game() -> Node:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2 and o.has(kv[0]):
			o[kv[0]] = kv[1]
	game = load("res://example/game.tscn").instantiate()
	game.set_script(Game)
	game.levels = levels(int(o.exam))
	if o.shop == "closed":
		game.price = 1000      # more coins than there are: only money buys a shield, with and without the mistake
	break_it(game, o.fault, int(o.severity) - 1, int(o.place))
	return game

## Before the first level the player takes the high or the low road. Healthy: each is easier on some levels.
func choices() -> Array:
	return [{"id": "road", "what": "the road", "options": ["high", "low"]}]

func choose(_id: String, option: String) -> void:
	if option == "low":
		var roads := low_road(int(o.exam), int(o.severity) - 1 if o.fault == "fake_choice" else -1)
		for l in game.levels.size():
			for w: Array in game.levels[l][1]:
				w[2] *= roads[l]

## How much wider the gaps of the low road are, for each level. severity -1: a real choice. Otherwise a false one, by turns:
## it changes nothing (nothing at all, or 1 or 2 percent), it is always the easier road, it is always the harder one.
static func low_road(seed_: int, severity: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ + 7
	var out := []
	for l in 8:
		var by := rng.randf_range(0.18, 0.32)
		if severity < 0:
			out.append(1.0 + by if (l + seed_) % 2 == 0 else 1.0 / (1.0 + by))
		elif seed_ % 3 == 0:
			out.append(1.0 + rng.randf_range(-0.01, 0.01) * (2 - severity))
		else:
			var better: float = 1.0 + [0.12, 0.2, 0.35][severity] * rng.randf_range(0.8, 1.2)
			out.append(better if seed_ % 3 == 1 else 1.0 / better)
	return out

## Gaps get narrower from level to level. The way between two gaps is always short enough to be flown.
static func levels(seed_: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var out := []
	for l in 8:
		var walls := []
		var middle := 270.0
		for w in 5:
			middle = clampf(middle + rng.randf_range(-130.0, 130.0), 130.0, 410.0)
			walls.append([480.0 + w * 310.0, middle, 185.0 - l * 13.0 + rng.randf_range(-8.0, 8.0)])
		out.append(["Level %d" % (l + 1), walls])
	return out

## margin=10: how far from the edge of a gap the author of this adapter wants to stay, in pixels. A guess, as in every
## adapter. Without it the plane aims for the middle.
func decide(seen: Variant, p: Dictionary) -> Vector2:
	if o.margin == "":
		return super(seen, p)
	for w: Array in walls():
		if w[0] + Flight.WALL > seen.x:
			var room := maxf(0.0, w[2] * 0.5 - Flight.RADIUS - float(o.margin) * p.care)
			var target := clampf(seen.y, w[1] - room, w[1] + room)
			return Vector2(0, clampf((seen.y + seen.vy * 0.15 - target) / 30.0, -1.0, 1.0))
	return super(seen, p)

func economy() -> BotcrowdEconomy:
	var e := MoneyShop.new()
	e.game = game
	return e

class MoneyShop extends BotcrowdEconomy:
	var game: Node
	func coins() -> int: return game.coins
	func offers() -> Array[Dictionary]:
		return [{"id": "shield", "pay": "coins", "price": game.price, "helps": "power"}, {"id": "shield_now", "pay": "money", "price": 0.99, "helps": "power"}]
	func buy(id: String) -> bool:
		if id == "shield":
			return game.buy_shield()
		game.shields += 1
		return true

static func break_it(game_: Node, fault: String, severity: int, place: int) -> void:
	var walls: Array = game_.levels[place][1]
	match fault:
		"impossible":
			_block(walls, [20.0, 50.0, 100.0][severity])
		"pay_wall":
			_block(walls, [-25.0, -10.0, 40.0][severity])
		"jump":
			for w: Array in walls:
				w[2] *= [0.7, 0.6, 0.5][severity]
		"too_easy":
			for w: Array in walls:
				w[1] = lerpf(w[1], 270.0, [0.5, 0.8, 1.0][severity])
				w[2] *= [1.5, 2.0, 2.5][severity]
		"stuck":
			game_.sticks_at = place
			game_.sticks = [0.1, 0.4, 1.0][severity]

## Moves the last two walls so that the plane would have to climb `over` pixels more than it can between them. Below zero: it just can.
static func _block(walls: Array, over: float) -> void:
	walls[3][1] = 400.0
	walls[4][1] = 140.0
	walls[4][0] = walls[3][0] + between(walls[3], walls[4], over)

## The distance at which the climb needed is `over` more than the climb that is possible. See flight.gd: the plane moves SPEED
## ahead and at most MAX_CLIMB up or down in a second, and a wall touches it for half its width and the radius on each side.
static func between(a: Array, b: Array, over: float) -> float:
	var need: float = absf(a[1] - b[1]) - (a[2] * 0.5 - Flight.RADIUS) - (b[2] * 0.5 - Flight.RADIUS)
	return (need - over) * Flight.SPEED / Flight.MAX_CLIMB + Flight.WALL + 2.0 * Flight.RADIUS
