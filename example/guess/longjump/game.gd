extends Node2D

const SPEED := 4.0
const AIR := 60
const FINISH := 2520.0
const FLOOR_Y := 360.0

var level := 0
var fault := false
var state := "wait"
var holes: Array[Vector2] = []
var live: Dictionary = {}

func prepare(index: int) -> void:
	level = index
	holes.clear()
	var room := 136.0 - 8.0 * level
	if fault and level == 2:
		room *= 0.5
	var width := SPEED * AIR - room
	for i in 6:
		var edge := 324.0 + 396.0 * i + 4.0 * randi_range(-6, 6)
		holes.append(Vector2(edge, edge + width))
	live = {"x": 0.0, "air": 0, "held": false, "ticks": 0, "result": ""}
	state = "ready"
	queue_redraw()

func start() -> void:
	state = "playing"

func step(s: Dictionary, control: Vector2) -> void:
	if s.result != "":
		return
	var down := control.y < -0.5
	if down and not s.held and s.air == 0:
		s.air = AIR
	s.held = down
	s.ticks += 1
	s.x += SPEED
	if s.air > 0:
		s.air -= 1
	if s.air == 0:
		for gap: Vector2 in holes:
			if s.x > gap.x and s.x < gap.y:
				s.result = "fell into a fissure"
				return
	if s.x >= FINISH:
		s.result = "won"

func _physics_process(_delta: float) -> void:
	if state != "playing":
		return
	var control := Vector2.UP if Input.is_action_pressed(&"ui_accept") else Vector2.ZERO
	step(live, control)
	if live.result != "":
		state = "won" if live.result == "won" else "lost"
	queue_redraw()

func _draw() -> void:
	if live.is_empty():
		return
	draw_set_transform(Vector2.ZERO, 0.0, get_viewport_rect().size / Vector2(960, 540))
	draw_rect(Rect2(0, 0, 960, 540), Color("#172339"))
	draw_circle(Vector2(785, 105), 43.0, Color("#f7dfad"))
	var offset := 160.0 - float(live.x)
	draw_rect(Rect2(0, FLOOR_Y, 960, 180), Color("#456657"))
	draw_line(Vector2(0, FLOOR_Y), Vector2(960, FLOOR_Y), Color("#b5dc96"), 5.0)
	for gap: Vector2 in holes:
		var left := offset + gap.x
		var right := offset + gap.y
		if right < 0.0 or left > 960.0:
			continue
		draw_rect(Rect2(left, FLOOR_Y - 3, right - left, 183), Color("#091120"))
		draw_line(Vector2(left, FLOOR_Y), Vector2(left, 515), Color("#d98c60"), 3.0)
		draw_line(Vector2(right, FLOOR_Y), Vector2(right, 515), Color("#d98c60"), 3.0)
	var height := 125.0 * sin(PI * float(live.air) / AIR)
	var foot := Vector2(160, FLOOR_Y - height)
	draw_line(foot, foot + Vector2(0, -27), Color("#ffe275"), 8.0)
	draw_circle(foot + Vector2(0, -35), 10.0, Color("#ffe275"))
	draw_line(foot + Vector2(-9, 0), foot + Vector2(9, 0), Color.WHITE, 3.0)
	var flag_x := offset + FINISH
	draw_line(Vector2(flag_x, FLOOR_Y), Vector2(flag_x, 275), Color.WHITE, 3.0)
	draw_rect(Rect2(flag_x, 275, 36, 22), Color("#64e8b2"))
	draw_string(ThemeDB.fallback_font, Vector2(24, 35), "LONG JUMP    %d / 6    Space to jump" % (level + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
	draw_rect(Rect2(24, 52, 912.0 * float(live.x) / FINISH, 5), Color("#ffe275"))
	if live.result != "":
		draw_string(ThemeDB.fallback_font, Vector2(365, 180), str(live.result), HORIZONTAL_ALIGNMENT_LEFT, -1, 26)
