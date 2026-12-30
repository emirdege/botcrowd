extends SceneTree
## Opens the game's screens at phone and tablet sizes, takes pictures and measures the interface.
## godot --headless --path GAME --script res://addons/botcrowd/screens.gd -- go="Play>Pause" longer=1.4
##   scene=     screens to open, comma-separated (default: the main scene)
##   go=        after opening, press these buttons one by one, by their text or node name. A screen is measured after each
##   shapes=    small,tall,notch,fold,tablet   (default: all, in the direction the project is set to)
##   longer=1.4 make every text 40% longer, to see if a translation would fit
##   wait=1     seconds before each picture. Give more if the game starts with a logo
##   save=keep  go on with the save of the last run, to get past an introduction (default: a new player)
##   pictures=no  open no window at all. Then there are no pictures and contrast is not checked
##   before=    screens.png of an earlier run, also the one this run replaces. Writes before_after.png with both
##   out=       folder for the results (default: botcrowd_out in the project)
## For the pictures a window opens outside the visible screen. On Linux without a screen, put xvfb-run -a in front.
## Sizes are in dp (Android) or points (Apple): about the same size on a real phone, whatever its pixels.
##
## Limits: touch targets 44 points (Apple) and 48 dp (Android), text 11 points (Apple), contrast 4.5:1, or 3:1 for
## large text (WCAG 2.2). Anything a game draws by itself in _draw() cannot be measured. Look at the pictures.

# name: [short side, long side, cut-out at the top, bar at the bottom]
const SHAPES := {"small": [360, 640, 0, 0], "tall": [412, 915, 40, 24], "notch": [402, 874, 62, 34], "fold": [673, 841, 0, 24], "tablet": [768, 1024, 24, 20]}

class Errors extends Logger:
	var seen := {}
	func _log_error(fn: String, file: String, line: int, code: String, why: String, _ed: bool, type: int, _bt: Array[ScriptBacktrace]) -> void:
		if type != ERROR_TYPE_WARNING and not Alone.harmless(fn, code):
			seen["%s:%d %s" % [file, line, why if why != "" else code]] = true

var o := {"scene": "", "go": "", "shapes": ",".join(SHAPES.keys()), "longer": "1", "wait": "1", "save": "new", "pictures": "yes", "before": "", "out": "res://botcrowd_out"}
const Alone := preload("alone.gd")
var found := {}      # problem: {shape: measured value}
var close := {}      # the same for things that are only near a limit
var own_drawing := {}
var errors := Errors.new()
var asks_safe := Alone.code().values().any(func(text: String) -> bool: return "get_display_safe_area" in text)
var pretends := Alone.code().values().any(func(text: String) -> bool: return "pretend_safe_area" in text)
var headless := DisplayServer.get_name() == "headless"

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2 and o.has(kv[0]):
			o[kv[0]] = kv[1]
		else:
			printerr("BOTCROWD unknown option ", arg)
	if not Alone.is_child():
		quit(_start())
		return
	OS.add_logger(errors)
	_run.call_deferred()

func _start() -> int:
	var data := Alone.folder(o.out).path_join("userdata/screens")
	if o.save != "keep" and DirAccess.dir_exists_absolute(data):
		Alone.clear(data)
	var how: PackedStringArray = ["--fixed-fps", "60", "--audio-driver", "Dummy"]
	how.append_array(Alone.window_args())
	if o.pictures == "no" or OS.get_name() == "Linux" and OS.get_environment("DISPLAY") + OS.get_environment("WAYLAND_DISPLAY") == "":
		how = ["--fixed-fps", "60", "--headless"]
		print("BOTCROWD no pictures, and contrast is not checked", "" if o.pictures == "no" else ": there is no screen here. Put xvfb-run -a in front")
	var result := Alone.start("res://addons/botcrowd/screens.gd", data, OS.get_cmdline_user_args(), how)
	Alone.pass_on(result[1])
	if not "problems," in result[1]:
		printerr("BOTCROWD the game stopped before the end:\n", result[1].right(1500))
		return 1
	return 0

