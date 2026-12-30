extends Node2D
## Scrap Quilt: drag three scraps of cloth onto the quilt. Full rows and columns are sewn up and leave room again.
## The game has mistakes on purpose, and their repairs. The buttons at the bottom switch; look for `repaired`.

const Patches := preload("res://patches.gd")
const CELLS := 7
const CELL := 64.0
const SMALL := 0.44                   # size of a scrap while it lies in the basket
const SHAPES := [[[0, 0]], [[0, 0], [1, 0]], [[0, 0], [0, 1]], [[0, 0], [1, 0], [2, 0]], [[0, 0], [0, 1], [0, 2]],
	[[0, 0], [1, 0], [0, 1], [1, 1]], [[0, 0], [0, 1], [1, 1]], [[1, 0], [0, 1], [1, 1]], [[0, 0], [1, 0], [0, 1]],
	[[0, 0], [0, 1], [0, 2], [1, 2]], [[0, 0], [1, 0], [2, 0], [2, 1]], [[0, 0], [1, 0], [2, 0], [1, 1]],
	[[1, 0], [2, 0], [0, 1], [1, 1]], [[0, 0], [1, 0], [0, 1], [1, 1], [0, 2], [1, 2]]]

var repaired := false
var quilt := {}             # Vector2i: which cloth
var basket: Array[Dictionary] = []   # {"cells", "size", "cloth"}
var score := 0
var best := 0
var over := false
var above := 170.0          # how far a scrap floats above the finger, or the hand would hide it
var basket_at := 104.0      # how far the basket lies below the quilt
var held := -1              # the scrap under the finger, -1 for none
var finger := Vector2.ZERO
var sewn := {}              # cells that were just cleared: seconds left
var board := Rect2()        # where the quilt lies on the screen

var top_ := Node2D.new()    # what floats above everything else
var score_label := Label.new()
var best_label := Label.new()
var safe := SafeArea.new()
var plain := MarginContainer.new()
var column := VBoxContainer.new()
var window := PanelContainer.new()
var new_button := Button.new()
var again_button := Button.new()
var with_mistake := Button.new()
var with_repair := Button.new()
var save := SaveFile.new("user://best.save", 1, {"best": 0, "score": 0, "quilt": {}, "basket": []})

func _ready() -> void:
	_build()
	get_viewport().size_changed.connect(_lay_out)
	_lay_out.call_deferred()
	set_repaired(false)

func new_game() -> void:
	quilt.clear()
	sewn.clear()
	basket.assign([_scrap(), _scrap(), _scrap()])
	score = 0
	over = false
	held = -1
	_save()
	_show()

## One tap threw the whole quilt away. Now the button asks first.
func _ask() -> void:
	if not repaired or quilt.is_empty() or new_button.text == "Really?":
		new_button.text = "New quilt"
		new_game()
		return
	new_button.text = "Really?"
	await get_tree().create_timer(2.5).timeout
	new_button.text = "New quilt"

func set_repaired(on: bool) -> void:
	repaired = on
	column.reparent(safe if on else plain, false)
	# The mistake: a scrap floats 170 above the finger, so over the basket it already lies on the quilt, and a tap
	# was taken as a move. Now the two do not overlap: a scrap let go over the basket goes back into it.
	above = 110.0 if on else 170.0
	basket_at = 160.0 if on else 104.0
	again_button.theme_type_variation = &"Strong" if on else &""   # it was as pale as the window around it
	new_game() if not _load() else _show()
	_lay_out()

func _scrap() -> Dictionary:
	var cells: Array[Vector2i] = []
	var size := Vector2i.ONE
	for c: Array in SHAPES.pick_random():
		cells.append(Vector2i(c[0], c[1]))
		size = size.max(cells[-1] + Vector2i.ONE)
	return {"cells": cells, "size": size, "cloth": randi() % Patches.CLOTH.size()}

# ---- the save ----

## true if there was a game to go on with
func _load() -> bool:
	if not repaired:
		if FileAccess.file_exists("user://quilt.dat"):
			best = FileAccess.open("user://quilt.dat", FileAccess.READ).get_var()
		return false
	save.read()
	best = save.data.best
	if save.data.basket.size() != 3:
		return false
	score = save.data.score
	quilt = save.data.quilt
	basket.assign(save.data.basket)
	held = -1
	over = not basket.any(fits_somewhere)
	return true

func _save() -> void:
	var record := score > best
	best = maxi(best, score)
	if repaired:
		save.data = {"best": best, "score": score, "quilt": quilt, "basket": basket}
		save.write()
	elif record:
		# The mistake: opening the file empties it. If the phone stops the game now, the best score is gone, and the
		# next start fails on the half file. The quilt itself was not saved at all.
		FileAccess.open("user://quilt.dat", FileAccess.WRITE).store_var(best)

