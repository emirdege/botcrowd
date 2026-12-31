extends BotcrowdAdapter
## Match-3, and other games in which a player makes one move after another: tile, card and merge games.
## Copy this file and change the lines marked with "YOURS".

const Rules := preload("rules.gd")      # YOURS: the script that holds your rules, without drawing
var rules := Rules.new()
var luck := RandomNumberGenerator.new()
var swaps := []

func new_player(rng: RandomNumberGenerator) -> void:
	luck.seed = rng.randi()

func level_count() -> int:
	return rules.levels.size()      # YOURS

func begin_level(level: int) -> void:
	rules.start(level, luck.randi())      # YOURS: start this level, with this seed for everything random
	swaps = rules.swaps()

## One entry for each move that is possible now. The bot chooses by its number in this list.
func moves() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s: Array in swaps:      # YOURS: every move the rules allow now
		out.append({"from": s[0], "to": s[1]})
	return out

## One move, then look at the board again.
func max_moves() -> int:
	return 1

## How good the move looks, 0 to 1. Tried on a copy: the player's own board must not change.
## 1.0 only if it wins for sure. Stones that will fall from above are not known yet, so this one stays below.
func judge(plan: Array[int]) -> float:
	if plan.is_empty() or plan[0] >= swaps.size():
		return 0.0
	var c: RefCounted = rules.copy()
	c.rng.seed = 1      # the bot must not know which stones come next
	c.swap(swaps[plan[0]][0], swaps[plan[0]][1])      # YOURS: the move, on the copy
	return clampf(float(c.score - rules.score) / 200.0, 0.0, 0.95)      # YOURS: what a good player looks at

## Makes the move in the real game. "going": the level is not over, so this was neither won nor lost.
func commit(plan: Array[int]) -> Dictionary:
	if not plan.is_empty() and plan[0] < swaps.size():
		rules.swap(swaps[plan[0]][0], swaps[plan[0]][1])      # YOURS: the move, in the game
	var out := {"won": rules.result == "won", "reason": "out of moves", "seconds": 1.5, "going": rules.result == ""}
	if rules.result == "lost":
		rules.start(rules.level, luck.randi())      # YOURS: the same level again
	swaps = rules.swaps()
	return out

## Everything that a move can change. check_adapter.gd compares it before and after.
func fingerprint() -> Variant:
	return [rules.board, rules.score, rules.moves_left]      # YOURS

# ---- optional: what the report and try.gd may suggest to change ----
func knobs(level: int) -> Array:
	var l: Dictionary = rules.levels[level]
	return [
		{"id": "moves", "what": "the number of moves", "value": l.moves, "min": 3, "max": 60, "step": 1, "easier": 1},
		{"id": "goal", "what": "the points needed", "value": l.goal, "min": 100, "max": 10000, "step": 50, "easier": -1},
		{"id": "colors", "what": "the number of colours", "value": l.colors, "min": 3, "max": 6, "step": 1, "easier": -1},
	]

func turn(level: int, id: String, value: float) -> void:
	rules.levels[level][id] = int(value)
