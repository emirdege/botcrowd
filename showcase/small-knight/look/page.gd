class_name Page
extends RefCounted
## The book around the game: sky and hills, vines, floors with their lines of text, tears, the castle.

const TEXTS := [
	["in the edge of an old book there lives a very small knight. one night the snails came and began to eat the words,", "for snails are fond of ink. so the knight took up a sword and went from line to line to win the story back."],
	["the second leaf was worse. here two of them sat at supper, and there was", "nothing left of the dragon but the tail. the knight did not laugh. much."],
	["at last came the bishop of the snails, and after him the king, who had eaten the end of the tale. nobody knows", "how it ends, small knight, until you beat him. go on, the castle is near and the flag is waiting for you."]]

class Drawn extends Node2D:
	var paint: Callable
	func _draw() -> void:
		if paint.is_valid():
			paint.call(self)

## A drawing that seldom changes. It is painted once into a picture of its own and then shown as one piece,
## because painting the whole page stroke by stroke costs 4000 draw calls in every frame.
class Still extends Node2D:
	var ink: Drawn
	var canvas := SubViewport.new()

	func _init(paint: Callable, area: Rect2) -> void:
		ink = Page.node(paint)
		ink.position = -area.position
		canvas.transparent_bg = true
		canvas.disable_3d = true
		canvas.size_2d_override = area.size
		canvas.size_2d_override_stretch = true
		canvas.add_child(ink)
		add_child(canvas)
		var picture := Sprite2D.new()
		picture.centered = false
		picture.position = area.position
		picture.texture = canvas.get_texture()
		var blend := CanvasItemMaterial.new()
		blend.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA   # soft edges stay clean
		picture.material = blend
		add_child(picture)

	func _ready() -> void:   # as sharp as this screen shows it, up to what every phone can hold
		var area := Vector2(canvas.size_2d_override)
		var sharp := minf(1.25 * get_viewport().get_screen_transform().get_scale().x, 4096.0 / maxf(area.x, area.y))
		canvas.size = area * sharp
		get_child(1).scale = Vector2.ONE / sharp
		paint_again()

	func paint_again() -> void:
		ink.queue_redraw()
		canvas.render_target_update_mode = SubViewport.UPDATE_ONCE

static func still(paint: Callable, z: int, area: Rect2) -> Still:
	var s := Still.new(paint, area)
	s.z_index = z
	return s

static func node(paint: Callable, z := 0) -> Drawn:
	var d := Drawn.new()
	d.paint = paint
	d.z_index = z
	return d

static func wash(role: String, amount: float) -> Color:
	return Ink.c("paper").lerp(Ink.c(role), amount)

# --- far away ---

static func sky(ci: CanvasItem) -> void:
	if Ink.mode == Ink.LINO:
		var moon := Vector2(640, 246)
		for i in 64:
			var a := TAU * i / 64.0
			var n := Vector2.from_angle(a).orthogonal()
			for k in 3:
				var r0 := 105.0 + k * 135 + 40 * Ink.rnd(i + k * 70)
				var r1 := r0 + 60 + 50 * Ink.rnd(i * 3 + k)
				ci.draw_colored_polygon(PackedVector2Array([moon + Vector2.from_angle(a) * r0 + n * (1.6 + k * .5), moon + Vector2.from_angle(a) * r0 - n * (1.6 + k * .5), moon + Vector2.from_angle(a) * r1]), Color(Ink.c("steel"), 0.42))
		ci.draw_colored_polygon(Ink.oval(moon, Vector2(80, 80), 0, 50), Ink.c("steel"))
		Ink.carve(ci, Ink.oval(moon, Vector2(80, 80), 0, 90), Ink.c("line"), 26.0)
		return
	# a sun of gold leaf with a face, as the old painters gave it
	var sun := Vector2(650, 246)
	for i in 24:
		var a := TAU * i / 24.0
		var p := PackedVector2Array()
		var long := 34.0 if i % 2 == 0 else 22.0
		for s in 7:
			p.append(sun + Vector2.from_angle(a - .1 + .0 * s) * 46 + Vector2.from_angle(a) * long * s / 6.0 + Vector2.from_angle(a).orthogonal() * sin(s * 1.1) * (3.0 if i % 2 == 0 else 0.0))
		for s in 7:
			p.append(sun + Vector2.from_angle(a + .1) * 46 + Vector2.from_angle(a) * long * (6 - s) / 6.0 * .98 + Vector2.from_angle(a).orthogonal() * sin((6 - s) * 1.1) * (3.0 if i % 2 == 0 else 0.0))
		ci.draw_colored_polygon(PackedVector2Array([p[0], p[3], p[6], p[10], p[13]]), Ink.c("gold") if i % 2 == 0 else wash("red", .6))
	Ink.shape(ci, Ink.oval(sun, Vector2(44, 44), 0, 40), "gold", 2.0)
	var l := Color(Ink.c("line"), .75)
	for x: float in [-14.0, 14.0]:
		ci.draw_arc(sun + Vector2(x, -6), 7, PI * .1, PI * .9, 10, l, 2.0, true)
		ci.draw_arc(sun + Vector2(x, -12), 9, PI * 1.2, PI * 1.8, 10, l, 1.6, true)
		ci.draw_circle(sun + Vector2(x * 1.5, 10), 6, Color(Ink.c("red"), .4))
	Ink.line(ci, PackedVector2Array([sun + Vector2(0, -8), sun + Vector2(-4, 6), sun + Vector2(2, 7)]), l, 1.8)
	ci.draw_arc(sun + Vector2(0, 10), 12, PI * .15, PI * .85, 12, l, 2.2, true)
	# ribbons of cloud
	for i in 7:
		var at := Vector2(-60 + i * 260, 170 + 55 * Ink.rnd(i + 4))
		if absf(at.x + 60 - sun.x) < 150:
			continue
		for k in 3:
			var p := PackedVector2Array()
			for s in 25:
				p.append(at + Vector2(s * 6.0 + k * 9, k * 8 - absf(sin(s * PI / 6.0)) * (8 - k * 1.5)))
			Ink.line(ci, p, wash("cloth", .42 - k * .1), 2.6 - k * .5)

