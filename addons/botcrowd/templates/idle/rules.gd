extends RefCounted
## The rules of a small idle game about a tea garden, without any drawing.

## Each building costs GROWTH times more than the one before it. Bought once, it earns for ever.
const BUILDINGS := [
	{"id": "Tea bush", "price": 10.0, "earns": 0.2},
	{"id": "Drying rack", "price": 150.0, "earns": 1.5},
	{"id": "Tea house", "price": 4000.0, "earns": 12.0},
	{"id": "River boat", "price": 120000.0, "earns": 90.0},
	{"id": "Mountain farm", "price": 5000000.0, "earns": 700.0},
	{"id": "Night market", "price": 250000000.0, "earns": 6000.0},
	{"id": "Glass house", "price": 12000000000.0, "earns": 45000.0},
	{"id": "Tea train", "price": 600000000000.0, "earns": 350000.0},
	{"id": "Sky garden", "price": 30000000000000.0, "earns": 2800000.0},
]
const GROWTH := 1.15
const AWAY_HOURS := 4.0        # so long the garden works while nobody looks
const BOOST_SECONDS := 1800.0  # an ad doubles everything for so long
var buildings: Array = BUILDINGS.duplicate(true)
var owned := {}
var coins := 10.0
var all_time := 0.0
var boost := 0.0               # seconds left
var twice := false             # the one thing that costs real money: everything twice, for ever

func price(id: String) -> float:
	for b: Dictionary in buildings:
		if b.id == id:
			return ceilf(b.price * pow(GROWTH, owned.get(id, 0)))
	return INF

func income() -> float:
	var sum := 0.0
	for b: Dictionary in buildings:
		sum += b.earns * owned.get(b.id, 0)
	return sum * (2.0 if twice else 1.0)

## Shown as soon as half of its first price was ever earned.
func visible(id: String) -> bool:
	for b: Dictionary in buildings:
		if b.id == id:
			return all_time * 2.0 >= b.price or b.price <= 10.0
	return false

func buy(id: String) -> bool:
	if not visible(id) or coins < price(id):
		return false
	coins -= price(id)
	owned[id] = owned.get(id, 0) + 1
	return true

func pick() -> void:
	_earn(1.0 + income() * 0.02)

func pass_time(seconds: float, watching: bool) -> void:
	var works := seconds if watching else minf(seconds, AWAY_HOURS * 3600.0)
	_earn(income() * (works + minf(boost, works)))
	boost = maxf(0.0, boost - seconds)

func _earn(n: float) -> void:
	coins += n
	all_time += n
