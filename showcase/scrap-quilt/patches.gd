extends RefCounted
## The cloth. Every patch is drawn in code.

const LINEN := Color("e6dcca")
const COTTON := Color("f7f2e7")
const INK := Color("2f2a3a")
const INDIGO := Color("33406b")
const THREAD := Color("fffaf0")
const CLOTH: Array[Color] = [Color("b8433a"), Color("d99a2b"), Color("5f7f5a"), Color("4a6299"), Color("c9728a"), Color("6d4a6b")]

## One square patch. `on` is the node that draws.
static func patch(on: CanvasItem, at: Rect2, kind: int, alpha := 1.0) -> void:
	var s := at.size.x
	var o := at.position
	var base := Color(CLOTH[kind], alpha)
	var print_ := Color(base.lightened(0.45), alpha)
	on.draw_rect(Rect2(o + Vector2(0, s * 0.05), at.size), Color(INK, 0.22 * alpha))
	on.draw_rect(at, base)
	match kind:
		0:   # dots
			for i in 9:
				on.draw_circle(o + Vector2(0.24 + 0.26 * (i % 3), 0.24 + 0.26 * int(i / 3.0)) * s, s * 0.055, print_)
		1:   # gingham
			for i in 3:
				on.draw_rect(Rect2(o + Vector2(0.12 + 0.3 * i, 0) * s, Vector2(0.15, 1) * s), Color(print_, 0.55 * alpha))
				on.draw_rect(Rect2(o + Vector2(0, 0.12 + 0.3 * i) * s, Vector2(1, 0.15) * s), Color(print_, 0.55 * alpha))
		2:   # leaves
			for i in 4:
				var c := o + Vector2(0.3 + 0.4 * (i % 2), 0.3 + 0.4 * int(i / 2.0)) * s
				var d := Vector2(1, -1 if i in [0, 3] else 1) * s * 0.11
				var side := d.orthogonal() * 0.5
				on.draw_colored_polygon(PackedVector2Array([c - d, c + side, c + d, c - side]), print_)
		3:   # stripes
			for i in 4:
				on.draw_rect(Rect2(o + Vector2(0.09 + 0.24 * i, 0) * s, Vector2(0.08, 1) * s), print_)
		4:   # a flower
			for i in 5:
				on.draw_circle(o + (Vector2(0.5, 0.5) + Vector2.UP.rotated(TAU * i / 5.0) * 0.17) * s, s * 0.115, print_)
			on.draw_circle(o + Vector2(0.5, 0.5) * s, s * 0.09, Color(CLOTH[1], alpha))
		5:   # zigzag
			for i in 3:
				var line := PackedVector2Array()
				for j in 5:
					line.append(o + Vector2(0.25 * j, 0.24 + 0.26 * i + (0.07 if j % 2 else -0.07)) * s)
				on.draw_polyline(line, print_, s * 0.06)
	stitches(on, at.grow(-s * 0.075), Color(THREAD, 0.9 * alpha), s * 0.035)

static func stitches(on: CanvasItem, r: Rect2, color: Color, wide: float) -> void:
	var corners := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var many := maxi(2, roundi(a.distance_to(b) / (wide * 5.5)))
		for j in many:
			on.draw_line(a.lerp(b, (j + 0.18) / many), a.lerp(b, (j + 0.82) / many), color, wide)

static func box(color: Color, corner := 18) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(corner)
	b.content_margin_left = 16
	b.content_margin_right = 16
	return b
