extends "res://addons/botcrowd/growth.gd"
## Gear drops at random from boxes. Better boxes cost gold, and boxes run out for the day.

const SLOTS := 10              # as in Legend of Mushroom
const BOXES_A_DAY := 150
const BOXES_PER_MINUTE := 2.0  # extra boxes from bosses while playing
const SECONDS_TO_OPEN := 2.0
const TIER_GAIN := 1.6         # each rarity is 60% stronger
const BOX_PRICE := 2.2

var gear: Array[float] = []
var best_tier := 0
var level := 1                 # rises with experience from sold gear
var experience := 0.0
var box_level := 1
var boxes := 0.0

func start() -> void:
	gear.resize(SLOTS)
	gear.fill(1.0)

func power() -> float:
	var sum := 0.0
	for g in gear:
		sum += g
	return sum / SLOTS

func new_day() -> void:
	boxes += BOXES_A_DAY

func pass_time(seconds: float, online: bool) -> void:
	if not online:
		return   # boxes only open while the game is open
	boxes += BOXES_PER_MINUTE * seconds / 60.0
	for i in int(minf(seconds / SECONDS_TO_OPEN, boxes)):
		boxes -= 1.0
		_open()

func _open() -> void:
	# Mostly the lowest rarity this box can give, with a one in four chance for every step up.
	var tier := (box_level - 1) / 3
	while rng.randf() < 0.25 and tier < box_level / 3 + 4:
		tier += 1
	var item := pow(TIER_GAIN, tier) * pow(1.02, level) * rng.randf_range(0.85, 1.15)
	var slot := rng.randi_range(0, SLOTS - 1)
	if item > gear[slot]:
		gear[slot] = item
		found = true
		if tier > best_tier:
			best_tier = tier
			highlights += 1
	else:
		money += 1.0 + tier
		experience += 1.0
		if experience >= 10.0 * level:
			experience = 0.0
			level += 1

var found := false
func choices() -> Array[Dictionary]:
	var list: Array[Dictionary] = [{"id": "box", "price": 40.0 * pow(BOX_PRICE, box_level - 1), "gain": 0.2}]
	if found:   # the player looks at the new item and puts it on
		list.append({"id": "wear", "price": 0.0, "gain": 0.05})
	return list

func take(id: Variant) -> void:
	if id == "wear":
		found = false
	else:
		box_level += 1
		if box_level % 3 == 1:
			highlights += 1
