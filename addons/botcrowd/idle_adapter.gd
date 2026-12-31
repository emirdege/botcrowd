class_name BotcrowdIdleAdapter
extends RefCounted
## Connects an idle, clicker or tycoon game to idle.gd: games that go on while nobody plays.
## Claude writes a subclass of this for each game. Only the game's own rules may count time and money.

## A new game with an empty save. Must not touch the real save file or the network.
func new_player(_rng: RandomNumberGenerator) -> void: pass
## Lets time go by. watching: the game is open. Otherwise the player is away, and the game's rule for that time counts.
func pass_time(_seconds: float, _watching: bool) -> void: pass
## One tap, if tapping earns something. Called four times a second while the player taps.
func tap() -> void: pass
## What can be bought now, also what is too expensive now, but not what the shop does not show yet:
##   {"id", "pay": "coins", "ad" or "money", "price", "gain": coins for each second more (a guess is enough), "lasts": seconds, 0 for ever}
func offers() -> Array[Dictionary]: return []
func coins() -> float: return 0.0
## Coins for each second at this moment.
func income() -> float: return 0.0
## Buys it with the game's own rule. false if the game refuses. Never a real shop or ad network.
func buy(_id: String) -> bool: return false
## What the player has reached so far, by name. New names are what keeps an idle game going: a new building, area or character.
func reached() -> Array: return []
## Everything that can change in the game. check_adapter.gd compares it before and after.
func fingerprint() -> Variant: return null
