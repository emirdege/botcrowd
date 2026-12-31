extends BotcrowdRealtimeAdapter
## Shows the bots how to play example/game.tscn. Use this as a pattern for your own real-time game.
const Flight := preload("res://example/flight.gd")
const FINGER := Vector2(480, 400)
var game: Node

func start_game() -> Node:
	game = load("res://example/game.tscn").instantiate()
	return game

func level_count() -> int: return game.levels.size()
func level_name(l: int) -> String: return game.levels[l][0]
func begin_level(l: int, _rng: RandomNumberGenerator) -> void: game.start_level(l)
func state() -> String: return game.state

func launch(t: float, _p: Dictionary, _rng: RandomNumberGenerator) -> void:
	if t > 0.3 and not _down:
		press(FINGER)

func sense() -> Variant: return game.plane.copy()

## Aim for the middle of the next gap, allowing for the speed the plane already has.
func decide(seen: Variant, _p: Dictionary) -> Vector2:
	var target := 270.0
	for w: Array in walls():
		if w[0] + Flight.WALL > seen.x:
			target = w[1]
			break
	return Vector2(0, clampf((seen.y + seen.vy * 0.15 - target) / 30.0, -1.0, 1.0))

func predict(seen: Variant, controls: Array, _delta: float) -> Variant:
	var c: Variant = seen.copy()
	for u: Vector2 in controls:
		c.step([[1e9, 270, 540]], u.y > 0.0)
	return c

func imagine(seen: Variant, control: Vector2, hold: float, seconds: float, p: Dictionary) -> float:
	var c: Variant = seen.copy()
	var n := roundi(seconds / Flight.STEP)
	for i in n:
		c.step(walls(), (control if i < hold / Flight.STEP else decide(c, p)).y > 0.0)
		if c.result == "won":
			break
		if c.result != "":
			return float(i) / n
	return 1.0

func act(control: Vector2) -> void:
	if control.y > 0.0 and not _down:
		press(FINGER)
	elif control.y <= 0.0:
		release()

func progress() -> float: return clampf(game.plane.x / Flight.length(walls()), 0.0, 1.0)
func outcome() -> Dictionary: return {"reason": game.plane.result, "seconds": snappedf(game.plane.steps / 60.0, 0.01)}

func retry(t: float) -> void:
	if t > 0.5 and not _down:
		press(FINGER)
	elif t > 0.6:
		release()

func walls() -> Array: return game.levels[game.level][1]

# ---- only if the report and try.gd should name values to change ----
## What the maker of these levels could change. Used by the report and by try.gd.
func knobs(level: int) -> Array:
	var walls: Array = game.levels[level][1]
	var gap := 0.0
	var apart := 1e9
	var shift := 0.0
	for i in walls.size():
		gap += float(walls[i][2]) / walls.size()
		if i > 0:
			apart = minf(apart, walls[i][0] - walls[i - 1][0])
			shift = maxf(shift, absf(walls[i][1] - walls[i - 1][1]))
	return [
		{"id": "gap", "what": "the width of the gaps", "value": gap, "unit": "px", "min": 60.0, "max": 500.0, "step": 1.0, "easier": 1},
		{"id": "apart", "what": "the smallest distance between two walls", "value": apart, "unit": "px", "min": apart, "max": 500.0, "step": 1.0, "easier": 1},
		{"id": "shift", "what": "the largest climb from one gap to the next", "value": shift, "unit": "px", "min": 0.0, "max": shift, "step": 1.0, "easier": -1},
	]

func turn(level: int, id: String, value: float) -> void:
	var walls: Array = game.levels[level][1]
	var now: float = knobs(level).filter(func(k: Dictionary) -> bool: return k.id == id)[0].value
	for i in walls.size():
		if id == "gap":
			walls[i][2] *= value / now
		elif i > 0 and id == "apart":
			var more: float = maxf(0.0, value - (walls[i][0] - walls[i - 1][0]))
			for w: Array in walls.slice(i):
				w[0] += more
		elif i > 0:
			walls[i][1] = clampf(walls[i][1], walls[i - 1][1] - value, walls[i - 1][1] + value)

# ---- only for mode=journey: what the game sells ----
func new_player(_rng: RandomNumberGenerator) -> void: game.new_save()

func economy() -> BotcrowdEconomy:
	var e := Shop.new()
	e.game = game
	return e

## The game itself sells only the shield. The ad and the coin packs are made up to show how they are written.
## In your own game list only what the shop really offers.
class Shop extends BotcrowdEconomy:
	var game: Node
	var ad_level := -1       # one ad for each level

	func coins() -> int: return game.coins

	func offers() -> Array[Dictionary]:
		var l: Array[Dictionary] = [
			{"id": "shield", "pay": "coins", "price": game.SHIELD_PRICE, "helps": "power"},
			{"id": "pack_100", "pay": "money", "price": 0.99, "helps": "coins", "gives": 100},
			{"id": "pack_600", "pay": "money", "price": 4.99, "helps": "coins", "gives": 600},
		]
		if ad_level != game.level:
			l.append({"id": "shield_ad", "pay": "ad", "helps": "power"})
		return l

	func buy(id: String) -> bool:
		match id:
			"shield": return game.buy_shield()
			"pack_100": game.coins += 100
			"pack_600": game.coins += 600
			"shield_ad":
				ad_level = game.level
				game.shields += 1
		return true
