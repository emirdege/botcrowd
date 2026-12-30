class_name Player
extends CharacterBody2D

var health := 5
var facing := 1.0
var hit_wait := 0.0
var safe := 0.0
var book: Book
var art: KnightArt

func _ready() -> void:
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(28, 44)
	add_child(shape)
	var body: ColorRect = preload("res://main.gd").box(Vector2(28, 44), Color.CORNFLOWER_BLUE)
	if not book:
		add_child(body)
	var camera := Camera2D.new()
	add_child(camera)
	if book:
		art = KnightArt.new()
		art.z_index = 10
		add_child(art)
		book.follow(self, camera)
	add_to_group("player")

func _physics_process(delta: float) -> void:
	velocity.y += 900 * delta
	var was_on_floor := is_on_floor()
	var fall := velocity.y
	var way := Input.get_axis("ui_left", "ui_right")
	velocity.x = way * 220
	if way != 0:
		facing = signf(way)
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = -430
		if book:
			book.sounds.play("jump", -4)
			book.flakes.throw(position + Vector2(0, 20), "dust", 4, 0, 60)
	move_and_slide()
	if book:
		_show(way, was_on_floor, fall)
	hit_wait -= delta
	safe -= delta
	if Input.is_physical_key_pressed(KEY_X) and hit_wait <= 0:
		hit_wait = 0.4
		if book:
			art.strike()
			book.sounds.play("swing", -5)
		for e in get_tree().get_nodes_in_group("enemy"):
			var d: Vector2 = e.position - position
			if absf(d.y) < 50 and d.x * facing > -10 and absf(d.x) < 70:
				e.hurt(facing)

func hurt() -> void:
	if safe > 0:
		return
	safe = 1.0
	health -= 1
	if book:
		art.hurt = 0.0
		book.lost_heart = 0.0
		book.sounds.play("hurt", -2)
		book.flakes.throw(position + Vector2(0, -20), "red", 5, -facing, 150)

## Only the picture and the sounds: nothing here changes how the knight moves.
func _show(way: float, was_on_floor: bool, fall: float) -> void:
	var before := floori(art.step / PI)
	art.speed = way
	art.on_floor = is_on_floor()
	art.fall = velocity.y
	art.scale.x = facing
	art.modulate.a = 0.45 if safe > 0 and fmod(safe, 0.2) < 0.1 and safe < 0.85 else 1.0
	if is_on_floor() and not was_on_floor and fall > 120:
		art.squash = clampf(fall / 2200.0, 0.08, 0.24)
		book.sounds.play("land", -5)
		book.flakes.throw(position + Vector2(0, 20), "dust", 6, 0, 80)
	if is_on_floor() and way != 0 and floori((art.step + absf(way) * 0.25) / PI) != before:
		book.sounds.play("step", -14)
