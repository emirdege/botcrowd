extends Node2D

const LANES := 7
const CROSS := 54
const PERIOD := 108
const ENTER := 18
const EXIT := 36
const MID := 27
const LIMIT := 1140
const SPEED := 4.0
const X := 480.0

var level := 0
var fault := false
var phase := "wait"
var s: Dictionary = {}

func prepare(index: int) -> void:
	level = index
	var room := 26 - 2 * level
	if fault and level == 2:
		room = 11
	var offsets: Array[int] = []
	for i in LANES:
		offsets.append(randi_range(0, PERIOD - 1))
	s = {
		"tick": 0, "lane": 0, "stride": 0,
		"room": room, "offsets": offsets, "result": ""
	}
	phase = "ready"
	queue_redraw()

static func distance_in_ticks(a: Dictionary, lane: int, tick: int) -> int:
	var offset := int(a.offsets[lane])
	return posmod(tick - offset + 54, PERIOD) - 54

static func step(a: Dictionary, forward: bool) -> void:
	if a.result != "":
		return
	a.tick += 1
	if int(a.stride) > 0 or forward:
		a.stride += 1
		var stride := int(a.stride)
		if stride >= ENTER and stride <= EXIT:
			var distance := absi(distance_in_ticks(a, int(a.lane), int(a.tick)))
			if distance > int(a.room) + MID - ENTER:
				a.result = "hit by traffic"
				return
		if stride == CROSS:
			a.stride = 0
			a.lane += 1
			if int(a.lane) == LANES:
				a.result = "won"
				return
	if int(a.tick) >= LIMIT:
		a.result = "out of time"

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
	step(s, Input.is_action_pressed(&"ui_up"))
	if s.result != "":
		phase = "won" if s.result == "won" else "lost"
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 540), Color("#173934"))
	if s.is_empty():
		return
	var half_gap := (int(s.room) + MID - ENTER) * SPEED
	var spacing := PERIOD * SPEED
	for i in LANES:
		var y := 450.0 - 60.0 * i
		draw_rect(Rect2(0, y - 18, 960, 36), Color("#303541"))
		var direction := 1.0 if i % 2 == 0 else -1.0
		var gap := X + direction * distance_in_ticks(s, i, int(s.tick)) * SPEED
		for k in range(-3, 4):
			var left := gap + k * spacing + half_gap
			var width := spacing - 2.0 * half_gap
			draw_rect(Rect2(left, y - 10, width, 20), Color("#de7052"))
			var front := left + width - 12.0 if direction > 0.0 else left + 4.0
			draw_rect(Rect2(front, y - 7, 8, 14), Color("#fbe0a8"))
		draw_line(Vector2(X, y - 15), Vector2(X, y + 15), Color("#ffffff60"), 2.0)
	var progress := float(s.lane) + float(s.stride) / CROSS
	var pos := Vector2(X, 480.0 - 60.0 * progress)
	draw_circle(pos, 9.0, Color("#ffdf65"))
	draw_circle(pos, 3.0, Color("#253543"))
	var label := "Crosswalk   %d/6     Up commits to one crossing     %.1f s     %s" % [level + 1, (LIMIT - int(s.tick)) / 60.0, phase]
	if phase != "playing":
		label += "   Enter"
	draw_string(ThemeDB.fallback_font, Vector2(24, 30), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