static func tower(ci: CanvasItem, at: Vector2, w: float, h: float, wall: Color, roof: Color, l: Color) -> void:
	ci.draw_rect(Rect2(at.x - w / 2, at.y - h, w, h), wall)
	ci.draw_polyline(PackedVector2Array([at + Vector2(-w / 2, 0), at + Vector2(-w / 2, -h), at + Vector2(w / 2, -h), at + Vector2(w / 2, 0)]), l, 1.5, true)
	var r := PackedVector2Array([at + Vector2(-w * .68, -h), at + Vector2(0, -h - w * 1.5), at + Vector2(w * .68, -h)])
	ci.draw_colored_polygon(r, roof)
	r.append(r[0])
	ci.draw_polyline(r, l, 1.5, true)
	ci.draw_colored_polygon(Ink.oval(at + Vector2(0, -h * .7), Vector2(w * .1, w * .2), 0, 10), l)

static func hills(ci: CanvasItem, seed_: int, base: float, high: float, amount: float, wide: float) -> void:
	var lino := Ink.mode == Ink.LINO
	var top := PackedVector2Array()
	for i in int(wide / 12.0) + 2:
		var x := i * 12.0 - 40
		top.append(Vector2(x, base - high * (.5 + .5 * sin(x * .0085 + seed_)) - high * .3 * sin(x * .021 + seed_ * 2)))
	var l := wash("line", amount * .9) if not lino else Color(Ink.c("steel"), .25 + amount * .35)
	for i in range(3 + seed_ % 3, top.size() - 4, 9 if not lino else 13):
		var at := top[i] + Vector2(0, 8)
		if (i / 9 + seed_) % 3 == 0:
			var wall := wash("steel", .5) if not lino else Ink.c("line")
			var roof := wash("red", amount) if not lino else Ink.c("line")
			tower(ci, at + Vector2(-17, 0), 15, 36, wall, roof, l)
			tower(ci, at + Vector2(17, 0), 15, 30, wall, roof, l)
			tower(ci, at, 21, 50, wall, roof, l)
		else:
			ci.draw_line(at, at + Vector2(0, -26), l, 3.0, true)
			for k in 3:
				var crown := Ink.oval(at + Vector2(-11 + k * 11, -32 - (11 if k == 1 else 0)), Vector2(11, 11), 0, 16)
				ci.draw_colored_polygon(crown, wash("leaf", amount) if not lino else Ink.c("line"))
				crown.append(crown[0])
				ci.draw_polyline(crown, l, 1.3, true)
				if not lino:
					for m in 4:
						ci.draw_circle(at + Vector2(-15 + k * 11 + m * 3, -30 - (11 if k == 1 else 0) - (m % 2) * 5), 1.3, wash("gold", .8))
	var land := top.duplicate()
	land.append(Vector2(top[-1].x, 620))
	land.append(Vector2(top[0].x, 620))
	ci.draw_colored_polygon(land, wash("leaf", amount * .75) if not lino else Ink.c("line"))
	ci.draw_polyline(top, l, 1.8, true)
	for row in range(1, 7):   # furrows follow the hill
		for i in range((row * 5) % 7, top.size() - 6, 8):
			var f := PackedVector2Array()
			for k in 5:
				f.append(top[i + k] + Vector2(0, row * 15 + sin(k * .8) * 2))
			Ink.line(ci, f, Color(l, l.a * (.5 if not lino else .8)), 1.2 if not lino else 2.0)

