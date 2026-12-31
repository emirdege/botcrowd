extends BotcrowdIdleAdapter
## An idle, clicker or tycoon game. Copy this file and change the lines marked with "YOURS".
## Then: godot --headless --path GAME --script res://addons/botcrowd/idle.gd -- adapter=res://botcrowd_adapter.gd

const Rules := preload("rules.gd")      # YOURS: the script that counts coins and time, without drawing
var rules := Rules.new()

func new_player(_rng: RandomNumberGenerator) -> void:
	rules = Rules.new()      # YOURS: a new game, not the player's save

func pass_time(seconds: float, watching: bool) -> void:
	rules.pass_time(seconds, watching)      # YOURS: the same function that the game calls, also for the time away

func tap() -> void:
	rules.pick()      # YOURS, or leave it out if tapping earns nothing

func coins() -> float: return rules.coins      # YOURS
func income() -> float: return rules.income()      # YOURS

func offers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Dictionary in rules.buildings:      # YOURS: everything the shop shows
		if rules.visible(b.id):
			out.append({"id": b.id, "pay": "coins", "price": rules.price(b.id), "gain": b.earns})
	if rules.boost <= 0.0:      # YOURS: ads for a reward. Take this out if there are none
		out.append({"id": "double by ad", "pay": "ad", "price": 0.0, "gain": rules.income(), "lasts": Rules.BOOST_SECONDS})
	if not rules.twice:      # YOURS: what costs real money. Take this out if nothing does
		out.append({"id": "double for ever", "pay": "money", "price": 4.99, "gain": rules.income()})
	return out

func buy(id: String) -> bool:
	match id:
		"double by ad":
			rules.boost = Rules.BOOST_SECONDS
			return true
		"double for ever":
			rules.twice = true
			return true
	return rules.buy(id)      # YOURS

func reached() -> Array:
	return rules.owned.keys()      # YOURS: what is new for the player, by name

func fingerprint() -> Variant:
	return [rules.coins, rules.all_time, rules.owned, rules.boost, rules.twice]      # YOURS
