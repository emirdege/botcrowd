extends RefCounted
## A small fight without pictures for check.gd: a golem that stomps on the ground. With fault= one thing is wrong. Connects itself to dodge.gd.

const SPEED := 220.0       # of the player, px/s
const WALL := Rect2(0, 0, 720, 1000)
var options := {}
var player := Vector2.ZERO
var circle := Vector2.ZERO
var time := 0.0
var landed: Variant = null
var v := {}

func attacks() -> Array: return ["stomp"]
func places() -> Array: return ["open", "corner"] if options.get("fault", "") != "trap" else ["open", "corner", "trap"]

func begin(_attack: String, place: String) -> void:
	v = {"blow": 1.5, "lock": 0.5, "radius": 90.0, "walls": false}
	match options.get("fault", ""):
		"late": v.lock = 1.1          # 0.4 s before the blow, as in a model of ours that judges found unfair
		"short": v.blow = 0.6; v.lock = 0.0
		"wide": v.radius = 400.0
		"trap": v.walls = place == "trap"
		"misses": v.radius = 0.0
	player = Vector2(360, 500) if place == "open" else Vector2(20, 20)
	circle = player
	time = 0.0
	landed = null

func step(delta: float, way: Vector2) -> void:
	time += delta
	if not v.walls:
		player = (player + way * SPEED * delta).clamp(WALL.position, WALL.end)
	if time < v.lock:
		circle = player
	if time >= v.blow:
		landed = circle

func struck() -> Variant: return landed
func hit() -> bool: return player.distance_to(circle) < v.radius
