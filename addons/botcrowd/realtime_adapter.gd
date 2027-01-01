class_name BotcrowdRealtimeAdapter
extends RefCounted
## Connects one real-time game to the bots. Claude writes a subclass of this for each game.
## The game's own scene runs untouched; bots watch it and send ordinary input events.

var tree: SceneTree

## Returns the root node of the game, or null if begin_level() changes scenes itself. Turn off saving, network and intro here if the game allows it.
func start_game() -> Node: return null
func level_count() -> int: return 0
func level_name(level: int) -> String: return str(level)
func begin_level(_level: int, _rng: RandomNumberGenerator) -> void: pass
## "wait" (loading, animation), "ready" (needs launch), "playing", "won" or "lost"
func state() -> String: return "wait"
## Called every frame while ready. t: seconds since ready. p: personality numbers.
func launch(_t: float, _p: Dictionary, _rng: RandomNumberGenerator) -> void: pass
## Everything a player could see right now. The bot receives it late, by its reaction time.
func sense() -> Variant: return null
## Where things will be after these controls, one per frame of delta seconds. A rough guess is enough.
## Without this, slow reactions make bots oversteer in games where the controls build up speed or turning.
func predict(seen: Variant, _controls: Array, _delta: float) -> Variant: return seen
## Best control (-1..1 on both axes) for what was seen. No need to add mistakes; the bot does.
## Keep the distance from danger that a careful person keeps, and multiply it with p.care: 40.0 * p.care, in pixels, seconds or
## whatever fits. That number is your guess, and a wrong one can hide a hard level. run.gd therefore also tries a fifth of it, 5 and
## 25 times as much, and takes what works best. If there is no room for that much, aim for the middle of what is free.
func decide(_seen: Variant, _p: Dictionary) -> Vector2: return Vector2.ZERO
## What if I hold this control for hold seconds and then carry on as planned? Share of the next seconds survived, 0..1.
## Return 1.0 if the game cannot be imagined ahead; bots then simply follow decide().
func imagine(_seen: Variant, _control: Vector2, _hold: float, _seconds: float, _p: Dictionary) -> float: return 1.0
## Turns the control into input events. For keys: hold("left", control.x < -0.3).
## For a finger: press() if it is not down yet (after each round it is lifted for you), then drag() to where it should be.
## The bot's mistakes are added to the control, so say in your report whether it means a place or a speed.
func act(_control: Vector2) -> void: pass
## 0..1 through the level; used for the death map and to notice that a player is stuck.
func progress() -> float: return 0.0
## Extra facts about the finished attempt: {"reason", "seconds", ...}
func outcome() -> Dictionary: return {}
## Called every frame after a loss until the state leaves "lost".
func retry(_t: float) -> void: pass

# ---- only for mode=journey ----
## New player with an empty save, before the first level.
func new_player(_rng: RandomNumberGenerator) -> void: pass
## What this game sells, or null if nothing. Called after new_player(). See economy.gd.
func economy() -> BotcrowdEconomy: return null
## false if players may go on to the next level without winning this one.
func must_win() -> bool: return true

# ---- only if the report and try.gd should name values to change ----
## Values of this level that its maker can change:
## [{"id": "gap", "what": "width of the gaps", "value": 120.0, "unit": "px", "min": 60.0, "max": 300.0, "step": 1.0, "easier": 1}]
## easier: 1 if a larger value makes the level easier, -1 if a smaller one does. Use the same ids on every level.
func knobs(_level: int) -> Array: return []
## Sets one of them for this run only, never in the project's files. Called before the first level, and has to last for all players.
func turn(_level: int, _id: String, _value: float) -> void: pass

# ---- only if choice.gd should find out whether a choice matters ----
## What the player chooses before or during the levels: [{"id": "hero", "what": "the hero", "options": ["knight", "archer"]}].
## Only real choices. A better sword that comes after a worse one is no choice, it is an upgrade.
func choices() -> Array: return []
## Every player takes this option from now on, in this run only. Called before the first level, and has to last for all players.
func choose(_id: String, _option: String) -> void: pass

# ---- input helpers ----
var _down := false
var _at := Vector2.ZERO
var _held := {}

func press(at: Vector2) -> void:
	_down = true
	_at = at
	_button(true)

func drag(to: Vector2) -> void:
	if to == _at:
		return
	var relative := tree.root.get_screen_transform().basis_xform(to - _at)
	_at = to
	if _touches():
		if _down:
			var t := InputEventScreenDrag.new()
			t.position = tree.root.get_screen_transform() * to
			t.relative = relative
			_send(t)
		return
	var e := InputEventMouseMotion.new()
	e.position = tree.root.get_screen_transform() * to
	e.global_position = e.position
	e.relative = relative
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if _down else 0
	_send(e)

## Holds or lets go of an input action such as "jump". For keyboard and gamepad games, also those that ask Input every frame.
func hold(action: StringName, on: bool) -> void:
	if on == _held.get(action, false):
		return
	_held[action] = on
	var e := InputEventAction.new()
	e.action = action
	e.pressed = on
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func release() -> void:
	for action: StringName in _held:
		hold(action, false)
	if _down:
		_down = false
		_button(false)

func _button(on: bool) -> void:
	if _touches():
		var t := InputEventScreenTouch.new()
		t.position = tree.root.get_screen_transform() * _at
		t.pressed = on
		_send(t)
		return
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = on
	e.position = tree.root.get_screen_transform() * _at
	e.global_position = e.position
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if on else 0
	_send(e)

## A finger, as on a phone. Godot also makes a mouse click of it; games that turned that off get a mouse.
func _touches() -> bool:
	return Input.emulate_mouse_from_touch

## Through Input, so that games that ask get_global_mouse_position() see the finger too.
func _send(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()
