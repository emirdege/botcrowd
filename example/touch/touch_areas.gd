extends BotcrowdTouchAreas
## Each tile counts its own taps. mistake=swallowed, neighbour or twice

const Tiles := preload("res://example/touch/tiles.gd")
var game: Tiles

func start() -> Node:
	if game == null:
		game = load("res://example/touch/tiles.tscn").instantiate()
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("mistake="):
				game.mistake = arg.trim_prefix("mistake=")
	return game

func areas() -> Array:
	return range(6).map(func(i: int) -> Dictionary: return {"name": "tile %d" % (i + 1), "rect": Tiles.tile(i), "changes": {"taps %d" % (i + 1): 1}})

func state() -> Dictionary:
	var out := {}
	for i in 6:
		out["taps %d" % (i + 1)] = game.taps[i]
	return out
