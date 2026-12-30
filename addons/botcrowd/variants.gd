class_name BotcrowdVariants
extends CanvasLayer
## Several versions of the same game to compare while playing: keys 1 to 9 switch, or a tap on the bar. H hides the bar.
## Extend this in the game as res://variants.gd, add that as an autoload, and take both out once the person has chosen.
##
##   extends BotcrowdVariants
##   func variants() -> Array:
##       return [{"name": "Now", "terms": "as it was"}, {"name": "Snappy", "terms": "short startup, coyote time 0.1 s"}]
##   func apply(index: int) -> bool:
##       Feel.values = VALUES[index]
##       return true     # true: the running game already changed. false: start the scene again
##   func demo(seconds: float) -> void:
##       ...             # press actions for the pictures below, the same for every version
##
## Pictures of all versions at the same moments, one row for each version (needs a screen, or xvfb-run):
##   godot --path . --fixed-fps 60 -- sheet=variants.png at=0.5,1.2,2

var current := 0
var bar := Button.new()
var clock := -1.0   # above zero while pictures are taken

func variants() -> Array:
	return []

func apply(_index: int) -> bool:
	return false

func demo(_seconds: float) -> void:
	pass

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
	var o := preload("cards.gd").options({"sheet": "", "at": "1"})
	if o.sheet != "":
		_sheet.call_deferred(o.sheet, Array(o.at.split_floats(",")))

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

func _sheet(path: String, times: Array) -> void:
	bar.hide()
	var pictures: Array[Image] = []
	for i in variants().size():
		clock = -1.0
		for action in InputMap.get_actions():
			Input.action_release(action)
		await get_tree().physics_frame
		current = i
		apply(i)
		seed(1)
		get_tree().reload_current_scene()
		await get_tree().process_frame
		clock = 0.0
		for t: float in times:
			while clock < t:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var picture := get_viewport().get_texture().get_image()
			picture.convert(Image.FORMAT_RGB8)
			picture.resize(480, 480 * picture.get_height() / picture.get_width(), Image.INTERPOLATE_LANCZOS)
			pictures.append(picture)
	var one := pictures[0].get_size()
	var whole := Image.create(one.x * times.size(), one.y * variants().size(), false, Image.FORMAT_RGB8)
	for i in pictures.size():
		whole.blit_rect(pictures[i], Rect2i(Vector2i.ZERO, one), Vector2i(i % times.size(), i / times.size()) * one)
	whole.save_png(path)
	print("BOTCROWD %s: rows are %s, columns are %s s" % [path, ", ".join(variants().map(func(v: Dictionary) -> String: return v.name)), ", ".join(times)])
	get_tree().quit()