# --- vines: a pale drawing until the snail is beaten, then they are painted ---

static func vine(ci: CanvasItem, root: Vector2, side: float, size: float, grown: float, painted: bool) -> void:
	var path := PackedVector2Array()
	var heart := root + Vector2(side * size * .55, -size * 1.35)
	for i in 14:
		var k := i / 13.0
		path.append(root.bezier_interpolate(root + Vector2(-side * size * .5, -size * .5), heart + Vector2(-side * size * .62, size * .55), heart + Vector2(-side * size * .62, 0), k))
	for i in 46:
		var k := i / 45.0
		path.append(heart + Vector2(-side, 0).rotated(side * k * TAU * 1.45) * size * .62 * (1.0 - k * .82))
	var lino := Ink.mode == Ink.LINO
	var count := maxi(2, int(path.size() * grown))
	var stem := (wash("leaf", .8) if not lino else Color(Ink.c("steel"), .85)) if painted else (wash("line", .24) if not lino else Color(Ink.c("steel"), .22))
	Ink.line(ci, path.slice(0, count), stem, 4.4 if painted else 1.4)
	if painted and not lino:
		Ink.line(ci, path.slice(0, count), wash("line", .55), 1.1)
	for i in range(5, count - 1, 5):
		var out := (path[i] - path[i - 1]).orthogonal().normalized() * (1.0 if (i / 5) % 2 == 0 else -1.0)
		if i > 34:
			out = (path[i] - heart).normalized()
		var s := size * (.17 if i < 42 else .11) * clampf((count - i) / 8.0, 0.1, 1.0)
		if not painted:
			s *= .9
		var leaf := PackedVector2Array()
		for k in 15:   # three lobes
			var a := PI * 1.5 * (k / 14.0 - .5)
			leaf.append(path[i] + out * s * .9 + out.rotated(a) * s * (.75 + .38 * cos(a * 4.0)))
		leaf.append(path[i] + out * 2)
		if painted:
			ci.draw_colored_polygon(leaf, wash("leaf" if (i / 5) % 3 else "bloom", .72) if not lino else (Ink.c("steel") if (i / 5) % 3 else Ink.c("red")))
		leaf.append(leaf[0])
		if not (lino and painted):
			ci.draw_polyline(leaf, wash("line", .62) if painted else stem, 1.2, true)
		if painted and i % 10 == 5 and s > 5:
			ci.draw_circle(path[i] - out * 9, 3.4, Ink.c("gold"), true, -1, true)
			ci.draw_arc(path[i] - out * 9, 3.4, 0, TAU, 12, wash("line", .6), 1.0, true)
	if grown > .92 or not painted:
		var r := size * .2 * (1.0 if not painted else clampf((grown - .92) / .08, .15, 1))   # never zero, a flat petal cannot be drawn
		for k in 6:
			var petal := Ink.oval(heart + Vector2.from_angle(TAU * k / 6) * r * .8, Vector2(r * .62, r * .45), TAU * k / 6, 14)
			if painted:
				ci.draw_colored_polygon(petal, wash("bloom", .9) if not lino else Ink.c("red"))
			petal.append(petal[0])
			ci.draw_polyline(petal, wash("line", .7) if painted else stem, 1.3, true)
		if painted:
			ci.draw_circle(heart, r * .45, Ink.c("gold"), true, -1, true)

# --- the ground ---

