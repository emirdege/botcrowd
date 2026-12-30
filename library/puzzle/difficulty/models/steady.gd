extends "res://addons/botcrowd/challenge.gd"
## Every level is a little harder than the one before.

const FIRST := 0.10
const STEP := 0.006
const TASTE := 0.10            # some puzzles click for one player and not for another
var losses := 0
var taste := {}

func difficulty(level: int) -> float:
	return FIRST + STEP * level

## Which puzzle is on the screen.
func puzzle() -> int: return cleared

func play(skill: float) -> Dictionary:
	var luck := rng.randf()
	if not taste.has(puzzle()):
		taste[puzzle()] = rng.randfn(0.0, TASTE)
	var won := luck < chance(skill, difficulty(cleared) + taste[puzzle()])
	if won:
		cleared += 1
		losses = 0
	else:
		losses += 1
	return {"won": won}
