class_name Enemy
extends CharacterBody2D

signal beaten
var health := 3
var way := -1.0
var walked := 0.0
var kind := 0
var book: Book
var art: SnailArt

func _ready() -> void:
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(32, 36)
	add_child(shape)
	if book:
		art = SnailArt.new()
		art.kind = kind
		art.z_index = 5
		add_child(art)
	else:
		add_child(preload("res://main.gd").box(Vector2(32, 36), Color.INDIAN_RED))
	add_to_group("enemy")
	collision_layer = 2

func _physics_process(delta: float) -> void:
	velocity.y += 900 * delta
	velocity.x = way * 60
	walked += delta
	if walked > 1.6:
		walked = 0.0
		way = -way
	move_and_slide()
	if art:   # it turns by growing thin and wide again, like a paper figure
		art.scale.x = move_toward(art.scale.x, way, delta * 9.0)
	var p: Node2D = get_tree().get_first_node_in_group("player")
	if p and p.position.distance_to(position) < 34:
		p.hurt()

func hurt(from: float) -> void:
	health -= 1
	var versions := get_node_or_null("/root/Versions")
	if versions:
		versions.mark("hit" if health > 0 else "beaten")
	if art:
		art.hit = 0.0
		art.from = from * signf(art.scale.x)
		art.wounds = 3 - health
		book.sounds.play("hit", -2, 1.0 + 0.12 * art.wounds)
		book.flakes.throw(position + Vector2(-from * 14, -14), "ink", 7, from, 170)
		if health <= 0:
			book.beaten(kind, position, from)
	if health <= 0:
		beaten.emit()
		queue_free()
