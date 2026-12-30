extends RefCounted
## The rules, without any drawing. One step is 1/60 second. Hold to rise, let go to sink.
const STEP := 1.0 / 60.0
const SPEED := 240.0
const LIFT := 1100.0
const MAX_CLIMB := 300.0
const RADIUS := 13.0
const WALL := 36.0
const HEIGHT := 540.0

var x := 0.0
var y := 270.0
var vy := 0.0
var steps := 0
var shield := false
var ghost := 0       # steps left of passing through walls after the shield broke
var result := ""     # "", "won", "wall", "floor"

func copy() -> RefCounted:
	var c: RefCounted = get_script().new()
	c.x = x
	c.y = y
	c.vy = vy
	c.shield = shield
	c.ghost = ghost
	return c

## walls: [x, middle of the gap, height of the gap]
func step(walls: Array, hold: bool) -> void:
	if result != "":
		return
	steps += 1
	vy = clampf(vy + (-LIFT if hold else LIFT) * STEP, -MAX_CLIMB, MAX_CLIMB)
	y += vy * STEP
	x += SPEED * STEP
	if y < RADIUS or y > HEIGHT - RADIUS:
		result = "floor"
	ghost = maxi(ghost - 1, 0)
	for w: Array in walls:
		if ghost == 0 and absf(x - w[0]) < WALL * 0.5 + RADIUS and absf(y - w[1]) > w[2] * 0.5 - RADIUS:
			if shield:
				shield = false
				ghost = 40
			else:
				result = "wall"
	if result == "" and x >= length(walls):
		result = "won"

static func length(walls: Array) -> float:
	return walls[-1][0] + 300.0
