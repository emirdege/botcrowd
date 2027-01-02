extends "adapter.gd"
## The harbour with a recipe in the shop. dish=never: nobody ever gets what the dish needs. dish=nothing: it can be cooked once a day
## and is worth nothing. dish=good: it earns. For check.gd: only the second one is a product that helps nobody.

var recipe := false
var cooked := -1

func new_player(rng: RandomNumberGenerator) -> void:
	super(rng)
	recipe = false
	cooked = -1

func actions() -> Array:
	var list := super()
	if not recipe:
		list.append({"id": "buy:recipe", "kind": "buy", "pay": "coins", "price": 40.0, "opens": ["cook"]})
	list.append({"id": "cook", "kind": "sell", "open": recipe and cooked != game.today and options.get("dish", "") != "never"})
	return list

func act(id: String, skill: Dictionary, rng: RandomNumberGenerator) -> bool:
	if id == "buy:recipe":
		if recipe or game.coins < 40.0:
			return false
		game.coins -= 40.0
		recipe = true
		return true
	if id == "cook":
		if not recipe or cooked == game.today or options.get("dish", "") == "never":
			return false
		cooked = game.today
		game.coins += 30.0 if options.get("dish", "") == "good" else 0.0
		return true
	return super(id, skill, rng)

func state() -> Variant: return [super(), recipe, cooked == game.today]
