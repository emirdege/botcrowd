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