# ---- the finger ----

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and held >= 0:
		finger = event.position
		_show()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		finger = event.position
		if event.pressed:
			_pick_up()
		elif repaired and event.canceled:   # the phone took the finger away, for example for a gesture
			held = -1
			_show()
		elif held >= 0:
			_let_go()

func _pick_up() -> void:
	if over:
		return
	for i in 3:
		if Rect2(place(i) - Vector2(75, 60), Vector2(150, 120)).has_point(finger):
			held = i
			_show()

func _let_go() -> void:
	var scrap := basket[held]
	var at := target()
	if fits(scrap, at) and not over_basket():
		_sew(scrap, at)
		basket[held] = _scrap()
		over = not basket.any(fits_somewhere)
		_save()
	held = -1
	_show()

func _notification(what: int) -> void:
	# A call or the home button while a scrap is in the hand
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and repaired and held >= 0:
		held = -1
		_show()

func over_basket() -> bool:
	return repaired and finger.y > board.end.y + 100.0

## The cell under the top left corner of the scrap in the hand.
func target() -> Vector2i:
	var corner: Vector2 = finger - Vector2(0, above) - Vector2(basket[held].size) * CELL / 2.0 - board.position
	return Vector2i((corner / CELL).round())

func place(i: int) -> Vector2:
	return Vector2(board.get_center().x + (i - 1) * 160.0, board.end.y + basket_at)

# ---- the rules ----

func fits(scrap: Dictionary, at: Vector2i) -> bool:
	return scrap.cells.all(func(c: Vector2i) -> bool:
		return Rect2i(0, 0, CELLS, CELLS).has_point(c + at) and not quilt.has(c + at))

func fits_somewhere(scrap: Dictionary) -> bool:
	for i in CELLS * CELLS:
		if fits(scrap, Vector2i(i % CELLS, floori(float(i) / CELLS))):
			return true
	return false

func _sew(scrap: Dictionary, at: Vector2i) -> void:
	for c: Vector2i in scrap.cells:
		quilt[c + at] = scrap.cloth
	var full: Array[Vector2i] = []
	var lines := 0
	for i in CELLS:
		for line: Array in [range(CELLS).map(func(j: int) -> Vector2i: return Vector2i(j, i)), range(CELLS).map(func(j: int) -> Vector2i: return Vector2i(i, j))]:
			if line.all(func(c: Vector2i) -> bool: return quilt.has(c)):
				full.append_array(line)
				lines += 1
	for c in full:
		sewn[c] = 0.35
		quilt.erase(c)
	score += scrap.cells.size() + 10 * lines * lines

# ---- the picture ----

func _process(delta: float) -> void:
	if not sewn.is_empty():
		for c: Vector2i in sewn.keys():
			sewn[c] -= delta
			if sewn[c] <= 0.0:
				sewn.erase(c)
		queue_redraw()

func _show() -> void:
	score_label.text = str(score)
	best_label.text = "Best %d" % best
	window.visible = over
	with_mistake.disabled = not repaired
	with_repair.disabled = repaired
	queue_redraw()
	top_.queue_redraw()

func _draw() -> void:
	var all := get_viewport_rect()
	draw_rect(all, Patches.LINEN)
	for i in int(all.size.y / 9.0) + 1:
		draw_line(Vector2(0, i * 9), Vector2(all.size.x, i * 9), Color(Patches.INK, 0.035), 2.0)
	for i in int(all.size.x / 9.0) + 1:
		draw_line(Vector2(i * 9, 0), Vector2(i * 9, all.size.y), Color(1, 1, 1, 0.13), 2.0)
	draw_rect(Rect2(board.grow(18).position + Vector2(0, 7), board.grow(18).size), Color(Patches.INK, 0.2))
	draw_rect(board.grow(18), Patches.INDIGO)
	Patches.stitches(self, board.grow(9), Color(Patches.THREAD, 0.8), 2.5)
	draw_rect(board, Patches.COTTON)
	for i in range(1, CELLS):
		for j in CELLS * 4:
			var a := (j + 0.25) * CELL / 4.0
			var b := (j + 0.75) * CELL / 4.0
			draw_line(board.position + Vector2(a, i * CELL), board.position + Vector2(b, i * CELL), Color(Patches.INK, 0.16), 1.5)
			draw_line(board.position + Vector2(i * CELL, a), board.position + Vector2(i * CELL, b), Color(Patches.INK, 0.16), 1.5)
	for c: Vector2i in quilt:
		Patches.patch(self, Rect2(board.position + Vector2(c) * CELL, Vector2.ONE * CELL), quilt[c])
	for c: Vector2i in sewn:
		var big: float = sewn[c] / 0.35
		draw_rect(Rect2(board.position + (Vector2(c) + Vector2.ONE * (1.0 - big) / 2.0) * CELL, Vector2.ONE * CELL * big), Patches.THREAD)
	for i in basket.size():
		draw_circle(place(i), 70, Color(Patches.INK, 0.07))
		if i != held:
			_scrap_at(self, basket[i], place(i), CELL * SMALL, 1.0 if fits_somewhere(basket[i]) else 0.35)

