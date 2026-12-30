extends Node2D
## A small platform game: walk with arrows, jump with space, hit with X. Beat every enemy, reach the flag.

const FLOORS := [Rect2(0, 460, 900, 80), Rect2(1020, 460, 700, 80), Rect2(1850, 460, 900, 80), Rect2(420, 350, 160, 20), Rect2(1200, 340, 180, 20), Rect2(2100, 330, 200, 20)]
const ENEMIES := [Vector2(600, 440), Vector2(1300, 440), Vector2(1550, 440), Vector2(2200, 440), Vector2(2450, 440)]
var player: Player
var score := 0
var label: Label
var book: Book   # everything you see; without it the game shows its boxes

func _ready() -> void:
	if Ink.mode != Ink.BOXES:
		book = Book.new()
		book.build(self, FLOORS, ENEMIES)
		book.again.connect(func() -> void: get_tree().reload_current_scene())
		add_child(book)
	for r: Rect2 in FLOORS:
		var body := StaticBody2D.new()
		body.position = r.get_center()
		var shape := CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		shape.shape.size = r.size
		body.add_child(shape)
		if not book:
			body.add_child(box(r.size, Color.DIM_GRAY))
		add_child(body)
	for i in ENEMIES.size():
		var e := Enemy.new()
		e.position = ENEMIES[i]
		e.kind = i
		e.book = book
		e.beaten.connect(_on_beaten)
		add_child(e)
	if not book:
		var flag := box(Vector2(12, 90), Color.GOLD)
		flag.position = Vector2(2690, 415)
		add_child(flag)
	player = Player.new()
	player.position = Vector2(80, 430)
	player.book = book
	add_child(player)
	var ui := CanvasLayer.new()
	label = Label.new()
	label.position = Vector2(16, 12)
	label.visible = book == null
	ui.add_child(label)
	add_child(ui)

func _process(_delta: float) -> void:
	label.text = "Health %d   Beaten %d / %d" % [player.health, score, ENEMIES.size()]
	if player.health <= 0 or player.position.y > 700:
		_finish("lost")
	if player.position.x > 2680:
		label.text = "You made it!"
		_finish("won")

## The old look starts again at once, as before. The book shows its last page first.
func _finish(how: String) -> void:
	if not book:
		var boxes := get_node_or_null("/root/Versions")
		if boxes and not has_meta("ended"):
			boxes.mark(how)
			set_meta("ended", true)
		if how == "lost":
			get_tree().reload_current_scene()
		return
	if book.ending == "":
		book.finish(how)
		player.set_physics_process(false)
		for e in get_tree().get_nodes_in_group("enemy"):
			e.set_physics_process(false)
		var versions := get_node_or_null("/root/Versions")
		if versions:
			versions.mark(how)

func _on_beaten() -> void:
	score += 1

static func box(size: Vector2, color: Color) -> ColorRect:
	var c := ColorRect.new()
	c.size = size
	c.position = -size / 2
	c.color = color
	return c
