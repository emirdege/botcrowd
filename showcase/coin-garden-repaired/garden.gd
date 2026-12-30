extends GameScreen
## Tap the flowers. Thirty seconds are one day, and the sun shows how much of it is left.

const DAY := 30.0
var left := DAY
var today := 0
var info: Label
var clock: Label
var field: Control
var used := {}
var veil: Control
var bits: Array = []        # petals and coins in the air: [at, speed, color, age, is a coin]

class Flower extends Button:
	var kind := 0
	var age := 0.0

	func _ready() -> void:
		flat = true
		focus_mode = FOCUS_NONE
		tooltip_text = ""
		for s in ["normal", "hover", "pressed", "focus"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())

	func _process(delta: float) -> void:
		age += delta
		queue_redraw()

	func _draw() -> void:
		var k := clampf(age * 4.5, 0, 1)
		var open := 1.0 - pow(1.0 - k, 3.0) + sin(k * PI) * 0.18
		Art.flower(self, size / 2 - Vector2(0, 12), 72, kind, open * (0.92 if button_pressed else 1.0), 0.1 * sin(age * 2.0 + kind), 1.15)

func build() -> void:
	var top := HBoxContainer.new()
	column.add_child(top)
	info = _pill(top)
	space(0, top).size_flags_horizontal = SIZE_EXPAND_FILL
	clock = _pill(top)
	space(0, top).size_flags_horizontal = SIZE_EXPAND_FILL
	button("II", stop, Art.CREAM, Art.DARK, 100, top)
	space(150)
	field = Control.new()
	field.size_flags_vertical = SIZE_EXPAND_FILL
	field.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_child(field)
	Interruptions.can_pause = func() -> bool: return veil == null
	Interruptions.paused.connect(show_pause)
	Interruptions.resumed.connect(_hide_pause)
	await get_tree().process_frame   # the column has its size only now
	for i in Save.data.pots:
		grow()
	_tell()

func _pill(into: Node) -> Label:
	var l := label("", 38, Art.CREAM, false, into)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.size_flags_vertical = SIZE_SHRINK_CENTER
	var b := box(Art.DARK, Art.DARK, false, 40)
	b.border_width_bottom = 0
	b.content_margin_top = 10
	b.content_margin_bottom = 10
	l.add_theme_stylebox_override("normal", b)
	return l

## Fifteen places in three columns, so that no flower grows over another one or out of the screen.
func grow() -> void:
	var free := range(15).filter(func(i: int) -> bool: return not used.has(i))
	if free.is_empty():
		return
	var place: int = free.pick_random()
	var cell := field.size / Vector2(3, 5)
	var f := Flower.new()
	f.kind = randi() % 4
	f.size = Vector2(150, 150)
	field.add_child(f)
	f.position = cell * Vector2(place % 3, place / 3) + (cell - f.size) / 2 + Vector2(randf_range(-18, 18), randf_range(-8, 8))
	used[place] = true
	f.pressed.connect(pick.bind(f, place))

func pick(f: Flower, place: int) -> void:
	var at := f.get_global_rect().get_center()
	f.queue_free()
	used.erase(place)
	today += 1
	Save.data.coins += 1
	Save.changed = true
	Sounds.play((today - 1) % 15)
	var color: Color = [Art.CREAM, Art.RED, Art.YELLOW, Art.PINK][f.kind]
	for i in 9:
		bits.append([at, Vector2.from_angle(TAU * i / 9 + randf()) * randf_range(180, 420), color, 0.0, false])
	bits.append([at, Vector2.ZERO, Art.COIN, 0.0, true])
	grow()
	_tell()

func _tell() -> void:
	info.text = "%d coins" % Save.data.coins
	clock.text = "%d s" % ceili(left)

func stop() -> void:
	Interruptions.pause()

func show_pause() -> void:
	if veil != null:
		return
	Save.write()
	veil = over(func(c: VBoxContainer) -> void:
		label("The garden waits", 54, Art.DARK, true, c)
		label("%d seconds of the day are left." % ceili(left), 34, Art.DARK, false, c)
		button("Go on", Interruptions.resume, Art.RED, Art.CREAM, 118, c)
		button("End the day", _home, Art.YELLOW, Art.DARK, 100, c))

func _hide_pause() -> void:
	if veil != null:
		veil.queue_free()
		veil = null

func _home() -> void:
	Interruptions.resume()
	Save.data.best = maxi(Save.data.best, today)
	go("res://menu.tscn")

func _process(delta: float) -> void:
	super(delta)
	for b: Array in bits:
		b[3] += delta
		if not b[4]:
			b[1] += Vector2(0, 700) * delta
			b[0] += b[1] * delta
	bits = bits.filter(func(b: Array) -> bool: return b[3] < 0.55)
	if veil != null:
		return
	left = maxf(0.0, left - delta)
	_tell()
	if left <= 0.0:
		_end()

func _end() -> void:
	var better: bool = today > Save.data.best
	Save.data.best = maxi(Save.data.best, today)
	Save.write()
	field.visible = false
	veil = over(func(c: VBoxContainer) -> void:
		label("A good day" if today else "A quiet day", 60, Art.DARK, true, c)
		label("%d coins" % today, 76, Art.RED, true, c)
		label("Your best day so far!" if better else "Your best day: %d" % Save.data.best, 34, Art.DARK, false, c)
		button("Another day", go.bind("res://garden.tscn"), Art.RED, Art.CREAM, 118, c)
		button("Home", go.bind("res://menu.tscn"), Art.YELLOW, Art.DARK, 100, c))
	Interruptions.back_steps.append(go.bind("res://menu.tscn"))

func paint() -> void:
	var gone := 1.0 - left / DAY
	draw_rect(Rect2(Vector2.ZERO, size), Art.SKY.lerp(Color("f4a57c"), smoothstep(0.5, 1.0, gone)))
	var ground := field.global_position.y
	Art.sun(self, Vector2(lerpf(size.x * 0.12, size.x * 0.88, gone), ground - 60 - 60 * sin(gone * PI)), 130)
	Art.hill(self, size, ground - 20, 30, 0.6, Art.GRASS)
	for i in range(1, 6):
		var c := Art.GRASS.lerp(Art.LEAF, i / 5.0)
		Art.hill(self, size, ground + field.size.y * i / 5.0 - 30, 14, i * 1.3, c)
	for b: Array in bits:
		var k: float = b[3] / 0.55
		if b[4]:
			Art.coin(self, b[0].lerp(info.get_global_rect().get_center(), ease(k, 2.4)), 26)
		else:
			draw_colored_polygon(Art.oval(b[0], Vector2(15, 7) * (1.0 - k * 0.7), b[1].angle(), 8), b[2])
