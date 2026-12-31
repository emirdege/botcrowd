extends BotcrowdTouchAreas
## For addons/botcrowd/touch.gd: the three scraps in the basket. They have to be dragged, so a tap must change nothing.
##   repaired=yes   the game after the repair

var game: Node

func start() -> Node:
	if game == null:
		game = load("res://quilt.tscn").instantiate()
		return game
	var repaired := "repaired=yes" in OS.get_cmdline_user_args()
	if game.repaired != repaired:
		game.set_repaired(repaired)
	game.new_game()
	return game

func areas() -> Array:
	return range(3).map(func(i: int) -> Dictionary: return {"name": "scrap %d" % (i + 1), "rect": Rect2(game.place(i) - Vector2(60, 50), Vector2(120, 100)), "changes": {}})

func state() -> Dictionary:
	return {"quilt": game.quilt, "score": game.score, "basket": game.basket}
