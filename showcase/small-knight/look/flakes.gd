class_name Flakes
extends Node2D
## Bits that fly: ink drops, splinters of shell, gold leaf, letters. It has its own dice, so the game stays the same.

var dice := RandomNumberGenerator.new()
var bits: Array[Dictionary] = []

func throw(at: Vector2, kind: String, count: int, way := 0.0, power := 160.0) -> void:
	for i in count:
		bits.append({"at": at, "v": Vector2.from_angle(dice.randf_range(-PI, 0)) * power * dice.randf_range(.4, 1.2) + Vector2(way * power * .7, 0),
			"turn": dice.randf() * TAU, "spin": dice.randf_range(-9, 9), "size": dice.randf_range(.7, 1.5), "left": dice.randf_range(.5, 1.0), "kind": kind, "letter": "abdegkmnst"[dice.randi() % 10]})

func _process(delta: float) -> void:
	for b in bits:
		b.v.y += (520.0 if b.kind != "gold" else 60.0) * delta
		b.v *= 1.0 - delta * (.6 if b.kind != "gold" else 2.0)
		b.at += b.v * delta
		b.turn += b.spin * delta
		b.left -= delta * (1.0 if b.kind != "gold" else .5)
	bits = bits.filter(func(b: Dictionary) -> bool: return b.left > 0)
	queue_redraw()

func _draw() -> void:
	for b in bits:
		var s: float = b.size * minf(1, b.left * 4)
		draw_set_transform(b.at, b.turn, Vector2(s, s * (absf(sin(b.turn * 2)) if b.kind == "gold" else 1.0)))
		match b.kind:
			"ink":
				draw_circle(Vector2.ZERO, 2.4, Ink.c("line") if Ink.mode != Ink.LINO else Ink.c("steel"), true, -1, true)
			"letter":
				Ink.text(self, Vector2(-4, 5), b.letter, 11, Ink.c("line") if Ink.mode != Ink.LINO else Ink.c("steel"))
			"gold":
				draw_colored_polygon(PackedVector2Array([Vector2(-4, 0), Vector2(0, -3), Vector2(4, 0), Vector2(0, 3)]), Ink.c("gold"))
			"dust":
				draw_arc(Vector2.ZERO, 4, 0, 4, 9, Color(Ink.c("line") if Ink.mode != Ink.LINO else Ink.c("steel"), .6), 1.4, true)
			_:
				Ink.shape(self, PackedVector2Array([Vector2(-7, -4), Vector2(5, -6), Vector2(7, 4), Vector2(-2, 6)]), b.kind, 1.6, false, false)
	draw_set_transform(Vector2.ZERO)