func _run() -> void:
	await Alone.hide_window(self)
	var longer := float(o.longer)
	if longer > 1.0:
		var domain := TranslationServer.get_or_add_domain(&"")
		domain.pseudolocalization_expansion_ratio = longer - 1.0
		domain.pseudolocalization_accents_enabled = false
		domain.pseudolocalization_enabled = true
	var scenes: Array = Array(o.scene.split(",", false))
	if scenes.is_empty():
		scenes = [ResourceUID.ensure_path(ProjectSettings.get_setting("application/run/main_scene", ""))]
	var w: int = ProjectSettings.get_setting("display/window/size/viewport_width")
	var h: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	var turn: int = ProjectSettings.get_setting("display/window/handheld/orientation", 0)
	var wide := turn in [0, 2, 4] if w >= h or turn != 0 else false
	var shapes := Array(o.shapes.split(",", false)).filter(func(s: String) -> bool: return SHAPES.has(s))
	if shapes.is_empty() or scenes[0] == "":
		printerr("BOTCROWD nothing to do: shapes are ", ", ".join(SHAPES.keys()), " and a scene is needed")
		quit(1)
		return
	var rows: Array[String] = []
	var pictures := {}
	for shape: String in shapes:
		var s: Array = SHAPES[shape]
		var size := Vector2i(s[1], s[0]) if wide else Vector2i(s[0], s[1])
		var safe := Rect2(s[2], 0, s[1] - 2 * s[2], s[0] - s[3] * 0.6) if wide else Rect2(0, s[2], s[0], s[1] - s[2] - s[3])
		for scene: String in scenes:
			paused = false
			root.mode = Window.MODE_WINDOWED
			root.borderless = true
			root.min_size = Vector2i.ZERO
			root.size = size
			root.set_meta("pretend_safe_area", Rect2i(safe))   # for games that ask, see parts/safe_area.gd
			await process_frame
			if change_scene_to_file(scene) != OK:
				printerr("BOTCROWD cannot open ", scene)
				quit(1)
				return
			var row := scene.get_file().get_basename()
			await _look(row, shape, size, safe, rows, pictures)
			for button: String in o.go.split(">", false):
				var target := _button(root, button.strip_edges())
				var patience := 600   # ten seconds for logos and animations
				while target == null and patience > 0:
					await process_frame
					patience -= 1
					target = _button(root, button.strip_edges())
				if target == null:
					_note(found, "%s: no visible button called \"%s\" to press" % [row, button], shape)
					break
				if target.disabled:
					_note(found, "%s: the button \"%s\" is switched off" % [row, button], shape)
					break
				_press(target, row, shape)
				row += " > " + button.strip_edges()
				await _look(row, shape, size, safe, rows, pictures)
	_report(rows, shapes, pictures)

func _look(row: String, shape: String, size: Vector2i, safe: Rect2, rows: Array[String], pictures: Dictionary) -> void:
	if not row in rows:
		rows.append(row)
	var until := float(o.wait)
	RenderingServer.render_loop_enabled = false   # drawing every frame of a 3D game would take minutes
	while until > 0.0:
		await process_frame
		until -= root.get_process_delta_time()
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await process_frame
	var picture: Image
	if not headless:
		await RenderingServer.frame_post_draw
		picture = root.get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		pictures[[row, shape]] = picture
	if root.size != size:
		_note(close, "the window became %dx%d instead of %dx%d, so this shape is only roughly right. Use a larger screen or --headless" % [root.size.x, root.size.y, size.x, size.y], shape)
	_measure(row, shape, Rect2(Vector2.ZERO, size), safe, picture)

## Without what lies darkened behind an open window: a covering panel that is drawn later and takes all touches.
func _in_front(nodes: Array, window: Rect2) -> Array:
	var veil: Control
	var at := -1
	var layer := -9999
	for i in nodes.size():
		var c := nodes[i] as Control
		if c and c.mouse_filter == Control.MOUSE_FILTER_STOP and _layer(c) >= layer and (c is ColorRect and c.color.a > 0.3 or c is Panel or c is PanelContainer or c is TextureRect):
			var rect: Rect2 = root.get_screen_transform() * c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size)
			if c.get_viewport() == root and rect.grow(2).encloses(window):
				veil = c
				at = i
				layer = _layer(c)
	if veil == null:
		return nodes
	var front: Array = []
	for i in nodes.size():
		if veil.is_ancestor_of(nodes[i]) or _layer(nodes[i]) > layer or i > at and _layer(nodes[i]) == layer:
			front.append(nodes[i])
	return front

static func _layer(node: Node) -> int:
	while node:
		if node is CanvasLayer:
			return node.layer
		node = node.get_parent()
	return 0