static func ground(ci: CanvasItem, r: Rect2, n: int) -> void:
	var lino := Ink.mode == Ink.LINO
	if r.size.y < 40:   # a shelf: a painted bar, as scribes used to fill a short line
		var ends := 9.0
		for side: float in [-1.0, 1.0]:
			var e := Vector2(r.get_center().x + side * r.size.x / 2, r.get_center().y)
			Ink.shape(ci, Ink.smooth(PackedVector2Array([e + Vector2(0, -9), e + Vector2(side * 14, -7), e + Vector2(side * 26, 3), e + Vector2(side * 13, 6), e + Vector2(0, 9)]), true), "leaf", 1.8)
		Ink.shape(ci, PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y)]), "red" if n % 2 else "shell1", 2.2, false, false)
		ci.draw_rect(Rect2(r.position + Vector2(1, 1), Vector2(r.size.x - 2, 4)), Ink.c("gold"))
		ci.draw_line(r.position + Vector2(0, 5.5), r.position + Vector2(r.size.x, 5.5), Ink.c("line"), 1.4)
		var x := r.position.x + 12
		while x < r.end.x - ends:
			ci.draw_arc(Vector2(x, r.position.y + 13), 4.0, PI, TAU, 8, Ink.c("steel"), 1.5, true)
			ci.draw_circle(Vector2(x + 6, r.position.y + 13), 1.3, Ink.c("steel"))
			x += 12
		return
	# the frame of the picture is what you walk on
	if not lino:
		ci.draw_rect(Rect2(r.position + Vector2(0, 14), Vector2(r.size.x, 200)), wash("steel", .38))
	else:
		ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 200)), Ink.c("line"))
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 15)), Ink.c("shell1") if not lino else Ink.c("steel"))
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 5)), Ink.c("gold"))
	var x := r.position.x + 10
	var i := 0
	while x < r.end.x - 6:
		if lino:
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 2, r.position.y + 15), Vector2(x + 2, r.position.y + 15), Vector2(x + 1, r.position.y + 6 - 3 * Ink.rnd(i))]), Ink.c("line"))
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x + 2, r.position.y + 14), Vector2(x + 6, r.position.y + 14), Vector2(x + 4, r.position.y + 20 + 6 * Ink.rnd(i * 3))]), Ink.c("steel"))
			x += 9
		else:
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 6, r.position.y + 10), Vector2(x, r.position.y + 6.5), Vector2(x + 6, r.position.y + 10), Vector2(x, r.position.y + 13.5)]), Ink.c("steel") if i % 2 else Ink.c("red"))
			x += 15
		i += 1
	if not lino:
		for y: float in [0.0, 5.0, 15.0]:
			ci.draw_line(r.position + Vector2(0, y), r.position + Vector2(r.size.x, y), Ink.c("line"), 2.2 if y == 0 else 1.4)

## Words with their places: [text, position, floor]. Space is spread, so that lines end together.
static func words(r: Rect2, n: int) -> Array:
	var out := []
	for row in 2:
		var list: PackedStringArray = TEXTS[n][row].split(" ")
		var full := 0.0
		for w in list:
			full += Ink.text_width(w, 12.0)
		var gap := minf((r.size.x - 44 - full) / (list.size() - 1), 15)
		var x := r.position.x + 24
		for w in list:
			out.append([w, Vector2(x, r.position.y + 39 + row * 31)])
			x += Ink.text_width(w, 12.0) + gap
	return out

static func tear(ci: CanvasItem, a: float, b: float) -> void:
	for pass_ in 2:
		var p := PackedVector2Array()
		var grow := 5.0 if pass_ == 0 else 0.0
		for i in 13:
			var k := i / 12.0
			p.append(Vector2(lerpf(a - grow, b + grow, k), 462 - grow + sin(k * PI) * 16 + 7 * (Ink.rnd(i + a) - .5)))
		for i in 8:
			p.append(Vector2(b + grow - 4 * Ink.rnd(i + b), 472 + i * 24))
		for i in 8:
			p.append(Vector2(a - grow + 4 * Ink.rnd(i + 3), 640 - i * 24))
		if Ink.mode == Ink.LINO:
			ci.draw_colored_polygon(p, Ink.c("steel") if pass_ == 0 else Ink.c("hole"))
		else:
			ci.draw_colored_polygon(p, wash("line", .35) if pass_ == 0 else Ink.c("hole"))
	for i in 5:   # threads across it: the scribe tried to mend the page
		var y := 480.0 + i * 17
		ci.draw_line(Vector2(a - 9, y), Vector2(a + 15, y + 5), wash("wood", .8), 2.0, true)
		ci.draw_line(Vector2(b + 9, y), Vector2(b - 15, y + 7), wash("wood", .8), 2.0, true)

