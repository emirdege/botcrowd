class_name Ink
extends RefCounted
## Everything on the page is drawn with these few tools. BOXES is the old look, PAGE the finished one.

enum { BOXES, PAGE, LINO }
static var mode := PAGE
static var boil := 0   # changes 7 times a second, so that drawn lines breathe

const COLORS := {
	PAGE: {"paper": Color("ecdcb6"), "line": Color("33231c"), "steel": Color("fbf6e6"), "shade": Color("c5cbd0"),
		"cloth": Color("234f9e"), "red": Color("c63a26"), "gold": Color("dca52b"), "skin": Color("d8c08a"),
		"shell0": Color("c9573a"), "shell1": Color("6d8f4e"), "shell2": Color("c98a3c"), "shell3": Color("8f4a58"), "shell4": Color("b8402c"),
		"leaf": Color("7f9a5c"), "bloom": Color("cf7358"), "dark": Color("33231c"), "wood": Color("a9793f"), "hole": Color("2b1c16")},
	LINO: {"paper": Color("181c22"), "line": Color("181c22"), "steel": Color("f1e8d2"), "shade": Color("f1e8d2"),
		"cloth": Color("f1e8d2"), "red": Color("d8412f"), "gold": Color("f1e8d2"), "skin": Color("f1e8d2"),
		"shell0": Color("d8412f"), "shell1": Color("d8412f"), "shell2": Color("d8412f"), "shell3": Color("d8412f"), "shell4": Color("d8412f"),
		"leaf": Color("f1e8d2"), "bloom": Color("d8412f"), "dark": Color("181c22"), "wood": Color("f1e8d2"), "hole": Color("181c22")}}

static func c(role: String) -> Color:
	return COLORS[maxi(mode, PAGE)][role]

static func rnd(n: float) -> float:
	return fposmod(sin(n * 12.9898) * 43758.5453, 1.0)

static func pts(flat: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, flat.size(), 2):
		out.append(Vector2(flat[i], flat[i + 1]))
	return out

static func smooth(p: PackedVector2Array, closed: bool, steps := 5) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := p.size()
	for i in (n if closed else n - 1):
		var a := p[posmod(i - 1, n)] if closed else p[maxi(i - 1, 0)]
		var d := p[(i + 2) % n] if closed else p[mini(i + 2, n - 1)]
		for s in steps:
			out.append(p[i].cubic_interpolate(p[(i + 1) % n], a, d, float(s) / steps))
	if not closed:
		out.append(p[n - 1])
	return out

static func oval(at: Vector2, r: Vector2, turn := 0.0, n := 26) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		out.append(at + (Vector2.from_angle(TAU * i / n) * r).rotated(turn))
	return out

static func moved(p: PackedVector2Array, at: Vector2, turn := 0.0) -> PackedVector2Array:
	return Transform2D(turn, at) * p

## One closed shape. Page: flat colour, ink line, a second thin line. Lino: a gap around it and carved marks inside.
static func shape(ci: CanvasItem, p: PackedVector2Array, role: String, width := 2.0, live := false, marks := true) -> void:
	var q := p.duplicate()
	if live:
		for i in q.size():
			q[i] += Vector2(rnd(i * 1.7 + boil) - 0.5, rnd(i * 2.3 + boil * 3) - 0.5) * 0.55
	var ring := q.duplicate()
	ring.append(q[0])
	if mode == LINO:
		ci.draw_polyline(ring, c("line"), width * 2.6 + 1.0, true)
		if role in ["red", "bloom"] or role.begins_with("shell"):
			for i in q.size():
				q[i] += Vector2(1.6, 1.0)
		ci.draw_colored_polygon(q, c(role))
		if marks and role != "dark":
			carve(ci, q, c("line"))
		return
	ci.draw_colored_polygon(q, c(role))
	if width <= 0.0:
		return
	ci.draw_polyline(ring, c("line"), width, true)
	for i in ring.size():
		ring[i] += Vector2(0.7, 0.8)
	ci.draw_polyline(ring, Color(c("line"), 0.55), width * 0.55, true)

## Tapering cuts from the lower right edge into the shape, as a gouge leaves them.
static func carve(ci: CanvasItem, p: PackedVector2Array, color: Color, length := 0.0) -> void:
	var middle := Vector2.ZERO
	for v in p:
		middle += v / p.size()
	var walked := 0.0
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		walked += a.distance_to(b)
		var out := a - middle
		if walked < 4.5 or out.normalized().dot(Vector2(0.6, 0.8)) < 0.25:
			continue
		walked = 0.0
		var l := length if length > 0.0 else clampf(out.length() * 0.45, 2.0, 15.0)
		var side := out.orthogonal().normalized()
		var tip := a - out.normalized() * l * (0.7 + 0.5 * rnd(i))
		if side.length() > 0.1 and l > 2.5:
			ci.draw_colored_polygon(PackedVector2Array([a + side * 1.1, a - side * 1.1, tip]), color)

static func line(ci: CanvasItem, p: PackedVector2Array, color: Color, width := 2.0) -> void:
	if p.size() > 1:
		ci.draw_polyline(p, color, width, true)

# --- Lettering: a broad pen held at 40 degrees, as the scribes held it. No font needed. ---

