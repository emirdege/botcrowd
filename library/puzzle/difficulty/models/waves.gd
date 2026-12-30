extends "res://library/puzzle/difficulty/models/steady.gd"
## The same climb, but with one hard level in every five and a rest right after it.

const WAVE: Array[float] = [-0.10, -0.03, 0.02, 0.16, -0.05]   # adds up to 0

func difficulty(level: int) -> float:
	return super(level) + WAVE[level % WAVE.size()]
