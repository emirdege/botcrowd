extends RefCounted
## Touches and presses at random. The same seed gives the same player.

var rng := RandomNumberGenerator.new()
var root: Window
var held := {}

func _init(window: Window, seed_: int) -> void:
	root = window
	rng.seed = seed_

## Half of the touches go to a visible button, the others anywhere. Keys come from the game's own actions.
func act() -> void:
	var size := root.get_visible_rect().size
	var roll := rng.randf()
	if roll < 0.6:
		var at := Vector2(rng.randf() * size.x, rng.randf() * size.y)
		if roll < 0.3:
			var buttons: Array = root.find_children("*", "BaseButton", true, false).filter(func(b: BaseButton) -> bool: return b.is_visible_in_tree() and not b.disabled)
			if not buttons.is_empty():
				var b: BaseButton = buttons[rng.randi() % buttons.size()]
				at = b.get_global_transform_with_canvas() * (b.size / 2)
		var to := at + Vector2(rng.randfn(), rng.randfn()) * size.x * 0.2 if roll > 0.45 else at
		_touch(at, true)
		if to != at:
			var move := InputEventMouseMotion.new()
			move.position = to
			move.global_position = to
			move.relative = to - at
			move.button_mask = MOUSE_BUTTON_MASK_LEFT
			root.push_input(move, true)
		_touch(to, false)
	else:
		var actions: Array = InputMap.get_actions().filter(func(a: StringName) -> bool: return not a.begins_with("ui_") or a in [&"ui_accept", &"ui_left", &"ui_right", &"ui_up", &"ui_down"])
		var action: StringName = actions[rng.randi() % actions.size()]
		var down: bool = not held.has(action)
		if down:
			held[action] = true
		else:
			held.erase(action)
		var event := InputEventAction.new()
		event.action = action
		event.pressed = down
		Input.parse_input_event(event)

func release() -> void:
	for action: StringName in held:
		Input.action_release(action)
	held.clear()

func _touch(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.global_position = at
	event.pressed = down
	root.push_input(event, true)
