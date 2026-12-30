extends BotcrowdVariants
## Keys 1, 2 and 3 switch the look while you play, H shows the names. Remove this autoload when you have chosen.

func variants() -> Array:
	return [{"name": "Boxes", "terms": "as it was"}, {"name": "Living manuscript", "terms": "ink line, gold leaf, words that come back"},
		{"name": "Night print", "terms": "linocut, two inks, carved light"}]

func apply(index: int) -> bool:
	Ink.mode = index
	return false

## Plays by itself, only for pictures. LOSE=1 in the environment stands still among the snails.
func demo(_seconds: float) -> void:
	var p: Player = get_tree().get_first_node_in_group("player")
	if p == null:
		return
	var lose := OS.has_environment("LOSE")
	var near := 9999.0
	for e: Node2D in get_tree().get_nodes_in_group("enemy"):
		if absf(e.position.y - p.position.y) < 60 and e.position.x > p.position.x - 30:
			near = minf(near, e.position.x - p.position.x)
	var x := p.position.x
	var gap := (x > 850 and x < 900) or (x > 1670 and x < 1720)
	hold_key(KEY_LEFT, near < 52 and not lose)
	hold_key(KEY_RIGHT, near > 66 and not (lose and x > 590))
	hold_key(KEY_X, near < 69 and not lose)
	hold_key(KEY_SPACE, gap and p.is_on_floor())
