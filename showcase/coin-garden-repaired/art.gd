class_name Art
extends RefCounted
## A seed packet from the seventies: a striped sun, flat flowers, and every flower has a coin for a heart.

const SKY := Color("fbe3c0")
const CREAM := Color("fff6e3")
const RED := Color("c63d1f")
const ORANGE := Color("f08a2c")
const YELLOW := Color("f7b733")
const PINK := Color("f3a6a0")
const DARK := Color("173a2b")
const LEAF := Color("2f7a4d")
const GRASS := Color("5da65b")
const COIN := Color("ffcf3f")
const EARTH := Color("7a3b22")

const TITLE := preload("res://fonts/Shrikhand.ttf")
const TEXT := preload("res://fonts/Outfit.ttf")

static func font(weight: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = TEXT
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return f

static func oval(at: Vector2, r: Vector2, turn := 0.0, n := 20) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		p.append(at + (Vector2.from_angle(TAU * i / n) * r).rotated(turn))
	return p

static func sun(ci: CanvasItem, at: Vector2, r: float) -> void:
	var stripes := [PINK, YELLOW, ORANGE, RED]
	for i in stripes.size():
		ci.draw_circle(at, r * (1.0 - i * 0.125), stripes[i], true, -1, true)

static func hill(ci: CanvasItem, size: Vector2, y: float, high: float, shift: float, color: Color) -> void:
	var p := PackedVector2Array([Vector2(0, size.y)])
	for i in 33:
		var x := size.x * i / 32.0
		p.append(Vector2(x, y - high * sin(x / 720.0 * PI + shift)))
	p.append(size)
	ci.draw_colored_polygon(p, color)

static func coin(ci: CanvasItem, at: Vector2, r: float) -> void:
	ci.draw_circle(at + Vector2(0, r * 0.14), r, Color("d9871a"), true, -1, true)
	ci.draw_circle(at, r, COIN, true, -1, true)
	ci.draw_arc(at, r * 0.68, 0, TAU, 24, Color("e59a20"), maxf(r * 0.13, 1.0), true)
	ci.draw_arc(at, r * 0.68, PI * 1.05, PI * 1.45, 8, CREAM, maxf(r * 0.13, 1.0), true)

## `open` from 0 to 1. `at` is the heart of the flower, the stem goes down from it.
static func flower(ci: CanvasItem, at: Vector2, r: float, kind: int, open: float, sway := 0.0, stem := 1.5) -> void:
	if open <= 0.02:
		return
	var foot := at + Vector2(sway * 0.4 * r - sway * r, r * stem)
	var line := PackedVector2Array()
	for i in 9:
		line.append(at.bezier_interpolate(at + Vector2(0, r * 0.5), foot + Vector2(sway * r * 0.6, -r * 0.5), foot, i / 8.0))
	ci.draw_polyline(line, DARK, r * 0.13, true)
	for side: float in [-1.0, 1.0]:
		var a := at.lerp(foot, 0.78 if side > 0 else 0.9)
		ci.draw_colored_polygon(PackedVector2Array([a, a + Vector2(side * r * 0.3, -r * 0.34), a + Vector2(side * r * 0.75, -r * 0.42), a + Vector2(side * r * 0.52, -r * 0.05)]), DARK)
	r *= open
	match kind % 4:
		0:   # daisy
			for i in 9:
				var v := Vector2.from_angle(TAU * i / 9 + sway)
				ci.draw_colored_polygon(oval(at + v * r * 0.6, Vector2(r * 0.42, r * 0.2), v.angle(), 14), CREAM)
		1:   # poppy
			for i in 5:
				var v := Vector2.from_angle(TAU * i / 5 - PI / 2 + sway)
				ci.draw_colored_polygon(oval(at + v * r * 0.5, Vector2(r * 0.44, r * 0.5), v.angle(), 18), RED if i % 2 else Color("db4d28"))
		2:   # sunflower
			for ring in 2:
				for i in 11:
					var v := Vector2.from_angle(TAU * (i + ring * 0.5) / 11 + sway)
					var n := v.orthogonal()
					var far := r * (1.0 if ring == 0 else 0.86)
					ci.draw_colored_polygon(PackedVector2Array([at + v * r * 0.3 + n * r * 0.13, at + v * far * 0.7 + n * r * 0.14, at + v * far, at + v * far * 0.7 - n * r * 0.14, at + v * r * 0.3 - n * r * 0.13]), ORANGE if ring == 0 else YELLOW)
			ci.draw_circle(at, r * 0.42, EARTH, true, -1, true)
		3:   # cosmos
			for i in 8:
				var v := Vector2.from_angle(TAU * i / 8 + sway)
				var n := v.orthogonal()
				ci.draw_colored_polygon(PackedVector2Array([at, at + v * r * 0.7 + n * r * 0.3, at + v * r * 0.98 + n * r * 0.18, at + v * r * 0.88, at + v * r * 0.98 - n * r * 0.18, at + v * r * 0.7 - n * r * 0.3]), PINK if i % 2 else Color("ec8a86"))
	coin(ci, at, r * 0.29)

static func pot(ci: CanvasItem, at: Vector2, w: float, color := RED) -> void:
	ci.draw_colored_polygon(PackedVector2Array([at + Vector2(-w * 0.4, -w * 0.62), at + Vector2(w * 0.4, -w * 0.62), at + Vector2(w * 0.29, 0), at + Vector2(-w * 0.29, 0)]), color)
	ci.draw_rect(Rect2(at + Vector2(-w * 0.48, -w * 0.78), Vector2(w * 0.96, w * 0.22)), color.lightened(0.12))
	ci.draw_rect(Rect2(at + Vector2(-w * 0.42, -w * 0.56), Vector2(w * 0.84, w * 0.05)), Color(DARK, 0.25))
