extends "res://library/racing/close-races/models/fixed.gd"
## Whoever is behind gets stronger items. This helps the player and the rivals alike.

const STRENGTH := 0.25         # average push for each unit of distance to the leader
const MOST := 0.6

func _push(distance: float) -> float:
	return rng.randf() * 2.0 * minf(MOST, STRENGTH * maxf(0.0, distance))

func help_me(_part: int) -> float:
	return _push(at.max() - me)

func pace(rival: int, part: int) -> float:
	return super(rival, part) + _push(maxf(me, at.max()) - at[rival])
