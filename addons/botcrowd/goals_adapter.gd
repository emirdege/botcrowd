class_name BotcrowdGoalsAdapter
extends RefCounted
## Connects a game that has money, rewards or things to unlock to goals.gd. Claude writes a subclass of this for each game.
## Everything must go through the game's own rules. Never a real shop, ad network or save file.

## A new game with an empty save.
func new_player(_rng: RandomNumberGenerator) -> void: pass
## Everything the game offers now, also what is too expensive or locked at the moment:
##   {"id", "kind": "play", "buy", "sell", "claim", "ad", "skip", "choose", "leave" (and come back) or "wait" (until tomorrow, for example),
##    "pay": "coins", "price": 50     what it costs. "money" is real money
##    "open": false                   shown, but not possible now
##    "new": true                     a level that is not passed yet (play)
##    "needed": true                  nobody gets on without it: a licence, a key (buy)
##    "helps": false                  only for show, a hat for example (buy)
##    "once": true                    the game means to give this a single time
##    "limit": 3                      the game means to give this so many times a day, for example ads}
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
