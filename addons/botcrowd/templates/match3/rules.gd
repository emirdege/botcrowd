extends RefCounted
## The rules of a small match-3 game, without any drawing. That is why bots can try a swap on a copy before they make it.

const W := 7
const H := 8
const LEVELS := [
	{"colors": 4, "moves": 14, "goal": 4500},
	{"colors": 5, "moves": 14, "goal": 2000},
	{"colors": 5, "moves": 12, "goal": 2200},
	{"colors": 6, "moves": 14, "goal": 1400},
]
var levels: Array = LEVELS.duplicate(true)
var level := 0
var board := PackedInt32Array()
var score := 0
var moves_left := 0
var result := ""       # "", "won" or "lost"
var rng := RandomNumberGenerator.new()

func start(level_: int, seed_: int) -> void:
	level = level_
	rng.seed = seed_
	score = 0
	moves_left = levels[level].moves
	result = ""
	board.resize(W * H)
	_deal()

## A board without a finished row, and with at least one swap that makes one.
func _deal() -> void:
	while true:
		board.fill(-1)      # nothing of the last board may have a say in this one
		for i in board.size():
			board[i] = rng.randi() % int(levels[level].colors)
			while _in_row(i):
				board[i] = rng.randi() % int(levels[level].colors)
		if not swaps().is_empty():
			return

func copy() -> RefCounted:
	var c: RefCounted = get_script().new()
	c.levels = levels
	c.level = level
	c.board = board.duplicate()
	c.score = score
	c.moves_left = moves_left
	c.result = result
	c.rng.seed = rng.seed
	c.rng.state = rng.state
	return c

## Every swap that makes a row: [[cell, cell], ...]
func swaps() -> Array:
	var out := []
	for i in board.size():
		for j: int in ([i + 1] if i % W < W - 1 else []) + ([i + W] if i + W < W * H else []):
			_turn(i, j)
			if _in_row(i) or _in_row(j):
				out.append([i, j])
			_turn(i, j)
	return out

## The player's move. false if it makes no row: then nothing happens.
func swap(i: int, j: int) -> bool:
	if result != "" or not (absi(i - j) == W or absi(i - j) == 1 and i / W == j / W):
		return false
	_turn(i, j)
	if not _in_row(i) and not _in_row(j):
		_turn(i, j)
		return false
	moves_left -= 1
	var chain := 1
	while true:
		var gone := []
		for c in board.size():
			if _in_row(c):
				gone.append(c)
		if gone.is_empty():
			break
		score += gone.size() * 10 * chain
		chain += 1
		for c: int in gone:
			board[c] = -1
		_fall()
	if swaps().is_empty():
		_deal()
	if score >= int(levels[level].goal):
		result = "won"
	elif moves_left == 0:
		result = "lost"
	return true

func _fall() -> void:
	for x in W:
		var to := H - 1
		for y in range(H - 1, -1, -1):
			if board[y * W + x] >= 0:
				board[to * W + x] = board[y * W + x]
				to -= 1
		for y in range(to, -1, -1):
			board[y * W + x] = rng.randi() % int(levels[level].colors)

func _turn(i: int, j: int) -> void:
	var was := board[i]
	board[i] = board[j]
	board[j] = was

func _in_row(i: int) -> bool:
	return _run(i, 1) >= 3 or _run(i, W) >= 3

func _run(i: int, step: int) -> int:
	var n := 1
	for way: int in [-step, step]:
		var at := i + way
		while at >= 0 and at < board.size() and (step == W or at / W == i / W) and board[at] == board[i] and board[i] >= 0:
			n += 1
			at += way
	return n
