extends Control
## A small phone game for the exam: a counter, a shop button and a save. `fault` and `severity` are written in by exam.gd.

const FAULT := ""
const SEVERITY := 0
const PLACE := 0
const SEED := 1
const SAVES := ["user://count.json", "user://album.json", "user://daily.json"]
const NAMES := ["Shop", "Album", "Daily"]
var data: Array[Dictionary] = [{"count": 0}, {"best": 0}, {"days": 1}]
var number := Label.new()

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("16302b"))
	_read()
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	number.add_theme_font_size_override("font_size", 64)
	number.position = Vector2(60, 200)
	add_child(number)
	_button("Pick", Vector2(210, rng.randf_range(600, 700)), Vector2(300, 140)).pressed.connect(_pick)
	for i in 3:
		var size_ := Vector2(200, rng.randf_range(110, 130))
		var at := Vector2(20 + i * 240, 1020 - rng.randf_range(0, 40))
		if FAULT == "off_screen" and i == PLACE:
			var out: float = [0.08, 0.3, 0.6][SEVERITY]    # this share of the button
			at = [Vector2(-size_.x * out, at.y), Vector2(at.x, 1280 - size_.y * (1.0 - out)), Vector2(720 - size_.x * (1.0 - out), at.y)][i]
		_button(NAMES[i], at, size_)
	_show()

func _button(text_: String, at: Vector2, size_: Vector2) -> Button:
	var b := Button.new()
	b.text = text_
	b.name = text_
	b.add_theme_font_size_override("font_size", 36)
	b.position = at
	b.size = size_
	add_child(b)
	return b

func _pick() -> void:
	data[0].count += 1
	data[1].best = maxi(data[1].best, data[0].count)
	_show()
	for i in 3:
		var f := FileAccess.open(SAVES[i], FileAccess.WRITE)
		f.store_string(JSON.stringify(data[i]))

func _show() -> void:
	number.text = "%d flowers" % data[0].count

func _read() -> void:
	for i in 3:
		if not FileAccess.file_exists(SAVES[i]):
			continue
		var text := FileAccess.get_file_as_string(SAVES[i])
		if FAULT == "save" and i == PLACE and (SEVERITY == 2 or SEVERITY == 1 and text != "" or SEVERITY == 0 and text == ""):
			data[i] = JSON.parse_string(text)       # severity 1: only an empty file breaks it, 2: only a file cut in half, 3: both
			continue
		var json := JSON.new()
		if json.parse(text) == OK and json.data is Dictionary:
			data[i].merge(json.data, true)
