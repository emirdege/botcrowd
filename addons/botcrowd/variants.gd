class_name BotcrowdVariants
extends CanvasLayer
## Several versions of the same game to compare while playing: keys 1 to 9 switch, or a tap on the bar. H hides the bar.
## 1. Copy this file and cards.gd to res://addons/botcrowd/ in the game.
## 2. Write res://versions.gd as below and add it as an autoload called Versions.
## 3. Run godot --headless --path . --import once, so that Godot knows the new class.
## Take all of it out again when the person has chosen.
##
##   extends BotcrowdVariants
##   func variants() -> Array:
##       return [{"name": "Now", "terms": "as it was"}, {"name": "Snappy", "terms": "short startup, coyote time 0.1 s"}]
##   func apply(index: int) -> bool:
##       Feel.values = VALUES[index]   # set everything, because autoloads and static values survive a new start
##       return true     # true: the running game already changed. false: start the scene again
##   func demo(seconds: float) -> void:   # the same play for every version, for the pictures below
##       hold_key(KEY_X, seconds > 1.0)   # or Input.action_press(), or tap(Vector2(200, 400)) once
##
## Pictures side by side, one row for each version (needs a screen, or xvfb-run):
##   godot --path . --fixed-fps 60 -- sheet=versions.png at=0.5,hit,hit+0.1 width=640
## Every version starts with seed(1). Effects that use randf() should have a RandomNumberGenerator of their own,
## or the versions will not play alike.
## "hit" is the moment when the game first calls Versions.mark("hit"). All times of all marks are printed too.

var current := 0
var bar := Button.new()
var clock := -1.0   # above zero while pictures are taken
var marks := {}     # name: [seconds]

func variants() -> Array:
	return []

func apply(_index: int) -> bool:
	return false

func demo(_seconds: float) -> void:
	pass

## Call this from the game when something happens that should be compared, such as a hit or a landing.
func mark(what: String) -> void:
	if clock >= 0.0:
		marks.get_or_add(what, []).append(snappedf(clock, 0.001))

func hold_key(key: Key, down: bool) -> void:
	if Input.is_physical_key_pressed(key) != down:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)

func tap(at: Vector2) -> void:
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = down
		get_viewport().push_input(event, true)

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	process_physics_priority = -100   # demo() presses before the game reads the keys
	layer = 128
	bar.focus_mode = Control.FOCUS_NONE
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 8)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bar.pressed.connect(func() -> void: show_variant((current + 1) % variants().size()))
	add_child(bar)
	apply(0)
	_name_it()
	var o := preload("cards.gd").options({"sheet": "", "at": "1", "width": "480"})
	if o.sheet != "":
		_sheet.call_deferred(o.sheet, Array(o.at.split(",")), int(o.width))

func show_variant(index: int) -> void:
	current = index
	if not apply(index):
		get_tree().reload_current_scene()
	_name_it()

func _name_it() -> void:
	var v: Dictionary = variants()[current]
	bar.text = "%d/%d  %s: %s" % [current + 1, variants().size(), v.name, v.terms]

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var index: int = event.physical_keycode - KEY_1
	if index >= 0 and index < mini(9, variants().size()):
		show_variant(index)
	elif event.physical_keycode == KEY_H:
		bar.visible = not bar.visible

func _physics_process(delta: float) -> void:
	if clock >= 0.0:
		demo(clock)
		clock += delta

func _sheet(path: String, times: Array, width: int) -> void:
	bar.hide()
	var pictures: Array[Image] = []
	for i in variants().size():
		clock = -1.0
		for action in InputMap.get_actions():
			Input.action_release(action)
		for key: Key in range(KEY_SPACE, KEY_Z + 1):
			hold_key(key, false)
		await get_tree().physics_frame
		marks = {}
		current = i
		apply(i)
		seed(1)
		get_tree().reload_current_scene()
		await get_tree().process_frame
		clock = 0.0
		for t: String in times:
			RenderingServer.render_loop_enabled = false   # drawing while waiting would take minutes
			while not _is_time(t) and clock < 20.0:
				await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var picture := get_viewport().get_texture().get_image()
			picture.convert(Image.FORMAT_RGB8)
			if clock >= 20.0:
				print("BOTCROWD %s: \"%s\" did not come within 20 s, the picture shows that moment" % [variants()[i].name, t])
			picture.resize(width, width * picture.get_height() / picture.get_width(), Image.INTERPOLATE_LANCZOS)
			pictures.append(picture)
		print("BOTCROWD %s: %s" % [variants()[i].name, marks])
	var one := pictures[0].get_size()
	var whole := Image.create(one.x * times.size(), one.y * variants().size(), false, Image.FORMAT_RGB8)
	for i in pictures.size():
		whole.blit_rect(pictures[i], Rect2i(Vector2i.ZERO, one), Vector2i(i % times.size(), i / times.size()) * one)
	whole.save_png(path)
	print("BOTCROWD %s: rows are %s, columns are %s s" % [path, ", ".join(variants().map(func(v: Dictionary) -> String: return v.name)), ", ".join(times)])
	get_tree().quit()

## "1.5", "hit" or "hit+0.1".
func _is_time(text: String) -> bool:
	if text.is_valid_float():
		return clock >= float(text)
	var parts := text.split("+")
	return marks.has(parts[0]) and clock >= marks[parts[0]][0] + (float(parts[1]) if parts.size() > 1 else 0.0)
