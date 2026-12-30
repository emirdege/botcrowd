class_name Book
extends Node2D
## The look of the whole game: it watches the player and the enemies and draws the page around them.

signal again
var game: Node2D
var player: Player
var camera: Camera2D
var flakes := Flakes.new()
var sounds := Sounds.new()
var far: Page.Still
var near: Page.Still
var hud: Page.Drawn
var title: Page.Still
var flag: Page.Drawn
var end: Page.Drawn
var lamp := ShaderMaterial.new()
var places := {}      # snail index -> {"at", "words", "vines", "grown"}
var time := 0.0
var ending := ""      # "won" or "lost"
var ended := 0.0
var actors: Array[Node2D] = []
var lost_heart := 9.0
var ahead := 60.0

func build(main: Node2D, floors: Array, snails: Array) -> void:
	game = main
	var back := CanvasLayer.new()
	back.layer = -10
	var plain := ColorRect.new()
	plain.color = Ink.c("paper")
	plain.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.add_child(plain)
	add_child(back)
	add_child(Page.still(Page.sky, -30, Rect2(-80, -60, 1860, 720)))
	far = Page.still(func(ci: CanvasItem) -> void: Page.hills(ci, 1, 385, 38, .20, 1900), -29, Rect2(-40, 220, 1930, 400))
	near = Page.still(func(ci: CanvasItem) -> void: Page.hills(ci, 4, 430, 26, .36, 2500), -28, Rect2(-40, 280, 2530, 340))
	add_child(far)
	add_child(near)
	title = Page.still(Page.title, -20, Rect2(180, 120, 420, 180))
	add_child(title)
	add_child(Page.still(Page.castle, -20, Rect2(2540, 170, 220, 300)))
	add_child(Page.still(func(ci: CanvasItem) -> void:
		Ink.text(ci, Vector2(320, 286), "arrows walk, space jumps, x strikes", 11.5, ink([""])), -20, Rect2(310, 260, 400, 40)))
	for i in snails.size():
		places[i] = {"at": snails[i], "words": [], "grown": -1.0}
	var kept := []
	for n in 3:
		for w: Array in Page.words(floors[n], n):
			var eaten := false
			for i in snails.size():
				var middle: float = w[1].x + Ink.text_width(w[0], 12) / 2
				if absf(middle - snails[i].x) < (122.0 if i else 150.0) and floors[n].has_point(Vector2(snails[i].x, 470)):
					places[i].words.append(w)
					eaten = true
					break
			if not eaten:
				kept.append(w)
	# plants that nobody ate, so that the page is rich from the first moment
	add_child(Page.still(func(ci: CanvasItem) -> void:
		for v: Array in [[58, -1, 62], [118, 1, 48], [820, 1, 60], [1052, -1, 54], [1690, 1, 50], [1905, 1, 60], [2010, -1, 50], [2540, 1, 46]]:
			Page.vine(ci, Vector2(v[0], 460), v[1], v[2], 1.0, true), -19, Rect2(-40, 320, 2680, 150)))
	for i: int in places:
		var p: Dictionary = places[i]
		var draw_place := func(ci: CanvasItem) -> void:
			for side: float in [-1.0, 1.0]:
				var root: Vector2 = Vector2(p.at.x + side * 26, 460)
				var size := 74.0 if side > 0 else 60.0
				if p.grown < 1.0:
					Page.vine(ci, root, side, size, 1.0, false)
				if p.grown > 0.0:
					Page.vine(ci, root, side, size, minf(p.grown, 1.0), true)
		p.vines = Page.still(draw_place, -19, Rect2(p.at.x - 170, 300, 340, 170))
		add_child(p.vines)
	for x: Array in [[900, 1020], [1720, 1850]]:
		add_child(Page.still(func(ci: CanvasItem) -> void: Page.tear(ci, x[0], x[1]), -10, Rect2(x[0] - 20, 440, x[1] - x[0] + 40, 210)))
	add_child(Page.still(func(ci: CanvasItem) -> void:
		for i in floors.size():
			Page.ground(ci, floors[i], i), -9, Rect2(-60, 200, 2900, 480)))
	add_child(Page.still(func(ci: CanvasItem) -> void:
		for w: Array in kept:
			Ink.text(ci, w[1], w[0], 12, ink(w))
		, -8, Rect2(-20, 470, 2820, 90)))
	for i: int in places:
		var p: Dictionary = places[i]
		p.page = Page.still(func(ci: CanvasItem) -> void:
			for w: Array in p.words:
				var late: float = absf(w[1].x - p.at.x) / 150.0
				var back_: float = clampf((p.grown - late * .7) * 4.0, 0, 1)
				Ink.text(ci, w[1], w[0], 12, Color(ink(w), lerpf(.13, 1.0, back_)))
				if back_ < .5:   # bites
					for k in 2:
						var b := Vector2(w[1].x + 6 + 17 * k + 5 * Ink.rnd(w[1].x), w[1].y - 6)
						if b.x < w[1].x + Ink.text_width(w[0], 12):
							ci.draw_circle(b, 5.5 - back_ * 8, Page.wash("steel", .5) if Ink.mode == Ink.PAGE else Ink.c("line"), true, -1, true)
			, -8, Rect2(p.at.x - 250, 470, 500, 90))
		add_child(p.page)
	flag = Page.node(func(ci: CanvasItem) -> void: Page.flag(ci, time, clampf((ended + 1.0) * 1.3, 0, 1) if ending == "won" else 0.0), -5)
	flag.position = Vector2(2690, 415)
	flag.scale.x = -1   # it waves towards the knight
	add_child(flag)
	flakes.z_index = 20
	add_child(flakes)
	add_child(sounds)
	var top := CanvasLayer.new()
	top.layer = 1
	hud = Page.node(_hud)
	end = Page.node(_end)
	top.add_child(hud)
	top.add_child(end)
	add_child(top)
	var skin := CanvasLayer.new()
	skin.layer = 5
	var glass := ColorRect.new()
	glass.set_anchors_preset(Control.PRESET_FULL_RECT)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lamp.shader = preload("res://look/paper.gdshader")
	lamp.set_shader_parameter("print_look", Ink.mode == Ink.LINO)
	glass.material = lamp
	skin.add_child(glass)
	add_child(skin)

