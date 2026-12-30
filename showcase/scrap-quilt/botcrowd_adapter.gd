extends BotcrowdRealtimeAdapter
## Simulated players for Scrap Quilt. They drag the scraps with a finger, as on a phone.
## Two levels, the same game: with the mistakes and repaired. A quilt counts as won after 40 scraps.

const GOAL := 40
const SPEED := 1100.0        # of the finger, for each second
## How often a player only touches a scrap and thinks again. Our guess, so the number of taps means nothing.
## What the game makes of them does.
const TAPS := {"novice": 0.15, "impatient": 0.1, "expert": 0.03}

var game: Node
var rng := RandomNumberGenerator.new()
var who := "machine"
var slot := 0
var wish := Vector2i.ZERO    # where the player wants the scrap
var sure := false            # sees it in the right place and lets go
var tap := 0                 # frames left of a short touch
var rest := 0
var placed := 0
var taps := 0
var taken := 0               # taps that the game took as a move

func start_game() -> Node:
	game = load("res://quilt.tscn").instantiate()
	return game

func level_count() -> int: return 2
func level_name(l: int) -> String: return ["With the mistake", "Repaired"][l]

func begin_level(l: int, r: RandomNumberGenerator) -> void:
	rng.seed = r.randi()
	game.set_repaired(l == 1)
	game.new_game()
	placed = 0
	taps = 0
	taken = 0
	tap = 0

func state() -> String:
	return "won" if placed >= GOAL else ("lost" if game.over else "playing")

func sense() -> Variant: return _at

func predict(seen: Variant, controls: Array, delta: float) -> Variant:
	for u: Vector2 in controls:
		seen += u * SPEED * delta
	return seen

func decide(seen: Variant, p: Dictionary) -> Vector2:
	who = "novice" if p.error > 0.25 else ("impatient" if p.error > 0.1 else ("expert" if p.error > 0.0 else "machine"))
	if game.held < 0:
		return Vector2.ZERO
	var middle: Vector2 = game.board.position + (Vector2(wish) + Vector2(game.basket[slot].size) / 2.0) * game.CELL
	var way: Vector2 = middle + Vector2(0, game.above) - seen
	sure = maxf(absf(way.x), absf(way.y)) < 20.0
	return (way / 130.0).limit_length(1.0)

func act(control: Vector2) -> void:
	if rest > 0:
		rest -= 1
	elif not _down:
		_choose()
		sure = false
		tap = 8 if rng.randf() < TAPS.get(who, 0.0) else 0
		press(game.place(slot))
	elif tap > 0:
		tap -= 1
		if tap == 0:
			taps += 1
			taken += _let_go()
	elif sure:
		placed += _let_go()
	else:
		drag(_at + control * SPEED / 60.0)

## 1 if the scrap went onto the quilt
func _let_go() -> int:
	var before: Dictionary = game.basket[slot]
	release()
	sure = false
	rest = 12
	return int(not is_same(before, game.basket[slot]))

## Everybody likes full lines and dislikes holes. Beginners judge less exactly.
func _choose() -> void:
	var blur: float = {"novice": 6.0, "impatient": 4.0, "expert": 0.3}.get(who, 0.0)
	var best := -INF
	for s in 3:
		for i in 49:
			var at := Vector2i(i % 7, floori(i / 7.0))
			if game.fits(game.basket[s], at):
				var worth := _worth(game.basket[s].cells, at) + rng.randfn() * blur
				if worth > best:
					best = worth
					slot = s
					wish = at

func _worth(cells: Array, at: Vector2i) -> float:
	var next: Dictionary = game.quilt.duplicate()
	for c: Vector2i in cells:
		next[c + at] = 0
	var full := {}
	var lines := 0
	for i in 7:
		var row := range(7).map(func(j: int) -> Vector2i: return Vector2i(j, i))
		var column := range(7).map(func(j: int) -> Vector2i: return Vector2i(i, j))
		for line: Array in [row, column]:
			if line.all(func(c: Vector2i) -> bool: return next.has(c)):
				lines += 1
				for c: Vector2i in line:
					full[c] = true
	for c: Vector2i in full:
		next.erase(c)
	var edges := 0
	for i in 49:
		var c := Vector2i(i % 7, floori(i / 7.0))
		edges += int(c.x < 6 and next.has(c) != next.has(c + Vector2i(1, 0))) + int(c.y < 6 and next.has(c) != next.has(c + Vector2i(0, 1)))
	return lines * 12.0 - edges - next.size() * 0.5

func progress() -> float: return clampf(float(placed) / GOAL, 0.0, 1.0)
func outcome() -> Dictionary: return {"reason": "no room", "seconds": placed, "taps": taps, "taps_taken_as_a_move": taken}

func retry(t: float) -> void:
	if t > 0.5:
		placed = 0
		taps = 0
		taken = 0
		tap = 0
		game.new_game()
