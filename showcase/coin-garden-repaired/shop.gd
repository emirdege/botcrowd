extends GameScreen

const PRICE := 20
const MOST := 12
var coins: Label
var owned: Label
var buy: Button
var back: Button
var picture: Control

func build() -> void:
	var top := HBoxContainer.new()
	column.add_child(top)
	button("Home", go.bind("res://menu.tscn"), Art.CREAM, Art.DARK, 100, top).autowrap_mode = TextServer.AUTOWRAP_OFF
	space(0, top).size_flags_horizontal = SIZE_EXPAND_FILL
	coins = label("", 40, Art.DARK, false, top)
	coins.autowrap_mode = TextServer.AUTOWRAP_OFF
	coins.size_flags_vertical = SIZE_SHRINK_CENTER
	space()
	var c := card()
	label("Flower pot", 64, Art.RED, true, c)
	picture = Control.new()
	picture.custom_minimum_size.y = 300
	picture.clip_contents = true
	picture.draw.connect(_picture)
	c.add_child(picture)
	label("One more flower grows at the same time. Pots stay yours for ever.", 34, Art.DARK, false, c)
	owned = label("", 34, Art.DARK, false, c)
	buy = button("", _buy, Art.RED, Art.CREAM, 124, c)
	back = button("Give one back for %d" % PRICE, _refund, Art.YELLOW, Art.DARK, 100, c)
	space()
	Interruptions.back_steps.append(go.bind("res://menu.tscn"))
	_tell()

func _tell() -> void:
	var d: Dictionary = Save.data
	coins.text = "%d coins" % d.coins
	owned.text = "You have %d of %d" % [d.pots, MOST]
	buy.disabled = d.coins < PRICE or d.pots >= MOST
	buy.text = "Your garden is full" if d.pots >= MOST else ("Buy for %d coins" % PRICE if d.coins >= PRICE else "%d more coins needed" % (PRICE - d.coins))
	back.disabled = d.pots <= 1
	picture.queue_redraw()

func _buy() -> void:
	Save.data.coins -= PRICE
	Save.data.pots += 1
	Sounds.play(7)
	Save.write()
	_tell()

func _refund() -> void:
	Save.data.pots -= 1
	Save.data.coins += PRICE
	Save.write()
	_tell()

func _picture() -> void:
	var s := picture.size
	picture.draw_rect(Rect2(Vector2(0, 0), s), Color("fbe3c0"))
	Art.sun(picture, Vector2(s.x / 2, s.y * 0.52), 148)
	picture.draw_rect(Rect2(0, s.y - 40, s.x, 40), Art.LEAF)
	for i in 3:
		var x := s.x * (0.2 + 0.3 * i)
		Art.flower(picture, Vector2(x, 100 - 18 * (i % 2)), 62, i + 1, 1.0, 0.05, 1.6)
		Art.pot(picture, Vector2(x, s.y - 16), 124, Color("9c3118") if i == 1 else Art.EARTH)

func paint() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Art.SKY)
	Art.hill(self, size, size.y - 330, 60, 0.4, Art.GRASS)
	Art.hill(self, size, size.y - 170, 40, 2.0, Art.LEAF)
