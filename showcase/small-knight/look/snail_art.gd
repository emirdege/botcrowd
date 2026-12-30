class_name SnailArt
extends Node2D
## A snail that eats books. `kind` 0 to 4 gives each its own shell and hat. The foot is at y = 18.

var kind := 0
var wounds := 0
var hit := 9.0      # seconds since the last hit
var from := 1.0
var time := 0.0
var saddle := false
var trophy := false  # wears the knight's plume on the loss page

func _ready() -> void:
	time = kind * 1.37

func _process(delta: float) -> void:
	time += delta
	hit += delta
	queue_redraw()

func _draw() -> void:
	var kick := maxf(0.0, 1.0 - hit * 5.0)
	var crawl := sin(time * 5.0)
	var pull := kick * 9.0
	draw_set_transform(Vector2(from * kick * 9.0, 0), 0.0, Vector2(1.0 - kick * 0.12, 1.0 + kick * 0.10))
	var head := Vector2(31 + crawl * 1.5 - pull, -17 + sin(time * 2.5) * 1.5 + pull)
	# horns with eyes
	for i in 2:
		var root := head + Vector2(-3 + i * 7, -7)
		var eye := root + Vector2(-3 + i * 9 + sin(time * 3.0 + i) * 1.5, -15 + i * 3 + pull)
		Ink.line(self, PackedVector2Array([root, eye]), Ink.c("line"), 7.0)
		Ink.line(self, PackedVector2Array([root, eye]), Ink.c("skin"), 3.6)
		Ink.shape(self, Ink.oval(eye, Vector2(5.2, 5.2), 0, 14), "steel", 1.6, false, false)
		draw_circle(eye + Vector2(1.7, 0.8), 2.1, Ink.c("dark"))
		draw_line(eye + Vector2(-5, -5.5), eye + Vector2(5, -2.5), Ink.c("line"), 2.6, true)   # an angry lid
	# foot and neck
	Ink.shape(self, Ink.smooth(Ink.pts([-41 - crawl * 2.5, 18, -26, 9, 0, 8, 13, 2, 18, -14 + pull, head.x - 6, head.y - 8, head.x + 7, head.y - 6, head.x + 11, head.y + 3, head.x + 5, head.y + 10, 28 - pull * .5, 5, 31 + crawl * 1.5, 18, 0, 18.5]), true), "skin", 2.1, true)
	for i in 6:
		draw_line(Vector2(-25 + i * 9 + crawl, 12.5), Vector2(-28 + i * 9 + crawl, 17), Color(Ink.c("line"), 0.55), 1.2, true)
	# the mouth chews a scrap of the page
	var chew := absf(sin(time * 6.0)) * 4.0
	var mouth := head + Vector2(6, 3)
	if not trophy and not saddle:
		Ink.shape(self, Ink.pts([mouth.x + 1, mouth.y - 3, mouth.x + 14, mouth.y - 5, mouth.x + 12, mouth.y + 1, mouth.x + 15, mouth.y + 6, mouth.x + 1, mouth.y + 5]), "steel", 1.2, false, false)
		Ink.text(self, mouth + Vector2(4, 4), "a", 6.5, Ink.c("dark"))
	Ink.shape(self, PackedVector2Array([mouth + Vector2(-8, -1), mouth + Vector2(5, -4 - chew * .3), mouth + Vector2(4, 3 + chew), mouth + Vector2(-4, 4)]), "dark", 1.0, false, false)
	for i in 2:
		draw_colored_polygon(PackedVector2Array([mouth + Vector2(-3 + i * 4, -2.5), mouth + Vector2(1 + i * 4, -3), mouth + Vector2(-1 + i * 4, 2)]), Ink.c("steel"))
	_shell(Vector2(-8, -13), 26.0, Ink.c("line"))
	_hat(Vector2(-10, -38))
	draw_set_transform(Vector2.ZERO)

