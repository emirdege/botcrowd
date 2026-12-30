extends "res://library/racing/close-races/models/fixed.gd"
## Rivals are recordings of other players with a similar rating. They do not react to anything.

const SPREAD := 0.10           # how different the found players are
var rating := 0.35
var field: Array[float] = []

func prepare(_skill: float) -> void:
	field.clear()
	for i in RIVALS.size():
		field.append(clampf(rating + rng.randfn(0.0, SPREAD), 0.05, 1.0))

func play(skill: float) -> Dictionary:
	var r := super(skill)
	rating = clampf(rating + (0.02 if r.won else -0.02), 0.05, 1.0)   # settles near one win in two
	return r

func pace(rival: int, _part: int) -> float:
	return field[rival]