static func ink(w: Array) -> Color:
	var plain := Ink.c("line") if Ink.mode != Ink.LINO else Ink.c("steel")
	return Ink.c("red") if w[0] in ["knight", "knight,", "snails", "king,", "bishop"] else plain

## The camera keeps its height, like an eye on one line of the page, and looks ahead.
func follow(who: Player, cam: Camera2D) -> void:
	player = who
	camera = cam
	cam.top_level = true
	cam.zoom = Vector2(1.25, 1.25)
	cam.position = Vector2(384, 338)
	cam.position_smoothing_enabled = false

func _process(delta: float) -> void:
	time += delta
	lost_heart += delta
	Ink.boil = int(time * 7.0)
	if player and ending == "":
		ahead = move_toward(ahead, player.facing * 85.0, delta * 260.0)
		var goal := clampf(player.position.x + ahead, 384, 2750 - 384)
		camera.position.x = lerpf(camera.position.x, goal, 1.0 - exp(-7.0 * delta))
	var c := camera.position.x - 384
	title.modulate.a = 1.0 - smoothstep(20.0, 110.0, c)   # gone before the hearts would cover it
	get_child(1).position.x = c * .92
	far.position.x = c * .75
	near.position.x = c * .5
	lamp.set_shader_parameter("camera", Vector2(c * 1.25, 0))
	for i: int in places:
		var p: Dictionary = places[i]
		if p.grown >= 0.0 and p.grown < 1.3:
			p.grown += delta * .8
			p.vines.paint_again()
			p.page.paint_again()
	hud.queue_redraw()
	flag.queue_redraw()
	if ending != "":
		ended += delta
		end.queue_redraw()
		for a in actors:
			a.visible = ended > 1.1
			a.scale = Vector2.ONE * a.get_meta("size") * (1.0 + .5 * maxf(0, 1.0 - (ended - 1.1) * 5.0))

func beaten(i: int, at: Vector2, way: float) -> void:
	places[i].grown = 0.0
	flakes.throw(at, "shell%d" % i, 9, way, 230)
	flakes.throw(at, "letter", 10, 0, 260)
	flakes.throw(at + Vector2(0, -10), "gold", 16, 0, 200)
	sounds.play("beat", -3, [1.0, 1.122, 1.189, 1.335, 1.498][mini(game.score, 4)])
	sounds.play("write", -4)