## The first letter of the book, with the name of the game beside it.
static func title(ci: CanvasItem) -> void:
	var o := Vector2(196, 144)
	var lino := Ink.mode == Ink.LINO
	Ink.shape(ci, PackedVector2Array([o, o + Vector2(108, 0), o + Vector2(108, 108), o + Vector2(0, 108)]), "gold", 3.0, false, false)
	Ink.shape(ci, PackedVector2Array([o + Vector2(7, 7), o + Vector2(101, 7), o + Vector2(101, 101), o + Vector2(7, 101)]), "red", 1.8, false, false)
	if not lino:
		for i in 16:
			var p := o + Vector2(16 + (i % 4) * 25, 16 + (i / 4) * 25)
			ci.draw_colored_polygon(KnightArt.star(p, 5), Color(Ink.c("gold"), .75))
	var s := Ink.smooth(Ink.moved(Ink.pts([79, 34, 66, 20, 44, 19, 30, 34, 38, 50, 62, 58, 74, 72, 62, 88, 40, 88, 27, 74]), o), false, 8)
	for w: float in [23.0, 18.0]:
		for i in s.size():
			ci.draw_circle(s[i], (w / 2) * (.55 + .6 * sin(PI * i / (s.size() - 1.0))), Ink.c("line") if w > 20 else (Ink.c("steel")), true, -1, true)
	for side: float in [-1.0, 1.0]:
		ci.draw_circle(s[0] if side > 0 else s[-1], 7, Ink.c("line"), true, -1, true)
		ci.draw_circle(s[0] if side > 0 else s[-1], 4.6, Ink.c("gold"), true, -1, true)
	Ink.text(ci, o + Vector2(122, 46), "mall", 33, Ink.c("line") if not lino else Ink.c("steel"))
	Ink.text(ci, o + Vector2(122, 104), "knight", 33, Ink.c("red"))

static func castle(ci: CanvasItem) -> void:
	var g := 460.0
	for t: Array in [[2585, 34, 120], [2715, 34, 120], [2620, 30, 165], [2680, 30, 165], [2650, 46, 200]]:
		var x: float = t[0]
		var w: float = t[1]
		var h: float = t[2]
		Ink.shape(ci, PackedVector2Array([Vector2(x - w / 2, g), Vector2(x - w / 2, g - h), Vector2(x + w / 2, g - h), Vector2(x + w / 2, g)]), "paper" if Ink.mode == Ink.PAGE else "steel", 2.0, false, true)
		Ink.shape(ci, PackedVector2Array([Vector2(x - w * .65, g - h), Vector2(x, g - h - w * 1.35), Vector2(x + w * .65, g - h)]), "bloom", 2.0)
		Ink.shape(ci, Ink.oval(Vector2(x, g - h - w * 1.35 - 3), Vector2(4, 4), 0, 10), "gold", 1.4, false, false)
		Ink.shape(ci, Ink.oval(Vector2(x, g - h + 24), Vector2(4, 8), 0, 12), "dark", 1, false, false)
		if Ink.mode == Ink.PAGE:
			for i in int(h / 14):
				var bx := x - w * .35 + (i % 3) * w * .25
				ci.draw_line(Vector2(bx, g - 8 - i * 14), Vector2(bx + 7, g - 8 - i * 14), wash("line", .45), 1.2)
	Ink.shape(ci, PackedVector2Array([Vector2(2570, g), Vector2(2570, g - 62), Vector2(2582, g - 62), Vector2(2582, g - 72), Vector2(2598, g - 72), Vector2(2598, g - 62), Vector2(2614, g - 62), Vector2(2614, g - 72), Vector2(2630, g - 72), Vector2(2630, g - 62), Vector2(2670, g - 62), Vector2(2670, g - 72), Vector2(2686, g - 72), Vector2(2686, g - 62), Vector2(2702, g - 62), Vector2(2702, g - 72), Vector2(2718, g - 72), Vector2(2718, g - 62), Vector2(2730, g - 62), Vector2(2730, g)]), "steel", 2.0, false, false)
	Ink.shape(ci, Ink.smooth(PackedVector2Array([Vector2(2632, g), Vector2(2632, g - 34), Vector2(2650, g - 54), Vector2(2668, g - 34), Vector2(2668, g)]), false) , "wood", 2.0, false, false)

static func flag(ci: CanvasItem, time: float, high: float) -> void:
	Ink.shape(ci, Ink.pts([-3, 45, -3, -100, 3, -100, 3, 45]), "wood", 2.0, false, false)
	Ink.shape(ci, Ink.oval(Vector2(0, -104), Vector2(6, 6), 0, 14), "gold", 1.8, false, false)
	var y := lerpf(-10, -92, high)
	var cloth := PackedVector2Array()
	for i in 13:
		cloth.append(Vector2(3 + i * 5.2, y + sin(time * 4.5 - i * .55) * i * .42))
	cloth.append(Vector2(50, y + 20 + sin(time * 4.5 - 5.5) * 5))
	for i in range(12, -1, -1):
		cloth.append(Vector2(3 + i * 5.2, y + 40 + sin(time * 4.5 - i * .55 - .3) * i * .42))
	Ink.shape(ci, cloth, "gold", 2.0, false, true)
	Ink.shape(ci, KnightArt.star(Vector2(24, y + 20 + sin(time * 4.5 - 2.6) * 2), 11), "red", 1.3, false, false)
