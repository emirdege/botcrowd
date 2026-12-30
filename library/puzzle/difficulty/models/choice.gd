extends "res://library/puzzle/difficulty/models/steady.gd"
## Three paths are open at once. A player who is stuck leaves that puzzle and comes back later.

const PATHS := 3
const STUCK := 3               # losses before trying another path
var done: Array[int] = [0, 0, 0]
var path := 0

## Each path climbs at the pace of the whole game: level 4 of a path is as hard as level 12 of a single line.
func difficulty(_level: int) -> float:
	return super(done[path] * PATHS)

func puzzle() -> int: return path * 1000 + done[path]

func play(skill: float) -> Dictionary:
	var here := path
	var r := super(skill)
	if r.won:
		done[here] += 1
	elif losses >= STUCK:
		path = (path + 1) % PATHS
		losses = 0
	return r
