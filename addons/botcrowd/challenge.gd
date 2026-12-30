class_name BotcrowdChallenge
extends RefCounted
## Something a player wins or loses again and again: puzzle levels, races, matches.
## Library cards have a small subclass of this, so that an idea can be tried before it is built.

var rng := RandomNumberGenerator.new()
## Levels, tracks or medals finished so far.
var cleared := 0

func start() -> void: pass
## One try by a player with this skill (0..1). Returns {"won": bool}, and "close": bool if the idea
## has narrow finishes, which means it could have gone either way.
func play(_skill: float) -> Dictionary: return {"won": false}

## Chance to win when a skill meets a difficulty, both 0..1. Equal means one in two.
static func chance(skill: float, difficulty: float) -> float:
	return 1.0 / (1.0 + exp(-9.0 * (skill - difficulty)))
