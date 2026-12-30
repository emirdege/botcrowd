extends "res://library/puzzle/difficulty/models/steady.gd"
## Blocks of ten levels. Each block teaches one new idea with easy levels, then mixes it with the old ones.

const BLOCK := 10
const NEW_IDEA := 0.20         # how much easier a block starts than the last one ended

func difficulty(level: int) -> float:
	var inside := float(level % BLOCK) / (BLOCK - 1)
	return super(level) + NEW_IDEA * (inside - 0.5)
