extends Node2D

const CENTER := Vector2(480, 280)
const RADIUS := 105.0
const TURN := 0.05
const PERIOD := 78
const COUNT := 8

var level := 0
var fault := false
var phase := "wait"
var s: Dictionary = {}

func prepare(index: int) -> void:
	level = index
	var arc := 0.72 - 0.06 * level
	if fault and level == 3:
		arc *= 0.5
	var angles: Array[float] = []
	var angle := -PI * 0.5
	for i in COUNT:
		var side := 1.0 if randf() < 0.5 else -1.0
		angle = wrapf(angle + side * randf_range(1.15, 2.65), -PI, PI)
		angles.append(angle)
	s = {
		"tick": 0, "blocked": 0, "angle": -PI * 0.5,
		"arc": arc, "angles": angles, "result": ""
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
	var turn := int(Input.is_action_pressed(&"ui_right")) - int(Input.is_action_pressed(&"ui_left"))
	step(s, turn)
	if s.result != "":
		phase = "won" if s.result == "won" else "lost"
	queue_redraw()

static func turn_for(control: Vector2) -> int:
	return int(control.x > 0.35) - int(control.x < -0.35)

static func step(a: Dictionary, turn: int) -> void:
	if a.result != "":
		return
	a.tick += 1
	a.angle = wrapf(float(a.angle) + TURN * turn, -PI, PI)
	if int(a.tick) % PERIOD != 0:
		return
	var incoming := float(a.angles[a.blocked])
	if absf(angle_difference(float(a.angle), incoming)) > float(a.arc):
		a.result = "core breached"
		return
	a.blocked += 1
	if int(a.blocked) == COUNT:
		a.result = "won"

func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 540), Color("#101b30"))
	if s.is_empty():
		return
	draw_circle(CENTER, 49.0, Color("#24446a"))
	draw_circle(CENTER, 31.0, Color("#63c7e4"))
	draw_arc(CENTER, RADIUS, 0.0, TAU, 96, Color("#385476"), 2.0)
	var angle := float(s.angle)
	var arc := float(s.arc)
	draw_arc(CENTER, RADIUS, angle - arc, angle + arc, 48, Color("#a3f2cd"), 13.0)
	draw_line(CENTER + Vector2.from_angle(angle) * 73.0, CENTER + Vector2.from_angle(angle) * 96.0, Color("#a3f2cd"), 3.0)
	if int(s.blocked) < COUNT:
		var ray := Vector2.from_angle(float(s.angles[s.blocked]))
		var t := float(int(s.tick) % PERIOD) / PERIOD
		var pos := CENTER + ray * lerpf(230.0, RADIUS, t)
		draw_line(CENTER + ray * RADIUS, pos, Color("#734652"), 2.0)
		draw_line(pos, pos + ray * 17.0, Color("#f39b67"), 5.0)
		draw_circle(pos, 9.0, Color("#ff6a61"))
	var label := "Bastion   %d/6     Hold Left or Right to rotate     %d/%d     %s" % [level + 1, s.blocked, COUNT, phase]
	if phase != "playing":
		label += "   Enter"
	draw_string(ThemeDB.fallback_font, Vector2(30, 32), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color.WHITE)
