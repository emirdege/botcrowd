extends "res://library/racing/close-races/models/fixed.gd"
## Rivals follow a plan around the player: some start ahead and fade, some stay close, some fall back.
## Near the end nobody is helped any more.

const START: Array[float] = [-1.0, -0.5, 0.0, 0.5, 1.5, 2.5, 3.5]   # wanted distance to the player
const FINISH: Array[float] = [-3.0, -2.2, -1.5, -0.9, -0.3, 0.2, 0.6]   # on plan, the player ends in the first three
const PULL := 0.25
const FREE := 0.8              # the last fifth of the race is left alone

func pace(rival: int, part: int) -> float:
	# Mostly the speed the player has shown so far, and a little of the rival's own.
	var own := 0.7 * me / maxf(part, 1) + 0.3 * RIVALS[rival]
	var t := float(part) / PARTS
	if t >= FREE:
		return own
	var wanted := me + lerpf(START[rival], FINISH[rival], t / FREE)
	var drift := (FINISH[rival] - START[rival]) / (FREE * PARTS)
	return clampf(own + drift + PULL * (wanted - at[rival]), 0.0, 1.4)
