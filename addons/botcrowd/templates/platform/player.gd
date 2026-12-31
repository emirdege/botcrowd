extends CharacterBody2D
## Runs and jumps like the player of most tutorials.

const SPEED := 260.0
const JUMP := 520.0
const GRAVITY := 1400.0
const SIZE := Vector2(36, 56)

func _ready() -> void:
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = SIZE
	add_child(shape)
	var camera := Camera2D.new()
	camera.offset = Vector2(160, -80)
	add_child(camera)

func _physics_process(delta: float) -> void:
	velocity.y += GRAVITY * delta
	if is_on_floor() and Input.is_action_pressed("ui_accept"):
		velocity.y = -JUMP
	velocity.x = Input.get_axis("ui_left", "ui_right") * SPEED
	move_and_slide()

func _draw() -> void:
	draw_rect(Rect2(-SIZE / 2, SIZE), Color("e4572e"))
	draw_circle(Vector2(8, -12), 5, Color.WHITE)