const LETTERS := {
	"a": [.62, [.05,.84,.2,.96,.38,.8,.38,.15,.5,.03], [.38,.56,.1,.48,0,.25,.13,.05,.38,.22]],
	"b": [.72, [0,1.55,0,.15,.16,.03,.4,.2,.4,.76,.2,.96,0,.76]],
	"c": [.56, [.38,.8,.2,.96,0,.76,0,.2,.16,.03,.38,.18]],
	"d": [.74, [.2,.96,0,.76,0,.2,.18,.03,.4,.2,.4,.86,.1,1.45]],
	"e": [.58, [0,.42,.38,.64,.36,.84,.2,.96,0,.76,0,.2,.16,.03,.38,.18]],
	"f": [.46, [.32,1.42,.16,1.52,0,1.35,0,.02], [-.12,.92,.27,.92]],
	"g": [.74, [.4,.88,.18,.96,0,.76,0,.3,.16,.12,.4,.28], [.4,.92,.4,-.24,.2,-.42,0,-.3]],
	"h": [.76, [0,1.55,0,.15,.1,.03], [0,.76,.2,.96,.4,.8,.4,.15,.5,.03]],
	"i": [.4, [-.1,.92,0,.8,0,.15,.12,.03], [.0,1.22,.1,1.34]],
	"j": [.4, [-.1,.92,0,.8,0,-.25,-.16,-.42], [.0,1.22,.1,1.34]],
	"k": [.68, [0,1.55,0,.15,.1,.03], [0,.56,.24,.96,.36,.8,.1,.5,.28,.2,.42,.03]],
	"l": [.4, [-.08,1.6,0,1.5,0,.15,.12,.03]],
	"m": [1.16, [-.1,.92,0,.8,0,.15,.1,.03], [0,.76,.2,.96,.4,.8,.4,.15,.5,.03], [.4,.76,.6,.96,.8,.8,.8,.15,.92,.03]],
	"n": [.76, [-.1,.92,0,.8,0,.15,.1,.03], [0,.76,.2,.96,.4,.8,.4,.15,.52,.03]],
	"o": [.74, [.2,.96,0,.76,0,.2,.2,.03,.42,.2,.42,.76,.2,.96]],
	"p": [.74, [-.1,.92,0,.8,0,-.42], [0,.76,.2,.96,.42,.76,.42,.2,.2,.03,0,.2]],
	"r": [.5, [-.1,.92,0,.8,0,.15,.1,.03], [0,.74,.2,.96,.34,.82]],
	"s": [.56, [.36,.82,.2,.97,.02,.8,.05,.6,.35,.42,.37,.2,.2,.03,0,.17]],
	"t": [.48, [0,1.25,0,.15,.15,.03,.3,.12], [-.12,.92,.27,.92]],
	"u": [.76, [-.1,.92,0,.8,0,.2,.15,.03,.4,.26], [.3,.92,.4,.8,.4,.15,.52,.03]],
	"v": [.7, [-.1,.98,0,.8,0,.2,.2,.03,.42,.25,.42,.76,.26,.96]],
	"w": [1.12, [-.1,.98,0,.8,0,.2,.16,.03,.4,.25], [.3,.96,.4,.8,.4,.2,.56,.03,.82,.25,.82,.76,.66,.96]],
	"x": [.62, [-.05,.92,.08,.8,.3,.15,.42,.03], [.38,.92,0,.05]],
	"y": [.74, [-.1,.92,0,.8,0,.28,.15,.1,.4,.28], [.3,.92,.4,.8,.4,-.2,.1,-.42]],
	"z": [.58, [0,.92,.38,.92,0,.05,.4,.05]],
	".": [.36, [0,.12,.09,.02]], ",": [.36, [0,.12,.09,.02,0,-.16]],
}

static func text_width(text: String, size: float) -> float:
	var w := 0.0
	for ch in text:
		w += (LETTERS[ch][0] if LETTERS.has(ch) else 0.5) * size
	return w

## `size` is the height of a small letter. `at` is on the base line.
static func text(ci: CanvasItem, at: Vector2, words: String, size: float, color: Color, centered := false, pen_width := 0.21) -> void:
	var x := at.x - (text_width(words, size) / 2.0 if centered else 0.0)
	var pen := Vector2.from_angle(deg_to_rad(-40.0 if mode != LINO else -12.0)) * size * pen_width * (1.0 if mode != LINO else 1.15) / 2.0
	for ch in words:
		if LETTERS.has(ch):
			for s in range(1, LETTERS[ch].size()):
				var f: Array = LETTERS[ch][s]
				for i in range(0, f.size() - 2, 2):
					var a := Vector2(x + f[i] * size, at.y - f[i + 1] * size)
					var b := Vector2(x + f[i + 2] * size, at.y - f[i + 3] * size)
					if absf((b - a).cross(pen)) > 0.02:
						ci.draw_primitive(PackedVector2Array([a - pen, a + pen, b + pen, b - pen]), PackedColorArray([color, color, color, color]), PackedVector2Array())
					ci.draw_line(a - pen, a + pen, color, maxf(size * 0.05, 0.8), true)
			x += LETTERS[ch][0] * size
		else:
			x += 0.5 * size
