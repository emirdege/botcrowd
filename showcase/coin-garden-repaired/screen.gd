class_name GameScreen
extends Control
## What all screens share: a painted background, a column in the middle that stays off the camera, and one kind of button.

const WIDTH := 620.0
var column: VBoxContainer
var time := 0.0

func _ready() -> void:
	theme = Theme.new()
	theme.default_font = Art.font(600)
	theme.default_font_size = 34
	var safe := SafeArea.new()
	safe.extra = 32
	add_child(safe)
	column = VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH
	column.size_flags_horizontal = SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", 22)
	column.mouse_filter = MOUSE_FILTER_IGNORE
	safe.add_child(column)
	Interruptions.back_steps.clear()
	Interruptions.can_pause = func() -> bool: return false
	build()

func build() -> void:
	pass

func paint() -> void:
	pass

func _process(delta: float) -> void:
	time += delta
	queue_redraw()

func _draw() -> void:
	paint()

func go(scene: String) -> void:
	Save.write()
	get_tree().change_scene_to_file(scene)

func label(words: String, size_: int, color := Art.DARK, title := false, into: Node = column) -> Label:
	var l := Label.new()
	l.text = words
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", color)
	if title:
		l.add_theme_font_override("font", Art.TITLE)
	into.add_child(l)
	return l

func space(high := 0.0, into: Node = column) -> Control:
	var s := Control.new()
	s.custom_minimum_size.y = high
	s.mouse_filter = MOUSE_FILTER_IGNORE
	if high == 0.0:
		s.size_flags_vertical = SIZE_EXPAND_FILL
	into.add_child(s)
	return s

static func box(color: Color, edge: Color, down := false, radius := 34) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.border_color = edge
	b.set_corner_radius_all(radius)
	b.corner_detail = 10
	b.border_width_bottom = 2 if down else 10
	b.expand_margin_top = -8.0 if down else 0.0
	b.content_margin_top = 20.0 if down else 12.0
	b.content_margin_bottom = 14.0 if down else 22.0
	b.content_margin_left = 24.0
	b.content_margin_right = 24.0
	return b

func button(words: String, action: Callable, color := Art.RED, ink := Art.CREAM, high := 118.0, into: Node = column) -> Button:
	var b := Button.new()
	b.text = words
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # another language may need two lines
	b.custom_minimum_size = Vector2(118, high)
	b.add_theme_font_size_override("font_size", 42 if high > 110 else 34)
	b.add_theme_font_override("font", Art.font(700))
	for s in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(s, ink)
	b.add_theme_color_override("font_disabled_color", Color("5b5444"))
	b.add_theme_stylebox_override("normal", box(color, color.darkened(0.35)))
	b.add_theme_stylebox_override("hover", box(color.lightened(0.05), color.darkened(0.35)))
	b.add_theme_stylebox_override("pressed", box(color.darkened(0.06), color.darkened(0.35), true))
	b.add_theme_stylebox_override("disabled", box(Color("e2d6bd"), Color("c4b698")))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(func() -> void:
		Sounds.play(0)
		action.call())
	into.add_child(b)
	return b

## A card with a column in it.
func card(into: Node = column) -> VBoxContainer:
	var p := PanelContainer.new()
	var style := box(Art.CREAM, Color("e3c998"), false, 44)
	style.set_content_margin_all(36)
	p.add_theme_stylebox_override("panel", style)
	into.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 20)
	p.add_child(v)
	return v

## A card over everything, the rest goes dark. Works while the game is paused.
func over(build_card: Callable) -> Control:
	var veil := ColorRect.new()
	veil.color = Color(Art.DARK, 0.78)
	veil.set_anchors_preset(PRESET_FULL_RECT)
	veil.process_mode = PROCESS_MODE_ALWAYS
	add_child(veil)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(PRESET_FULL_RECT)
	veil.add_child(middle)
	var inside := card(middle)
	inside.custom_minimum_size.x = WIDTH - 72
	build_card.call(inside)
	return veil
