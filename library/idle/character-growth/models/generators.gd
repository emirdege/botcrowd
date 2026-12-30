extends "res://addons/botcrowd/growth.gd"
## Many things to level up. Each costs a little more every time and earns a steady income.

const COST_GROWTH := 1.15      # Cookie Clicker's value; AdVenture Capitalist's lemonade stand uses 1.07
const MILESTONES := [25, 50, 100, 150, 200, 250, 300, 400]   # each one doubles that source
const AWAY_LIMIT := 12.0 * 3600.0
const COUNT := 8

var owned: Array[int] = []
var bonus := 1.0
var away := 0.0

func start() -> void:
	owned.resize(COUNT)
	owned.fill(0)
	owned[0] = 1
	money = 0.0

func _each(i: int) -> float:
	return pow(7.0, i) * pow(2.0, MILESTONES.filter(func(m: int) -> bool: return owned[i] >= m).size())

func _price(i: int) -> float:
	return 10.0 * pow(11.0, i) * pow(COST_GROWTH, owned[i])

func power() -> float:
	var sum := 0.0
	for i in COUNT:
		sum += owned[i] * _each(i)
	return sum * bonus

func pass_time(seconds: float, online: bool) -> void:
	if online:
		away = 0.0
	else:
		seconds = clampf(AWAY_LIMIT - away, 0.0, seconds)
		away += seconds
	earn(power() * seconds)

func earn(amount: float) -> void:
	money += amount

func choices() -> Array[Dictionary]:
	var now := power()
	var list: Array[Dictionary] = []
	for i in COUNT:
		if i == 0 or owned[i - 1] > 0:
			var before := owned[i] * _each(i)
			owned[i] += 1
			var after := owned[i] * _each(i)
			owned[i] -= 1
			list.append({"id": i, "price": _price(i), "gain": (after - before) * bonus / now})
	return list

func take(id: Variant) -> void:
	owned[id] += 1
	if owned[id] == 1 or owned[id] in MILESTONES:
		highlights += 1
