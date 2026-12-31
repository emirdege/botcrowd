extends Node2D

const COUNT := 9
const DIRECTIONS := [Vector2.LEFT, Vector2.UP, Vector2.DOWN, Vector2.RIGHT]
const KEYS := [&"ui_left", &"ui_up", &"ui_down", &"ui_right"]

var level := 0
var fault := false
var phase := "wait"
var s: Dictionary = {}

func prepare(index: int) -> void:
	level = index
	var window := 20 - 2 * level
	if fault and level == 1:
		window = 9
	var notes: Array[Vector2i] = []
	var due := 75
	var last := randi_range(0, 3)
	for i in COUNT:
		var lane := (last + randi_range(1, 3)) % 4
		notes.append(Vector2i(lane, due))
		last = lane
		due += randi_range(55, 65)
	s = {
		"tick": 0, "index": 0, "notes": notes,
		"window": window, "held": 0, "result": ""
	}
	phase = "ready"
	queue_redraw()

func _physics_process(_delta: float) -> void:
	if phase == "wait":
		return
	if phase != "playing":
		if Input.is_action_pressed(&"ui_accept"):
			if phase == "ready":
				phase = "playing"
			else:
				prepare(level)
			queue_redraw()
		return
	var mask := 0
	for i in 4:
		if Input.is_action_pressed(KEYS[i]):
			mask |= 1 << i
	step(s, mask)
	if s.result != "":
		phase = "won" if s.result == "won" else "lost"
	queue_redraw()

static func mask_for(control: Vector2) -> int:
	var mask := 0
	if control.x < -0.5:
		mask |= 1
	if control.y < -0.5:
		mask |= 2
	if control.y > 0.5:
		mask |= 4
	if control.x > 0.5:
		mask |= 8
	return mask

static func step(a: Dictionary, mask: int) -> void:
	if a.result != "":
		return
	a.tick += 1
	var pressed := mask & ~int(a.held)
	a.held = mask
	var note: Vector2i = a.notes[a.index]
	var error := int(a.tick) - note.y
	if error > int(a.window):
		a.result = "missed pulse"
	elif pressed != 0:
		if pressed != (1 << note.x):
			a.result = "wrong switch"
		elif error < -int(a.window):
			a.result = "early switch"
		else:
			a.index += 1
			if int(a.index) == COUNT:
				a.result = "won"

func _arrow(pos: Vector2, direction: Vector2, color: Color) -> void:
	var side := direction.orthogonal()
	draw_line(pos - direction * 15.0, pos + direction * 15.0, color, 5.0)
	draw_line(pos + direction * 15.0, pos + side * 11.0, color, 5.0)
	draw_line(pos + direction * 15.0, pos - side * 11.0, color, 5.0)

func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 540), Color("#19172a"))
	if s.is_empty():
		return
	var band := float(s.window) * 4.0
	for i in 4:
		var x := 270.0 + i * 140.0
		draw_rect(Rect2(x - 55, 55, 110, 430), Color("#2c2942"))
		draw_rect(Rect2(x - 55, 390 - band, 110, 2.0 * band), Color("#34675f"))
		draw_line(Vector2(x - 55, 390), Vector2(x + 55, 390), Color("#a1e8c9"), 2.0)
		var ink := Color("#ffcb65") if (int(s.held) & (1 << i)) != 0 else Color.WHITE
		_arrow(Vector2(x, 505), DIRECTIONS[i], ink)
	for i in range(int(s.index), COUNT):
		var note: Vector2i = s.notes[i]
		var y := 390.0 - (note.y - int(s.tick)) * 4.0
		if y < 55.0:
			continue
		var pos := Vector2(270.0 + note.x * 140.0, y)
		draw_circle(pos, 23.0, Color("#f8b65e"))
		_arrow(pos, DIRECTIONS[note.x], Color("#29253c"))
	var label := "Switchboard   %d/6     Tap the matching arrow in green     %d/%d     %s" % [level + 1, s.index, COUNT, phase]
	if phase != "playing":
		label += "   Enter"
	draw_string(ThemeDB.fallback_font, Vector2(25, 32), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
