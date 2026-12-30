extends "res://addons/botcrowd/growth.gd"
## One hero with a level cap. Copies of the hero raise the cap, and copies come from daily pulls.

const LEVEL_GAIN := 0.05       # each level makes the hero 5% stronger
const LEVEL_PRICE := 1.09
const CAP_STEP := 20
const TIER_GAIN := 0.25        # a new tier is a moderate jump, the higher cap is the real prize
const PULLS_A_DAY := 5
const COPY_CHANCE := 0.12
const AWAY_LIMIT := 12.0 * 3600.0   # AFK Arena's chest stops filling after 12 hours

var level := 1
var tier := 0
var copies := 0
var away := 0.0

func power() -> float:
	return pow(1.0 + LEVEL_GAIN, level - 1) * pow(1.0 + TIER_GAIN, tier)

func new_day() -> void:
	for i in PULLS_A_DAY:
		if rng.randf() < COPY_CHANCE:
			copies += 1

## Income follows the stage the hero can beat, and that follows power.
func pass_time(seconds: float, online: bool) -> void:
	if online:
		away = 0.0
	else:
		seconds = clampf(AWAY_LIMIT - away, 0.0, seconds)
		away += seconds
	money += pow(power(), 0.8) * seconds

func choices() -> Array[Dictionary]:
	if level < (tier + 1) * CAP_STEP:
		return [{"id": "level", "price": 60.0 * pow(LEVEL_PRICE, level - 1), "gain": LEVEL_GAIN}]
	if copies > tier / 2:   # later tiers need more copies
		return [{"id": "tier", "price": 0.0, "gain": TIER_GAIN}]
	return []

func take(id: Variant) -> void:
	if id == "level":
		level += 1
	else:
		copies -= 1 + tier / 2
		tier += 1
		highlights += 1
