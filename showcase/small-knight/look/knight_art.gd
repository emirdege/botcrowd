class_name KnightArt
extends Node2D
## The knight as a drawn puppet. The feet are at y = 22, like the feet of the collision shape.

var speed := 0.0        # -1 to 1
var on_floor := true
var fall := 0.0
var swing := 9.0        # seconds since the last stroke
var hurt := 9.0         # seconds since the last wound
var riding := false
var cheer := false
var step := 0.0
var squash := 0.0
var trail := Vector2.ZERO   # plume and cloth follow late
var time := 0.0

func strike() -> void:
	swing = 0.0

func _process(delta: float) -> void:
	time += delta
	swing += delta
	hurt += delta
	step += absf(speed) * delta * 15.0
	squash = move_toward(squash, 0.0, delta * 1.6)
	trail = trail.lerp(Vector2(-absf(speed) * 12.0, clampf(-fall / 45.0, -9.0, 9.0)), 1.0 - exp(-9.0 * delta))
	queue_redraw()

## Arrives at once, because the hit counts at once; then goes a little too far and comes back slowly.
func sword_angle() -> float:
	if cheer:
		return -1.5 + sin(time * 5.0) * 0.12
	if swing < 0.07:
		return lerpf(-2.3, 0.75, swing / 0.07)
	return lerpf(0.75, -0.95, ease(clampf((swing - 0.13) / 0.22, 0, 1), -2.0)) + sin(time * 2.4) * 0.05