func _shell(at: Vector2, r: float, ink: Color) -> void:
	Ink.shape(self, Ink.oval(at, Vector2(r, r * 0.96), 0, 30), "shell%d" % kind, 2.4, true, false)
	var pale := Color(Ink.c("steel"), 0.85) if Ink.mode != Ink.LINO else ink
	if kind == 1:
		for i in 11:
			var a := TAU * i / 11.0 + 0.3
			draw_line(at + Vector2.from_angle(a) * r * .72, at + Vector2.from_angle(a + 0.25) * r * .92, pale, 2.6, true)
	elif kind == 2:
		for i in 12:
			draw_circle(at + Vector2.from_angle(TAU * i / 12.0) * r * .82, 2.3, pale, true, -1.0, true)
	elif kind == 3:
		for i in 16:
			var a := TAU * i / 16.0
			if i % 2 == 0:
				draw_colored_polygon(PackedVector2Array([at + Vector2.from_angle(a) * r * .72, at + Vector2.from_angle(a) * r * .94, at + Vector2.from_angle(a + .4) * r * .94, at + Vector2.from_angle(a + .4) * r * .72]), pale)
	elif kind == 4:
		for i in 9:
			draw_colored_polygon(KnightArt.star(at + Vector2.from_angle(TAU * i / 9.0) * r * .82, 4.0), Ink.c("gold") if Ink.mode != Ink.LINO else ink)
	else:
		for i in 14:
			var a := TAU * i / 14.0
			draw_arc(at + Vector2.from_angle(a) * r * .84, 3.2, a + PI / 2, a + PI * 1.5, 7, pale, 1.8, true)
	var spiral := PackedVector2Array()
	for i in 44:
		var k := i / 43.0
		spiral.append(at + Vector2.from_angle(0.7 + k * TAU * 2.1) * r * 0.7 * (1.0 - k * 0.92))
	Ink.line(self, spiral, ink, 3.0)
	if Ink.mode == Ink.PAGE:
		draw_arc(at, r * 0.86, PI * 1.08, PI * 1.42, 10, Color(1, .97, .88, .75), 2.4, true)
	for i in wounds:   # each hit leaves a crack
		var a := -1.9 + i * 1.5
		var crack := PackedVector2Array([at + Vector2.from_angle(a) * r, at + Vector2.from_angle(a + .22) * r * .72, at + Vector2.from_angle(a - .1) * r * .5, at + Vector2.from_angle(a + .2) * r * .2])
		Ink.line(self, crack, Ink.c("dark"), 5.0)
		Ink.line(self, crack, Ink.c("steel"), 2.0)

func _hat(at: Vector2) -> void:
	if saddle:
		return
	var t := Transform2D(sin(time * 5.0) * 0.05 - 0.12, at)
	if trophy:
		Ink.shape(self, t * Ink.smooth(Ink.pts([-3, 0, 4, -15, -8, -25, -24, -20, -33, -5, -22, -9, -12, -9, -8, 0]), true), "red", 2.0, true)
		return
	match kind:
		0:  # a paper cap, made of a stolen page
			Ink.shape(self, t * Ink.pts([-15, 2, 0, -16, 15, 2]), "steel", 1.8, false, false)
			Ink.line(self, t * Ink.pts([-5, -2, 5, -2]), Ink.c("line"), 1.4)
		1:  # a horned helmet
			Ink.shape(self, t * Ink.smooth(Ink.pts([-8, -5, -17, -11, -16, -20, -11, -12, -5, -10]), true), "steel", 1.6, false, false)
			Ink.shape(self, t * Ink.smooth(Ink.pts([8, -5, 17, -11, 16, -20, 11, -12, 5, -10]), true), "steel", 1.6, false, false)
			Ink.shape(self, t * Ink.smooth(Ink.pts([-12, 2, -9, -10, 0, -14, 9, -10, 12, 2]), true), "wood", 1.8, false, false)
		2:  # a fool's cap with bells
			Ink.shape(self, t * Ink.smooth(Ink.pts([-10, 2, -18, -9, -23, -3, -17, -17, -4, -14, 0, -19, 5, -14, 18, -17, 23, -3, 17, -9, 10, 2]), true, 4), "red", 1.8, false, false)
			for x: float in [-23.0, 23.0]:
				Ink.shape(self, t * Ink.oval(Vector2(x, -1), Vector2(3.4, 3.4), 0, 10), "gold", 1.2, false, false)
		3:  # a bishop's mitre
			Ink.shape(self, t * Ink.smooth(Ink.pts([-10, 2, -12, -11, 0, -26, 12, -11, 10, 2]), true, 4), "steel", 1.8, false, false)
			Ink.shape(self, t * Ink.pts([-2, 0, 2, 0, 2, -9, 6, -9, 6, -13, 2, -13, 1, -19, -1, -19, -2, -13, -6, -13, -6, -9, -2, -9]), "gold", 0.9, false, false)
		4:  # the king
			Ink.shape(self, t * Ink.pts([-13, 3, -16, -14, -7, -6, 0, -19, 7, -6, 16, -14, 13, 3]), "gold", 1.9, false, false)
			for x: float in [-16.0, 0.0, 16.0]:
				Ink.shape(self, t * Ink.oval(Vector2(x, -15 if x != 0 else -20), Vector2(2.8, 2.8), 0, 10), "red", 1.1, false, false)
