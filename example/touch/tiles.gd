extends Node2D
## Six tiles that the game draws and measures itself, for example/touch/check.gd. mistake: "", "swallowed", "neighbour" or "twice".

const SIDE := 200.0
var mistake := ""
var taps := [0, 0, 0, 0, 0, 0]
var down_at := -1

static func tile(i: int) -> Rect2:
	return Rect2(40 + (i % 3) * 220, 500 + floori(i / 3.0) * 220, SIDE, SIDE)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var i := _under(event.position)
		if event.pressed:
			down_at = i
		elif i >= 0 and i == down_at and not event.canceled:
			_tapped(i)
	elif mistake == "twice" and event is InputEventMouseButton and not event.pressed and not event.canceled and _under(event.position) == 4:
		_tapped(4)      # Godot makes a mouse click of every touch as well

func _under(at: Vector2) -> int:
	if mistake == "swallowed" and at.y < 540.0:
		return -1       # a bar that is no longer drawn still takes the touch
	if mistake == "neighbour":
		return clampi(roundi((at.x - 40.0) / 220.0), 0, 2) + 3 * int(at.y > 710.0)      # round() instead of floor()
	for i in 6:
		if tile(i).has_point(at):
			return i
	return -1

func _tapped(i: int) -> void:
	taps[i] += 1
	queue_redraw()

func _draw() -> void:
	for i in 6:
		draw_rect(tile(i), Color.from_hsv(i / 6.0, 0.5, 0.9))