func _draw() -> void:
	var stretch := clampf(absf(fall) / 2600.0, 0, 0.12) if not on_floor else 0.0
	var breathe := sin(time * 2.4) * 0.014
	var sx := 1.0 + squash - stretch
	var sy := 1.0 - squash + stretch + breathe
	draw_set_transform(Vector2(0, 22), 0.0, Vector2(sx, sy))
	var bob := -absf(sin(step)) * 3.0 if on_floor else 0.0
	var lean := absf(speed) * 0.10 + (0.12 if swing < 0.13 else 0.0) - (0.25 * maxf(0, 1.0 - hurt * 4.0))
	# legs, origin is now at the feet
	for i in 2:
		var a := step + PI * i
		var foot := Vector2(sin(a) * 11.0 * absf(speed) + (6.0 if i == 0 else -6.0) * (1.0 - absf(speed)), -maxf(0, cos(a)) * 8.0 * absf(speed))
		if not on_floor:
			foot = Vector2(8 if i == 0 else -9, -9 if i == 0 else -2)
		if riding:
			foot = Vector2(12 if i == 0 else 7, -2)
		var hip := Vector2(4.0 - 8.0 * i, -20 + bob)
		Ink.shape(self, PackedVector2Array([hip + Vector2(-4, 0), hip + Vector2(4, 0), foot + Vector2(4, -5), foot + Vector2(-4, -5)]), "shade", 1.8, false, false)
		Ink.shape(self, PackedVector2Array([foot + Vector2(-5, -7), foot + Vector2(4, -7), foot + Vector2(11, -1), foot + Vector2(10, 1), foot + Vector2(-5, 1)]), "steel", 1.8, false, false)
	var b := Transform2D(lean, Vector2(0, -18 + bob))
	var hem := trail.x * 0.35
	# cloak
	Ink.shape(self, b * Ink.smooth(Ink.pts([-3, -22, -12, -18, -17 + hem * 1.2, -2 + trail.y * .4, -20 + hem * 1.9, 9 + trail.y + sin(time * 4.0) * 1.5, -9 + hem, 8, -2, 0]), true), "red", 1.9, true)
	# surcoat with a gold belt and a gold star
	Ink.shape(self, b * Ink.smooth(Ink.pts([-9, -22, 9, -22, 11, -6, 14 + hem * .5, 6, 5 + hem * .7, 4, 0 + hem, 8, -6 + hem, 4, -13 + hem, 6, -11, -8]), true, 3), "cloth", 2.0, true)
	Ink.shape(self, b * Ink.pts([-11, -8, 11, -8, 11.5, -4, -11.5, -4]), "gold", 1.2, false, false)
	Ink.shape(self, b * star(Vector2(2, -14), 5.0), "gold", 0.9, false, false)
	# shield on the far arm
	var sh := b * Transform2D(-0.1 + sin(step) * 0.08, Vector2(-13, -9))
	Ink.shape(self, sh * Ink.smooth(Ink.pts([-9, -11, 0, -13, 9, -11, 8, 3, 0, 13, -8, 3]), true, 4), "gold", 2.0)
	Ink.shape(self, sh * Ink.pts([-2, -10, 2, -10, 2, -4, 7, -4, 7, 0, 2, 0, 1.5, 9, -1.5, 9, -2, 0, -7, 0, -7, -4, -2, -4]), "red", 1.0, false, false)
	# plume, then the great helmet
	var h := b * Transform2D(lean * 0.4 + (sin(hurt * 60.0) * 0.18 if hurt < 0.2 else 0.0), Vector2(1, -22))
	var w := sin(time * 3.1) * 2.0
	Ink.shape(self, h * Ink.smooth(Ink.pts([-3, -28, 2, -42 + trail.y * .3, -9 + trail.x * .5, -49 + trail.y * .7 + w * .4, -23 + trail.x, -44 + trail.y + w, -31 + trail.x * 1.4, -31 + trail.y * 1.4 + w, -22 + trail.x, -34 + trail.y + w * .6, -13 + trail.x * .5, -35 + trail.y * .5, -9, -29]), true), "red", 2.0, true)
	Ink.shape(self, h * Ink.smooth(Ink.pts([-15, 1, -17, -12, -14, -25, -3, -31, 9, -28, 16, -19, 18, -9, 14, 1, 2, 4]), true), "steel", 2.3, true, false)
	if Ink.mode != Ink.LINO:
		draw_colored_polygon(h * Ink.smooth(Ink.pts([-14, 0, -16, -12, -13, -23, -8, -27, -11, -12, -7, 1]), true), Ink.c("shade"))
	Ink.shape(self, h * Ink.pts([3, -30, 6.5, -29, 8, 2, 4, 3]), "gold", 1.2, false, false)
	Ink.shape(self, h * Ink.smooth(Ink.pts([-6, -17, 6, -18, 18, -16, 17.5, -9.5, 6, -10, -6, -10.5]), true, 3), "dark", 1.0, false, false)
	var shut := fmod(time, 3.3) > 3.18 or hurt < 0.25
	for x: float in [2.0, 11.5]:
		var e := h * Vector2(x, -13.6)
		draw_set_transform(Vector2(0, 22) + e * Vector2(sx, sy), 0.0, Vector2(1.0, 0.2 if shut else 1.35))
		draw_circle(Vector2.ZERO, 2.3, Ink.c("steel"), true, -1.0, true)
	draw_set_transform(Vector2(0, 22), 0.0, Vector2(sx, sy))
	for y: float in [-5.0, -1.5]:
		for x: float in [11.0, 14.0]:
			draw_circle(h * Vector2(x, y), 0.9, Ink.c("dark"))
	# sword arm
	var ang := sword_angle()
	var hand := b * (Vector2(10, -13) + Vector2.from_angle(ang) * (9.0 if swing < 0.25 else 5.0))
	if swing < 0.2 and not cheer:
		_stroke(b * Vector2(10, -13), clampf(swing / 0.07, 0.1, 1.0), 1.0 - clampf((swing - 0.07) / 0.13, 0, 1))
	var s := Transform2D(ang, hand)
	Ink.shape(self, s * Ink.pts([4, -3.4, 36, -2.8, 44, 0, 36, 2.8, 4, 3.4]), "steel", 1.9, false, false)
	draw_line(s * Vector2(8, 0), s * Vector2(33, 0), Color(Ink.c("line"), 0.5), 1.0, true)
	Ink.shape(self, s * Ink.pts([1.5, -8, 5, -8, 5, 8, 1.5, 8]), "gold", 1.4, false, false)
	Ink.shape(self, s * Ink.oval(Vector2(-6, 0), Vector2(3, 3), 0, 10), "gold", 1.2, false, false)
	Ink.shape(self, Ink.oval(hand, Vector2(4.6, 4.6), 0, 12), "steel", 1.7, false, false)
	draw_set_transform(Vector2.ZERO)

## The path of the blade as one brush stroke that dries out.
func _stroke(at: Vector2, done: float, left: float) -> void:
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in 15:
		var k := i / 14.0
		var a := lerpf(-2.3, lerpf(-2.3, 0.8, done), k)
		outer.append(at + Vector2.from_angle(a) * 57.0)
		inner.append(at + Vector2.from_angle(a) * (57.0 - 24.0 * k * left - 0.6))
	inner.reverse()
	draw_colored_polygon(outer + inner, Color(Ink.c("red"), 0.9))
	for i in 3:
		draw_arc(at, 53.0 - i * 6.0, lerpf(-1.4, -0.3, i / 3.0), 0.7 * done, 14, Color(Ink.c("paper"), 0.8), 1.3, true)

static func star(at: Vector2, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 10:
		p.append(at + Vector2.from_angle(-PI / 2 + PI * i / 5.0) * (r if i % 2 == 0 else r * 0.45))
	return p
