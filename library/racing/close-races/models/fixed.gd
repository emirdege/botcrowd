extends "res://addons/botcrowd/challenge.gd"
## Seven rivals drive at their own pace, whatever the player does. The first three places win.

const PARTS := 20              # the race is cut into this many pieces
const RIVALS: Array[float] = [0.25, 0.33, 0.41, 0.48, 0.55, 0.62, 0.70]
const WOBBLE := 0.35           # good and bad moments
const CLOSE := 0.5             # a gap that one good moment could have closed
const PODIUM := 3

var at: Array[float] = []      # distance of the rivals
var me := 0.0

func play(skill: float) -> Dictionary:
	at.resize(RIVALS.size())
	at.fill(0.0)
	me = 0.0
	prepare(skill)
	for part in PARTS:
		me += skill + rng.randfn(0.0, WOBBLE) + help_me(part)
		for i in at.size():
			at[i] += pace(i, part) + rng.randfn(0.0, WOBBLE)
	var order := at.duplicate()
	order.sort()
	order.reverse()
	var gap: float = me - order[PODIUM - 1]   # ahead of the third rival means a place in the first three
	if gap > 0.0:
		cleared += 1
	return {"won": gap > 0.0, "close": absf(gap) < CLOSE}

func prepare(_skill: float) -> void: pass
func pace(rival: int, _part: int) -> float: return RIVALS[rival]
func help_me(_part: int) -> float: return 0.0