func finish(how: String) -> void:
	if ending != "":
		return
	ending = how
	player.art.speed = 0.0
	if how == "won":   # first the flag goes up, then the page turns
		ended = -1.0
		player.art.cheer = true
		flakes.throw(Vector2(2690, 330), "gold", 40, 0, 260)
	sounds.tune.stop()
	sounds.play("win" if how == "won" else "lose", 0)
	var k := KnightArt.new()
	var s := SnailArt.new()
	s.kind = 4
	if how == "won":
		s.saddle = true
		s.position = Vector2(480, 308)
		k.position = Vector2(458, 172)
		k.riding = true
		k.cheer = true
	else:
		s.trophy = true
		s.position = Vector2(480, 284)
	for a: Node2D in ([s, k] if how == "won" else [s]):
		var size := 2.0 if a is KnightArt else (2.7 if how == "won" else 3.6)
		a.set_meta("size", size)
		a.visible = false
		actors.append(a)
		end.get_parent().add_child(a)
	if how != "won":
		k.free()

# --- what the player reads while playing ---

func _hud(ci: CanvasItem) -> void:
	if ending != "" and ended > .4:
		return
	var lino := Ink.mode == Ink.LINO
	for i in 5:   # five hearts drawn in the margin
		var at := Vector2(38 + i * 34, 36)
		var full: bool = i < player.health
		var beat := 1.0 + (.10 * maxf(0, sin(time * 6.0)) if player.health == 1 and i == 0 else 0.0)
		if i == player.health and lost_heart < .3:
			beat = 1.6 - lost_heart * 2
		var heart := Ink.smooth(Ink.pts([0, 14, -13, 1, -13, -8, -7, -12, 0, -6, 7, -12, 13, -8, 13, 1]), true)
		ci.draw_set_transform(at, 0, Vector2(beat, beat))
		if full or (i == player.health and lost_heart < .3):
			Ink.shape(ci, heart, "red", 2.2)
			if not lino:
				ci.draw_arc(Vector2(-6, -5), 4, PI, PI * 1.6, 8, Color(1, .95, .85, .9), 2.0, true)
		else:
			heart.append(heart[0])
			ci.draw_polyline(heart, Color(Ink.c("line") if not lino else Ink.c("steel"), .5), 1.8, true)
	for i: int in places:   # a shell for every snail; a flower when it is beaten
		var at := Vector2(922 - (places.size() - 1 - i) * 36, 36)
		ci.draw_set_transform(at, 0, Vector2.ONE)
		if places[i].grown >= 0.0:
			for k in 6:
				Ink.shape(ci, Ink.oval(Vector2.from_angle(TAU * k / 6) * 8, Vector2(5.5, 4.5), TAU * k / 6, 12), "bloom", 1.4, false, false)
			Ink.shape(ci, Ink.oval(Vector2.ZERO, Vector2(5, 5), 0, 12), "gold", 1.4, false, false)
		else:
			Ink.shape(ci, Ink.oval(Vector2.ZERO, Vector2(13, 12.5), 0, 20), "shell%d" % i, 2.0, false, false)
			var spiral := PackedVector2Array()
			for k in 26:
				spiral.append(Vector2.from_angle(.7 + k * .5) * 9.5 * (1.0 - k / 27.0))
			Ink.line(ci, spiral, Ink.c("line"), 2.0)
	ci.draw_set_transform(Vector2.ZERO)
# --- the last page ---

