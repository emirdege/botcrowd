extends Node2D

const MAX_GEAR := 36
const UNIT := 1.0 / 6.0
const STOPS := 4
const TIME_LIMIT := 1080

var level := 0
var fault := false
var state := "wait"
var half_zone := 66.0
var stations: Array[float] = []
var live: Dictionary = {}

func prepare(index: int) -> void:
	level = index
	half_zone = 66.0 - 4.0 * level
	if fault and level == 2:
		half_zone *= 0.5
	stations.clear()
	var distance := 0.0
	for i in STOPS:
		distance += float(randi_range(125, 145)) * 6.0
		stations.append(distance)
	live = {"x": 0.0, "gear": MAX_GEAR, "station": 0, "goal": stations[0], "ticks": 0, "brake": false, "result": ""}
	state = "ready"
	queue_redraw()

func start() -> void:
	state = "playing"

func step(s: Dictionary, control: Vector2) -> void:
	if s.result != "":
		return
	s.ticks += 1
	s.brake = control.y > 0.3
	if s.brake:
		s.gear = maxi(0, int(s.gear) - 1)
	else:
		s.gear = mini(MAX_GEAR, int(s.gear) + 1)
	s.x += float(s.gear) * UNIT
	if s.x > float(s.goal) + half_zone:
		s.result = "passed the platform"
		return
	if s.gear == 0:
		if s.x < float(s.goal) - half_zone:
			s.result = "stopped short"
			return
		s.station += 1
		if s.station >= STOPS:
			s.result = "won"
			return
		s.goal = stations[s.station]
		s.gear = MAX_GEAR
		s.brake = false
	if s.ticks >= TIME_LIMIT:
		s.result = "service ran late"

func _physics_process(_delta: float) -> void:
	if state != "playing":
		return
	var control := Vector2.DOWN if Input.is_action_pressed(&"ui_down") else Vector2.ZERO
	step(live, control)
	if live.result != "":
		state = "won" if live.result == "won" else "lost"
	queue_redraw()

func _draw() -> void:
	if live.is_empty():
		return
	draw_set_transform(Vector2.ZERO, 0.0, get_viewport_rect().size / Vector2(960, 540))
	draw_rect(Rect2(0, 0, 960, 540), Color("#202634"))
	draw_string(ThemeDB.fallback_font, Vector2(24, 35), "LAST STOP    %d / 6    Hold Down to brake inside each green platform" % (level + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	draw_rect(Rect2(24, 52, 912.0 * float(live.x) / stations[-1], 5), Color("#81e5b2"))
	draw_string(ThemeDB.fallback_font, Vector2(25, 96), "Stops  %d / %d" % [live.station, STOPS], HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
	draw_string(ThemeDB.fallback_font, Vector2(680, 96), "Time left  %.1f" % (float(TIME_LIMIT - live.ticks) / 60.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	var origin := 195.0 - float(live.x)
	for i in 34:
		var x := fposmod(origin, 30.0) + i * 30.0 - 30.0
		draw_rect(Rect2(x, 335, 11, 51), Color("#765e51"))
	draw_line(Vector2(0, 345), Vector2(960, 345), Color("#a4b0c1"), 5.0)
	draw_line(Vector2(0, 375), Vector2(960, 375), Color("#a4b0c1"), 5.0)
	for i in stations.size():
		var center := origin + stations[i]
		if center < -100.0 or center > 1060.0:
			continue
		draw_rect(Rect2(center - half_zone, 294, half_zone * 2.0, 102), Color(0.25, 0.94, 0.61, 0.32))
		draw_line(Vector2(center - half_zone, 280), Vector2(center - half_zone, 405), Color("#7ff0b4"), 3.0)
		draw_line(Vector2(center + half_zone, 280), Vector2(center + half_zone, 405), Color("#7ff0b4"), 3.0)
		draw_string(ThemeDB.fallback_font, Vector2(center - 10, 255), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 25)
	var body := Color("#f18458") if live.brake else Color("#eac85e")
	draw_rect(Rect2(79, 285, 116, 52), body)
	draw_rect(Rect2(136, 251, 59, 36), body)
	draw_rect(Rect2(147, 257, 38, 22), Color("#a5d6ed"))
	draw_circle(Vector2(104, 340), 12.0, Color("#0a1523"))
	draw_circle(Vector2(172, 340), 12.0, Color("#0a1523"))
	draw_line(Vector2(195, 275), Vector2(195, 391), Color.WHITE, 3.0)
	var gear := float(live.gear)
	var stop_x := 195.0 + gear * (gear - 1.0) * UNIT * 0.5
	draw_line(Vector2(stop_x, 405), Vector2(stop_x, 427), Color("#ffae7b"), 4.0)
	draw_string(ThemeDB.fallback_font, Vector2(stop_x - 44, 452), "Brake now", HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	draw_string(ThemeDB.fallback_font, Vector2(24, 505), "Speed  %.0f      %s" % [gear * UNIT * 60.0, live.result], HORIZONTAL_ALIGNMENT_LEFT, -1, 22)