func _draw_top() -> void:
	if held < 0:
		return
	var at := target()
	if fits(basket[held], at) and not over_basket():
		for c: Vector2i in basket[held].cells:
			top_.draw_rect(Rect2(board.position + Vector2(c + at) * CELL, Vector2.ONE * CELL), Color(Patches.CLOTH[basket[held].cloth], 0.3))
	_scrap_at(top_, basket[held], finger - Vector2(0, above), CELL, 0.92)

func _scrap_at(on: CanvasItem, scrap: Dictionary, middle: Vector2, cell: float, alpha: float) -> void:
	for c: Vector2i in scrap.cells:
		Patches.patch(on, Rect2(middle + (Vector2(c) - Vector2(scrap.size) / 2.0) * cell, Vector2.ONE * cell), scrap.cloth, alpha)

func _lay_out() -> void:
	# The mistake was to use the whole screen. SafeArea keeps the buttons away from the camera and the system bar.
	var around: MarginContainer = safe if repaired else plain
	var high := get_viewport_rect().size.y
	var above := float(around.get_theme_constant("margin_top")) + 78.0
	var below := float(around.get_theme_constant("margin_bottom")) + 78.0
	var room := high - above - below - CELLS * CELL - basket_at - 76.0
	board = Rect2(roundf((get_viewport_rect().size.x - CELLS * CELL) / 2.0), above + maxf(28.0, room / 2.0), CELLS * CELL, CELLS * CELL)
	_show()

func _build() -> void:
	top_.draw.connect(_draw_top)
	add_child(top_)
	var layer := CanvasLayer.new()
	add_child(layer)
	var look := Theme.new()
	var font := FontVariation.new()
	font.base_font = load("res://fonts/Outfit.ttf")
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
	look.default_font = font
	look.default_font_size = 24
	look.set_color("font_color", "Label", Patches.INK)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		look.set_stylebox(state, "Button", StyleBoxEmpty.new() if state == "focus" else Patches.box(Patches.INDIGO if state == "disabled" else Patches.COTTON))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		look.set_color(state, "Button", Patches.INK)
	look.set_color("font_disabled_color", "Button", Patches.THREAD)
	look.set_type_variation("Strong", "Button")
	for state: String in ["normal", "hover", "pressed"]:
		look.set_stylebox(state, "Strong", Patches.box(Patches.INDIGO))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		look.set_color(state, "Strong", Patches.THREAD)
	safe.extra = 18
	safe.theme = look
	safe.minimum_size_changed.connect(_lay_out)
	layer.add_child(safe)
	plain.theme = look
	plain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		plain.add_theme_constant_override(side, 18)
	layer.add_child(plain)
	plain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plain.add_child(column)
	var row := HBoxContainer.new()
	column.add_child(row)
	best_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 16)
	score_label.add_theme_font_size_override("font_size", 52)
	row.add_child(score_label)
	row.add_child(best_label)
	_button(row, new_button, "New quilt", _ask)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(gap)
	var switch := HBoxContainer.new()
	switch.alignment = BoxContainer.ALIGNMENT_CENTER
	switch.add_theme_constant_override("separation", 12)
	column.add_child(switch)
	_button(switch, with_mistake, "With the mistake", set_repaired.bind(false))
	_button(switch, with_repair, "Repaired", set_repaired.bind(true))
	window.theme = look
	var paper := Patches.box(Patches.COTTON, 24)
	paper.set_content_margin_all(28)
	paper.set_border_width_all(6)
	paper.border_color = Patches.INDIGO
	window.add_theme_stylebox_override("panel", paper)
	layer.add_child(window)
	window.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	window.grow_horizontal = Control.GROW_DIRECTION_BOTH
	window.grow_vertical = Control.GROW_DIRECTION_BOTH
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 20)
	window.add_child(words)
	var text := Label.new()
	text.text = "No scrap fits any more"
	words.add_child(text)
	_button(words, again_button, "Start again", new_game)

func _button(into: Node, button: Button, words: String, does: Callable) -> void:
	button.text = words
	button.custom_minimum_size = Vector2(0, 78)
	button.pressed.connect(does)
	into.add_child(button)
