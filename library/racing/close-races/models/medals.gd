extends "res://library/racing/close-races/models/fixed.gd"
## No rivals. Every track has four target times, and each one is a win of its own.

const TARGETS: Array[float] = [0.30, 0.45, 0.60, 0.75]   # bronze, silver, gold, author
const KNOWS := 0.02            # each try on the same track teaches a bit
const BORED := 6               # tries without a new medal before moving on
var medal := 0
var tries := 0
var waited := 0

func play(skill: float) -> Dictionary:
	var time := skill + minf(0.12, KNOWS * tries) + rng.randfn(0.0, WOBBLE / sqrt(PARTS))
	tries += 1
	waited += 1
	var before := medal
	var gap := time - TARGETS[medal]
	while medal < TARGETS.size() and time >= TARGETS[medal]:
		medal += 1
	var won := medal > before
	cleared += medal - before
	if won:
		waited = 0
	if medal == TARGETS.size() or waited >= BORED:
		medal = 0
		tries = 0
		waited = 0
	return {"won": won, "close": absf(gap) < CLOSE / PARTS}
