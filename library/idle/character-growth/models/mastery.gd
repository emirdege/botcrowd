extends "res://addons/botcrowd/growth.gd"
## Skills grow by doing them. Nothing is bought: time is the only price, also while away.

const SKILLS := 6
const DOUBLES_EVERY := 7.0     # levels until the experience needed for one level doubles
const GAIN := 0.04             # each skill level makes the character 4% stronger
const AWAY_LIMIT := 24.0 * 3600.0
const TOP := 99

var level: Array[int] = []
var experience: Array[float] = []
var training := 0
var away := 0.0
var levelled := false          # something happened since the player last chose a skill

func start() -> void:
	level.resize(SKILLS)
	level.fill(1)
	experience.resize(SKILLS)
	experience.fill(0.0)

func power() -> float:
	var sum := 0
	for l in level:
		sum += l - 1
	return pow(1.0 + GAIN, sum)

func pass_time(seconds: float, online: bool) -> void:
	if online:
		away = 0.0
	else:
		seconds = clampf(AWAY_LIMIT - away, 0.0, seconds)
		away += seconds
	# Higher levels unlock better tasks that teach more.
	experience[training] += seconds * (1.0 + level[training] / 10.0)
	while level[training] < TOP and experience[training] >= _needed(level[training]):
		experience[training] -= _needed(level[training])
		level[training] += 1
		levelled = true
		if level[training] % 10 == 0 or level[training] == TOP:
			highlights += 1

func _needed(at: int) -> float:
	return 60.0 * pow(2.0, at / DOUBLES_EVERY)

func choices() -> Array[Dictionary]:
	if levelled:
		return [{"id": "choose", "price": 0.0, "gain": GAIN}]
	return []

## Train the skill that is furthest behind.
func take(_id: Variant) -> void:
	levelled = false
	training = level.find(level.min())