func _end(ci: CanvasItem) -> void:
	if ending == "":
		return
	var won := ending == "won"
	var lino := Ink.mode == Ink.LINO
	var k := ease(clampf((ended - .35) / .7, 0, 1), -2.2)
	if k <= 0.0:
		return
	var role := "paper" if won != lino else "hole"
	if lino:
		role = "steel" if won else "hole"
	if not won:   # ink runs over the page
		var blot := PackedVector2Array()
		for i in 60:
			blot.append((get_viewport().get_canvas_transform() * player.position).clamp(Vector2.ZERO, Vector2(960, 540)) + Vector2.from_angle(TAU * i / 60) * 1350 * k * (.88 + .07 * sin(TAU * i / 12.0) + .05 * sin(TAU * i / 60.0 * 7.0 + 1.0)))
		ci.draw_colored_polygon(blot, Ink.c(role))
	else:         # the page is turned
		ci.draw_rect(Rect2(960 * (1 - k) - 26 * (1 - k), 0, 1000, 540), Page.wash("line", .4))
		ci.draw_rect(Rect2(960 * (1 - k), 0, 960, 540), Ink.c(role))
	if k < 1.0:
		return
	var l := Ink.c("line") if won else Ink.c("steel")
	if won:
		var frame := Rect2(206, 28, 548, 356)
		Ink.shape(ci, PackedVector2Array([frame.position, Vector2(frame.end.x, frame.position.y), frame.end, Vector2(frame.position.x, frame.end.y)]), "gold", 3.0, false, false)
		var r := frame.grow(-14)
		Ink.shape(ci, PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), "cloth" if not lino else "dark", 2.2, false, false)
		for y in 11:
			for x in 18:
				var p := r.position + Vector2(16 + x * 29 + (y % 2) * 14, 16 + y * 29)
				if p.x < r.end.x - 8 and p.y < 322:
					ci.draw_colored_polygon(KnightArt.star(p, 4.5), Color(Ink.c("gold"), .55 if not lino else .8))
		Ink.shape(ci, Ink.smooth(PackedVector2Array([Vector2(r.position.x + 1, r.end.y - 1), Vector2(r.position.x + 1, 344), Vector2(350, 332), Vector2(480, 338), Vector2(620, 330), Vector2(r.end.x - 1, 342), Vector2(r.end.x - 1, r.end.y - 1)]), false), "shell1", 2.0)
		for side: float in ([-1.0, 1.0] if not lino else []):
			Page.vine(ci, Vector2(480 + side * 330, 512), side * -1, 88, clampf((ended - 1.0) * 1.9, .05, 1), true)
			Page.vine(ci, Vector2(480 + side * 336, 300), side, 92, clampf((ended - 1.15) * 1.9, .05, 1), true)
			Page.vine(ci, Vector2(480 + side * 330, 300), side * -1, 62, clampf((ended - 1.3) * 1.9, .05, 1), true)
	else:
		for i in 26:   # a circle of candle light with the crumbs of words
			var a := TAU * i / 26
			if sin(a) > .6:
				continue
			Ink.text(ci, Vector2(480, 250) + Vector2(cos(a) * 330, sin(a) * 168 + sin(time + i) * 4), "abdeghkmnoprstuwyzsnailse"[i % 25], 15 + 8 * Ink.rnd(i), Color(l, .28 + .25 * Ink.rnd(i * 3)))
		ci.draw_colored_polygon(Ink.oval(Vector2(480, 262), Vector2(222, 132), 0, 50), Ink.c("shell2").lerp(Ink.c(role), .25) if not lino else Ink.c("red"))
		Ink.shape(ci, Ink.smooth(PackedVector2Array([Vector2(286, 352), Vector2(360, 344), Vector2(600, 344), Vector2(674, 352), Vector2(640, 368), Vector2(320, 368)]), true), "steel", 2)
	var n: int = game.score
	var heading := "the tale is whole again" if n >= places.size() else "you reached the castle"
	var under := "all five snails are beaten" if n >= places.size() else "but %s still at supper" % ["", "one snail is", "two snails are", "three snails are", "four snails are", "five snails are"][places.size() - n]
	if not won:
		heading = "the snails ate the tale"
		under = "%s of five beaten. try again, small knight" % ["none", "one", "two", "three", "four", "five"][n]
	Ink.text(ci, Vector2(480, 440), heading, 29, Ink.c("red") if won or lino else Ink.c("gold"), true)
	Ink.text(ci, Vector2(480, 482), under, 16, l, true)
	if ended > 1.6:
		Ink.text(ci, Vector2(480, 519), "press space to play again", 13, Color(l, .7 + .3 * sin(time * 3)), true)

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if event.physical_keycode == KEY_M:
		sounds.toggle()
	elif ending != "" and ended > 1.6 and event.is_action_pressed("ui_accept"):
		again.emit()
