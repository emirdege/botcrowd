extends Node2D
## A tiny one-button game to try Botcrowd on. Two levels are wrong on purpose; see if the bots find them.
const Flight := preload("res://example/flight.gd")
const LEVELS := [
	["Meadow", [[500, 270, 230], [850, 200, 220], [1200, 330, 220], [1550, 250, 210], [1900, 300, 210]]],
	["Orchard", [[500, 300, 200], [660, 160, 88], [1050, 300, 200], [1400, 220, 200], [1750, 300, 190]]],      # wrong: a sudden wall in level 2
	["Harbour", [[500, 220, 190], [820, 330, 180], [1140, 200, 180], [1460, 320, 175], [1780, 240, 170]]],
	["Quarry", [[500, 320, 170], [800, 200, 165], [1100, 330, 160], [1400, 210, 160], [1700, 300, 150]]],
	["Lighthouse", [[480, 200, 160], [770, 310, 150], [1060, 200, 150], [1350, 320, 145], [1640, 230, 140]]],
	["Glacier", [[480, 300, 155], [770, 200, 150], [1060, 310, 145], [1200, 70, 120], [1640, 270, 140]]],      # wrong: cannot be reached in time without a shield
]
const SHIELD_PRICE := 30
const SHOP := Rect2(770, 14, 170, 44)
var levels: Array = LEVELS.duplicate(true)   # a test can bring its own, and turn() in the adapter changes them
var level := 0
var passed := 0          # levels finished for the first time
var coins := 0
var shields := 0         # a shield breaks one wall and is used by itself on the next try
var state := "ready"     # ready, playing, won, lost
var plane := Flight.new()
var holding := false

func new_save() -> void:
	passed = 0
	coins = 0
	shields = 0

func buy_shield() -> bool:
	if coins < SHIELD_PRICE:
		return false
	coins -= SHIELD_PRICE
	shields += 1
	return true

func start_level(i: int) -> void:
	level = i
	plane = Flight.new()
	holding = false
	state = "ready"
	queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		return
	if e.pressed and state != "playing" and SHOP.has_point(e.position):
		buy_shield()
		return
	holding = e.pressed
	if e.pressed:
		match state:
			"ready":
				state = "playing"
				plane.shield = shields > 0
				shields = maxi(shields - 1, 0)
			"lost": start_level(level)
			"won": start_level((level + 1) % levels.size())

func _physics_process(_delta: float) -> void:
	if state == "playing":
		plane.step(levels[level][1], holding)
		if plane.result != "":
			state = "won" if plane.result == "won" else "lost"
			if state == "won" and level == passed:
				passed += 1
				coins += 10
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 960, 540), Color("dff1f5"))
	var left: float = plane.x - 220.0
	for w: Array in levels[level][1]:
		var at: float = w[0] - left - Flight.WALL * 0.5
		draw_rect(Rect2(at, 0, Flight.WALL, w[1] - w[2] * 0.5), Color("2f5d62"))
		draw_rect(Rect2(at, w[1] + w[2] * 0.5, Flight.WALL, 540), Color("2f5d62"))
	var p := Vector2(220, plane.y)
	var d := Vector2.from_angle(plane.vy / 600.0)
	if plane.shield or plane.ghost > 0:
		draw_circle(p, 26, Color("3b82c4", 0.35))
	draw_colored_polygon([p + d * 20, p - d * 14 + d.orthogonal() * 12, p - d * 8, p - d * 14 - d.orthogonal() * 12], Color("d9480f"))
	var text: String = {"ready": "Click to fly. Hold to rise.", "lost": "Click to try again", "won": "Click for the next level"}.get(state, "")
	draw_string(ThemeDB.fallback_font, Vector2(24, 40), "%d. %s   %s" % [level + 1, levels[level][0], text], HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("16302b"))
	draw_rect(SHOP, Color("16302b") if coins >= SHIELD_PRICE else Color("16302b", 0.35))
	draw_string(ThemeDB.fallback_font, SHOP.position + Vector2(12, 29), "Shield: %d coins" % SHIELD_PRICE, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(560, 43), "%d coins, %d shields" % [coins, shields], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("16302b"))
