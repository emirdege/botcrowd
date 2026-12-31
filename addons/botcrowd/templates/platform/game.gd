extends Node2D
## A small platform game: run, jump, do not fall and do not touch the spikes. Arrow keys and space, or enter.

const Player := preload("player.gd")
const FLOOR := 520.0
## Ground as [from, to, height], spikes as positions, and the flag.
const LEVELS := [
	{"ground": [[0, 700, 0], [800, 1500, 0], [1610, 2300, 0]], "spikes": [], "flag": 2200},
	{"ground": [[0, 600, 0], [720, 1150, 60], [1270, 2500, 0]], "spikes": [1700, 2050], "flag": 2400},
	{"ground": [[0, 500, 0], [640, 900, 40], [1050, 1300, 80], [1440, 2400, 0]], "spikes": [1800, 1830, 2150], "flag": 2320},
]
var levels: Array = LEVELS.duplicate(true)
var level := 0
var state := "ready"
var reason := ""
var player: CharacterBody2D
var time := 0.0

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("cfe8ef"))
	start(0)

func start(i: int) -> void:
	level = i
	state = "playing"
	reason = ""
	time = 0.0
	for old in get_children():
		remove_child(old)
		old.queue_free()
	for g: Array in levels[level].ground:
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		shape.shape.size = Vector2(g[1] - g[0], 400)
		body.position = Vector2((g[0] + g[1]) / 2.0, FLOOR - g[2] + 200)
		body.add_child(shape)
		add_child(body)
	player = Player.new()
	player.position = Vector2(80, FLOOR - 40)
	add_child(player)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if state != "playing":
		if Input.is_action_just_pressed("ui_accept"):
			start((level + int(state == "won")) % levels.size())
		return
	time += delta
	if player.position.y > FLOOR + 200:
		_end("lost", "fell")
	for x: float in levels[level].spikes:
		if absf(player.position.x - x) < 30 and player.position.y > FLOOR - 45:
			_end("lost", "spikes")
	if player.position.x > levels[level].flag:
		_end("won", "flag")

func _end(how: String, why: String) -> void:
	state = how
	reason = why
	player.set_physics_process(false)
	queue_redraw()

func _draw() -> void:
	for g: Array in levels[level].ground:
		draw_rect(Rect2(g[0], FLOOR - g[2], g[1] - g[0], 400), Color("3d5a45"))
		draw_rect(Rect2(g[0], FLOOR - g[2], g[1] - g[0], 14), Color("8fb339"))
	for x: float in levels[level].spikes:
		draw_colored_polygon([Vector2(x - 16, FLOOR), Vector2(x, FLOOR - 34), Vector2(x + 16, FLOOR)], Color("b23a48"))
	var flag: float = levels[level].flag
	draw_line(Vector2(flag, FLOOR), Vector2(flag, FLOOR - 130), Color("2b2d42"), 6)
	draw_colored_polygon([Vector2(flag, FLOOR - 130), Vector2(flag + 60, FLOOR - 108), Vector2(flag, FLOOR - 86)], Color("f3a712"))
	if state in ["won", "lost"]:
		draw_string(ThemeDB.fallback_font, player.position + Vector2(-120, -120), "Made it! Press space" if state == "won" else "Press space to try again", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color("2b2d42"))