func _measure(row: String, shape: String, window: Rect2, safe: Rect2, picture: Image) -> void:
	var targets: Array = []
	var texts: Array = []
	for node: Node in _in_front(_visible(root), window):
		if node is Control:
			var control: Control = node
			# Root units to window pixels. A window as large as the phone's screen in dp makes pixels and dp the same.
			var to_window: Transform2D = control.get_viewport().get_screen_transform() * control.get_global_transform_with_canvas() if control.get_viewport() == root else Transform2D(0, Vector2(-99999, 0))
			if to_window.origin.x < -90000:
				continue
			var rect: Rect2 = to_window * Rect2(Vector2.ZERO, control.size)
			var seen := _shown_part(control, rect)
			var name_ := "%s: %s" % [row, _name(control)]
			if seen.get_area() < 1.0:
				continue
			if _is_target(control):
				targets.append([control, seen, name_, rect])
				var small := minf(rect.size.x, rect.size.y)
				if small < 43.5:
					_note(found, "%s is too small to touch safely (44 or more)" % name_, shape, "%d x %d" % [roundi(rect.size.x), roundi(rect.size.y)])
				elif small < 47.5:
					_note(close, "%s is large enough for Apple, but below Android's 48" % name_, shape, "%d x %d" % [roundi(rect.size.x), roundi(rect.size.y)])
				if not window.grow(1).encloses(seen):
					_note(found, "%s is partly outside the screen" % name_, shape)
				elif not safe.grow(1).encloses(seen) and seen.get_area() < window.get_area() * 0.5:
					_note(found if _covered(seen, safe) and (pretends or not asks_safe) else close, "%s lies under the camera cut-out or the system bar" % name_, shape)
			var words := _text(control)
			if words != "":
				_measure_text(control, name_, words, rect, to_window.get_scale().y, window, picture, shape)
				texts.append([control, rect, name_])
		elif node is TouchScreenButton:
			var touch: TouchScreenButton = node
			var size := touch.texture_normal.get_size() if touch.texture_normal else (touch.shape.get_rect().size if touch.shape else Vector2.ZERO)
			var rect: Rect2 = root.get_screen_transform() * touch.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, size)
			var name_ := "%s: %s" % [row, touch.name]
			targets.append([touch, rect, name_, rect])
			if minf(rect.size.x, rect.size.y) < 43.5:
				_note(found, "%s is too small to touch safely (44 or more)" % name_, shape, "%d x %d" % [roundi(rect.size.x), roundi(rect.size.y)])
		if node is CanvasItem and node.get_script() and node.has_method("_draw"):
			own_drawing[_name(node)] = true
	for t: Array in targets:
		if t[0] is BaseButton and not t[0].disabled and t[1].has_point(t[3].get_center()):
			var top := _over(t[0])
			if top and not targets.any(func(other: Array) -> bool: return other[0] == top):   # two buttons: see below
				_note(found, "%s cannot be pressed, %s (%s) lies over it" % [t[2], _name(top), top.get_class()], shape)
	for i in targets.size():
		for j in range(i + 1, targets.size()):
			var a: Node = targets[i][0]
			var b: Node = targets[j][0]
			if a.is_ancestor_of(b) or b.is_ancestor_of(a):
				continue
			var both: Rect2 = targets[i][1].intersection(targets[j][1])
			var least: float = minf(targets[i][1].get_area(), targets[j][1].get_area())
			var most: float = maxf(targets[i][1].get_area(), targets[j][1].get_area())
			if both.get_area() > least * 0.1 and most < window.get_area() * 0.5:   # larger ones are "touch anywhere"
				_note(found, "%s and %s cover each other" % [targets[i][2], targets[j][2].get_slice(": ", 1)], shape)
	for i in texts.size():
		for j in range(i + 1, texts.size()):
			var a: Control = texts[i][0]
			var b: Control = texts[j][0]
			if a.is_ancestor_of(b) or b.is_ancestor_of(a):
				continue
			var both := _ink(a, texts[i][1]).intersection(_ink(b, texts[j][1]))
			if both.size.x > 3.0 and both.size.y > 3.0 and not found.has("%s and %s cover each other" % [texts[i][2], texts[j][2].get_slice(": ", 1)]):
				_note(found, "%s and %s are written over each other" % [texts[i][2], texts[j][2].get_slice(": ", 1)], shape)

