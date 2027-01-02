class_name BotcrowdGoalsAdapter
extends RefCounted
## Connects a game that has money, rewards or things to unlock to goals.gd. Claude writes a subclass of this for each game.
## goals_draft.gd writes the first version out of the game's code.
## Everything must go through the game's own rules. Never a real shop, ad network or save file.

## A new game with an empty save.
func new_player(_rng: RandomNumberGenerator) -> void: pass
## Everything the game offers now, also what is too expensive or locked at the moment:
##   {"id", "kind": "play", "buy", "sell", "claim", "ad", "skip", "choose", "leave" (see below) or "wait" (until tomorrow, for example),
##    "pay": "coins", "price": 50     what it costs. "money" is real money
##    "open": false                   shown, but not possible now
##    "new": true                     a level that is not passed yet (play)
##    "needed": true                  nobody gets on without it: a licence, a key (buy)
##    "helps": false                  only for show, a hat for example (buy)
##    "opens": ["cook:5"]             what can only be done with it, by id: a recipe opens its dish (buy)
##    "once": true                    the game means to give this a single time
##    "once": "letter 3"              the same, and another action with the same text gives the same reward: only one of them may pay
##    "limit": 3                      the game means to give this so many times a day, for example ads}
## "leave" closes the game and opens it again: save with the game's own function, make a NEW game object, load into it. Everybody does it now and
## then, and whatever is less afterwards in purse(), reached() or state() is a finding. Each run has a save folder of its own, so real files are fine.
## once and limit are what the game PROMISES, from its texts and design. Do not copy what the code does: that is what gets tested.
func actions() -> Array: return []
## Does it. skill: a personality from personas.gd with "strength", 0 to 1: how well this player plays. false if the game refuses.
func act(_id: String, _skill: Dictionary, _rng: RandomNumberGenerator) -> bool: return false
## {"coins": 120.0, "gems": 3.0}
func purse() -> Dictionary: return {}
## Everything else that counts: levels passed, things owned, rewards taken. No money, no clock, no statistics.
func state() -> Variant: return null
## What every player has to pass, first to last, and what this player has passed.
func order() -> Array: return []
func reached() -> Array: return []
## Counts the days, for "limit".
func day() -> int: return 0
## Puts money into the purse, to see whether missing money is the reason that nobody gets on.
func give(_currency: String, _amount: float) -> void: pass
## How many rounds (or waits) a player should need at most for the next thing in order().
func patience() -> int: return 10
## Values that may be changed: [{"id": "harbour_price", "value": 100.0, "what": "price of the harbour"}], and how to change one for this run.
func knobs() -> Array: return []
func turn(_id: String, _value: float) -> void: pass
## Parts of the economy that this adapter leaves out, in words. The report repeats them.
func left_out() -> Array: return []

# ---- help for subclasses ----

## Everything an object of the game remembers, also in the objects it owns, without the names in `without`. Good for state().
static func everything(thing: Variant, without: Array = [], deep := 0) -> Variant:
	if deep > 8:
		return null
	if thing is Object:
		if not is_instance_valid(thing) or thing.get_script() == null or thing is Script:
			return null
		var out := {}
		for p: Dictionary in thing.get_property_list():
			if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not p.name in without:
				out[p.name] = everything(thing.get(p.name), without, deep + 1)
		return out
	if thing is Dictionary:
		var out := {}
		for k: Variant in thing:
			if not k in without:
				out[k] = everything(thing[k], without, deep + 1)
		return out
	if thing is Array:
		return thing.map(func(x: Variant) -> Variant: return everything(x, without, deep + 1))
	return thing if not thing is Callable and not thing is Signal else null

## For rounds that take long to play. Plays the real round 12 times for this `key` (the level, the skill and everything owned that
## matters in it) and from then on draws with the share that was won. play: a function without arguments that says whether it was won.
## The reward has to come from the game as usual, so let the game book a win or a loss afterwards.
func chance(key: Variant, rng: RandomNumberGenerator, play: Callable, times := 12) -> bool:
	if not _chances.has(key):
		var won := 0
		for i in times:
			won += int(play.call())
		_chances[key] = float(won) / times
	return rng.randf() < _chances[key]
var _chances := {}

## Empties the save folder, for games that save by themselves. Only ever the one that the tools made for the bots.
static func forget_saves(folder := "user://") -> void:
	if not "botcrowd_out" in OS.get_user_data_dir():
		return
	for f in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(f))
	for d in DirAccess.get_directories_at(folder):
		if d != "logs":
			forget_saves(folder.path_join(d))
