extends "res://library/puzzle/difficulty/models/steady.gd"
## The same climb, but a level gets a little easier after every loss.

const HELP := 0.03
const MOST := 0.24

func difficulty(level: int) -> float:
	return super(level) - minf(MOST, HELP * losses)