func _measure_text(control: Control, name_: String, words: String, rect: Rect2, scale: float, window: Rect2, picture: Image, shape: String) -> void:
	var kind := "normal_font_size" if control is RichTextLabel else "font_size"
	var size := control.get_theme_font_size(kind)
	if control is Label and control.label_settings:
		size = control.label_settings.font_size
	var dp := size * scale
	if dp < 10.9:
		_note(found, "%s has text too small to read (11 or more)" % name_, shape, "%.0f" % dp)
	elif dp < 13.9:
		_note(close, "%s has small text, not good for longer reading" % name_, shape, "%.0f" % dp)
	if control is Label:
		if control.get_visible_line_count() < control.get_line_count():
			_note(found, "%s does not show all its lines" % name_, shape, "%d of %d" % [control.get_visible_line_count(), control.get_line_count()])
	if (control is Label and control.autowrap_mode == TextServer.AUTOWRAP_OFF) or control is Button:
		var font: Font = control.label_settings.font if control is Label and control.label_settings and control.label_settings.font else control.get_theme_font("font")
		var room := control.size.x
		if control is Button:
			var box := control.get_theme_stylebox("normal")
			room -= box.get_minimum_size().x if box else 0.0
		var needs := 0.0
		for line in words.split("\n"):
			needs = maxf(needs, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		var cuts: bool = control.clip_text or control.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING
		if cuts and needs > room + 1.0:
			_note(found, "%s cuts off its text" % name_, shape)
	if not window.grow(1).encloses(_ink(control, rect).intersection(_shown_part(control, rect).grow(0.1))) or not window.grow(1).encloses(_shown_part(control, _ink(control, rect))):
		_note(found, "%s has text running off the screen" % name_, shape)
	if picture and not control is RichTextLabel:
		_contrast(control, name_, _ink(control, rect), dp, picture, shape)

## The colour of the letters against the most common other colour behind them.
func _contrast(control: Control, name_: String, rect: Rect2, dp: float, picture: Image, shape: String) -> void:
	var ink: Color = control.label_settings.font_color if control is Label and control.label_settings else control.get_theme_color("font_disabled_color" if control is BaseButton and control.disabled else "font_color")
	var item: CanvasItem = control
	ink *= item.self_modulate
	while item:
		ink *= item.modulate
		item = item.get_parent() as CanvasItem if not item.top_level else null
	if ink.a < 0.05:
		return
	var area := Rect2i(rect).intersection(Rect2i(Vector2i.ZERO, picture.get_size()))
	if area.size.x < 2 or area.size.y < 2:
		return
	var counts := {}
	var step := maxi(1, int(sqrt(area.get_area() / 4000.0)))
	for y in range(area.position.y, area.end.y, step):
		for x in range(area.position.x, area.end.x, step):
			var c := picture.get_pixel(x, y)
			var key := Vector3i(roundi(c.r * 12), roundi(c.g * 12), roundi(c.b * 12))
			if not counts.has(key):
				counts[key] = [0, c]
			counts[key][0] += 1
	# What is behind the letters: the most common colour that is not the ink itself.
	var behind := Color.TRANSPARENT
	var most := 0
	for key: Vector3i in counts:
		var c: Color = counts[key][1]
		if counts[key][0] > most and absf(c.r - ink.r) + absf(c.g - ink.g) + absf(c.b - ink.b) > 0.12:
			most = counts[key][0]
			behind = c
	var whole := 0
	for key: Vector3i in counts:
		whole += counts[key][0]
	if most < whole * 0.05:   # nothing but the ink: written in the colour of its background
		_note(found, "%s cannot be told from its background" % name_, shape)
		return
	var shown := behind.lerp(Color(ink, 1.0), ink.a)
	var ratio := _ratio(shown, behind)
	var limit := 3.0 if dp >= 24.0 else 4.5
	var outline: int = control.label_settings.outline_size if control is Label and control.label_settings else control.get_theme_constant("outline_size")
	if ratio < limit and outline == 0 and not (control is BaseButton and control.disabled):
		_note(found if ratio < limit * 0.8 else close, "%s has too little contrast (4.5 or more, 3 for large text)" % name_, shape, "%.1f" % ratio)

static func _ratio(a: Color, b: Color) -> float:
	var x := a.srgb_to_linear().get_luminance()
	var y := b.srgb_to_linear().get_luminance()
	return (maxf(x, y) + 0.05) / (minf(x, y) + 0.05)

## Where the letters are, which is often much less than the control.
func _ink(control: Control, rect: Rect2) -> Rect2:
	if control is Label and control.size.x > 0.0:
		var scale := rect.size / control.size
		var font: Font = control.label_settings.font if control.label_settings and control.label_settings.font else control.get_theme_font("font")
		var size: int = control.label_settings.font_size if control.label_settings else control.get_theme_font_size("font_size")
		var wide := 0.0
		for line in control.tr(control.text).split("\n"):
			wide = maxf(wide, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		if control.autowrap_mode != TextServer.AUTOWRAP_OFF or control.clip_text:
			wide = minf(wide, control.size.x)
		var high: float = minf(control.get_line_count() * control.get_line_height(), maxf(control.size.y, control.get_line_height()))
		var x: float = [0.0, (control.size.x - wide) / 2, control.size.x - wide, 0.0][control.horizontal_alignment]
		var y: float = [0.0, (control.size.y - high) / 2, control.size.y - high, 0.0][control.vertical_alignment]
		return Rect2(rect.position + Vector2(x, y) * scale, Vector2(wide, high) * scale)
	return rect

func _shown_part(control: Control, rect: Rect2) -> Rect2:
	var up := control.get_parent()
	while up:
		if up is Control and up.clip_contents:
			var frame: Rect2 = up.get_viewport().get_screen_transform() * up.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, up.size)
			rect = rect.intersection(frame)
		up = up.get_parent()
	return rect

func _is_target(control: Control) -> bool:
	if control.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		return false
	if control is BaseButton:
		return not control.disabled
	if control is Slider or control is LineEdit or control is TextEdit or control is ItemList or control is TabBar:
		return true
	return control.get_script() != null and control.has_method("_gui_input") or control.gui_input.get_connections().size() > 0

func _text(control: Control) -> String:
	if control is Label or control is Button:
		return control.tr(control.text).strip_edges() if control.can_auto_translate() else control.text.strip_edges()
	return control.get_parsed_text().strip_edges() if control is RichTextLabel else ""

func _visible(from: Node) -> Array[Node]:
	var list: Array[Node] = []
	if from is CanvasItem and not from.visible or from is CanvasLayer and not from.visible or from is Window and from != root and not from.visible:
		return list
	if from is CanvasItem and from.modulate.a < 0.05:
		return list
	list.append(from)
	for child in from.get_children():
		list.append_array(_visible(child))
	return list

func _name(node: Node) -> String:
	var words: String = node.text if node is Label or node is Button else (_text(node) if node is Control else "")
	if words == "":
		words = node.name
		if words.begins_with("@"):   # made in code without a name, so say where it is
			words = node.get_class()
			if node is Control:
				var at: Vector2 = node.get_global_rect().get_center() / root.get_visible_rect().size
				words += " at the %s %s" % [["top", "middle", "bottom"][clampi(int(at.y * 3), 0, 2)], ["left", "centre", "right"][clampi(int(at.x * 3), 0, 2)]]
	return "\"%s\"" % words.replace("\n", " ").left(30)

func _button(from: Node, called: String) -> BaseButton:
	for node in _visible(from):
		if node is BaseButton and (str(node.name) == called or node is Button and node.text.strip_edges().to_lower() == called.to_lower()):
			return node
	return null

## With a finger, as on a phone. If that does not reach the button, says so and presses it anyway to go on.
func _press(button: BaseButton, row: String, shape: String) -> void:
	var name_ := "%s: %s" % [row, _name(button)]
	var felt := [false]
	var feel := func() -> void: felt[0] = true
	if button.get_viewport() == root:
		button.button_down.connect(feel, CONNECT_ONE_SHOT)
		var part := PARTS[0]
		for one: Vector2 in PARTS:   # a button behind a window, to close it, is free only at its sides
			if _top_at(button, one) == null:
				part = one
				break
		var at: Vector2 = root.get_screen_transform() * button.get_global_transform_with_canvas() * (button.size * part)
		for down: bool in [true, false]:
			var touch := InputEventScreenTouch.new()
			touch.position = at
			touch.pressed = down
			Input.parse_input_event(touch)
			Input.flush_buffered_events()
		if felt[0]:
			return
		button.button_down.disconnect(feel)
		if _over(button) == null:   # what lies over it is named when the screen is measured
			_note(found, "%s does not react to a finger" % name_, shape)
	if button.toggle_mode:
		button.button_pressed = not button.button_pressed
	button.button_down.emit()
	button.pressed.emit()
	button.button_up.emit()

const PARTS: Array[Vector2] = [Vector2(0.5, 0.5), Vector2(0.2, 0.2), Vector2(0.8, 0.2), Vector2(0.2, 0.8), Vector2(0.8, 0.8)]

## What takes the touch instead of this control, or nothing if some part of it is free. The engine itself is asked.
func _over(control: Control) -> Control:
	var top: Control
	for part: Vector2 in PARTS:
		top = _top_at(control, part)
		if top == null:
			return null
	return top

func _top_at(control: Control, part: Vector2) -> Control:
	var at: Vector2 = root.get_screen_transform() * control.get_global_transform_with_canvas() * (control.size * part)
	if not Rect2(Vector2.ZERO, root.size).has_point(at):
		return null
	var hover := InputEventMouseMotion.new()
	hover.position = at
	hover.global_position = at
	root.push_input(hover)
	var top := root.gui_get_hovered_control()
	return null if top == null or top == control or control.is_ancestor_of(top) or top.is_ancestor_of(control) else top

static func _covered(rect: Rect2, safe: Rect2) -> bool:   # more than a third is hidden, or the middle is
	return rect.intersection(safe).get_area() < rect.get_area() * 0.66 or not safe.has_point(rect.get_center())

func _note(where: Dictionary, what: String, shape: String, value := "") -> void:
	where.get_or_add(what, {})[shape] = value

func _report(rows: Array[String], shapes: Array, pictures: Dictionary) -> void:
	var out := Alone.folder(o.out)
	for part: Array in [["PROBLEM", found], ["close", close]]:
		for what: String in part[1]:
			var at: Dictionary = part[1][what]
			var where := "all sizes" if at.size() == shapes.size() and shapes.size() > 1 and at.values()[0] == "" else ", ".join(at.keys().map(func(k: String) -> String: return ("%s %s" % [k, at[k]]).strip_edges()))
			print("BOTCROWD %s  %s  [%s]" % [part[0], what, where])
	for e: String in errors.seen:
		print("BOTCROWD ERROR  ", e)
	if not own_drawing.is_empty():
		print("BOTCROWD not measured, drawn by the game itself: ", ", ".join(own_drawing.keys().slice(0, 8)), " ..." if own_drawing.size() > 8 else "")
	if not asks_safe:
		print("BOTCROWD note: the game never asks for DisplayServer.get_display_safe_area()")
	elif not pretends:
		print("BOTCROWD note: the game uses get_display_safe_area(), which knows nothing about cut-outs on a computer. parts/safe_area.gd shows how to let this script pretend one")
	if not pictures.is_empty():
		var high := 600
		var x := 0
		var wides: Array[int] = []
		for shape: String in shapes:
			var one: Image = pictures[[rows[0], shape]]
			wides.append(one.get_width() * high / one.get_height())
			x += wides[-1] + 8
		var sheet := Image.create(x, (high + 8) * rows.size(), false, Image.FORMAT_RGB8)
		sheet.fill(Color(0.5, 0.5, 0.5))
		for r in rows.size():
			x = 0
			for i in shapes.size():
				var one: Image = pictures.get([rows[r], shapes[i]])
				if one:
					one.resize(wides[i], high, Image.INTERPOLATE_LANCZOS)
					sheet.blit_rect(one, Rect2i(Vector2i.ZERO, one.get_size()), Vector2i(x, r * (high + 8)))
				x += wides[i] + 8
		var old: Image = Image.load_from_file(ProjectSettings.globalize_path(o.before)) if FileAccess.file_exists(o.before) else null
		sheet.save_png(out.path_join("screens.png"))
		if old != null:
			old.convert(Image.FORMAT_RGB8)
			var both := Image.create(maxi(old.get_width(), sheet.get_width()), old.get_height() + sheet.get_height() + 32, false, Image.FORMAT_RGB8)
			both.fill_rect(Rect2i(0, 0, both.get_width(), 16), Color("d1495b"))
			both.blit_rect(old, Rect2i(Vector2i.ZERO, old.get_size()), Vector2i(0, 16))
			both.fill_rect(Rect2i(0, old.get_height() + 16, both.get_width(), 16), Color("3a9d5d"))
			both.blit_rect(sheet, Rect2i(Vector2i.ZERO, sheet.get_size()), Vector2i(0, old.get_height() + 32))
			both.save_png(out.path_join("before_after.png"))
			print("BOTCROWD %s: before under the red line, after under the green one" % out.path_join("before_after.png"))
		elif o.before != "":
			print("BOTCROWD there is no picture at ", o.before)
		print("BOTCROWD %s: rows are %s, columns are %s" % [out.path_join("screens.png"), ", ".join(rows), ", ".join(shapes)])
	print("BOTCROWD %d problems, %d close to a limit, %d script errors" % [found.size(), close.size(), errors.seen.size()])
	quit()
