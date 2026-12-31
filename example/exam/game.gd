extends "res://example/game.gd"
## The example game with levels made from a seed, and with one fault if the exam asks for it.

var price := SHIELD_PRICE
var sticks_at := -1          # the level in which the plane sometimes hangs
var sticks := 0.0            # how often
var hangs := false

func buy_shield() -> bool:
	if coins < price:
		return false
	coins -= price
	shields += 1
	return true

func start_level(i: int) -> void:
	super(i)
	hangs = i == sticks_at and randf() < sticks

func _physics_process(delta: float) -> void:
	if state == "playing" and hangs and plane.x > 700.0:
		return   # nothing moves any more, and nothing says so
	super(delta)
