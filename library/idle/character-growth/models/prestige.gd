extends "res://library/idle/character-growth/models/generators.gd"
## The same income sources, but the player can start over for a permanent bonus.

const PER_LEVEL := 0.01        # +1% for each prestige level, as in Cookie Clicker
const FIRST_LEVEL := 1.0e4     # Cookie Clicker uses 1e12; this small model earns far less
const WORTH_IT := 1.0          # start over when it at least doubles the bonus

var earned := 0.0

func earn(amount: float) -> void:
	super(amount)
	earned += amount

func _next_bonus() -> float:
	return 1.0 + PER_LEVEL * floorf(pow(earned / FIRST_LEVEL, 1.0 / 3.0))

func choices() -> Array[Dictionary]:
	var gain := _next_bonus() / bonus - 1.0
	if gain >= WORTH_IT:
		return [{"id": "prestige", "price": 0.0, "gain": gain}]
	return super()

func take(id: Variant) -> void:
	if id is String:
		bonus = _next_bonus()
		highlights += 1
		start()
	else:
		super(id)
