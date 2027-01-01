extends BotcrowdGoalsAdapter
## Connects harbour.gd to goals.gd. seed_=, fault= and hard= choose the game.

const Harbour := preload("harbour.gd")
var options := {}
var game: Harbour

func new_player(_rng: RandomNumberGenerator) -> void:
	game = Harbour.new(int(options.get("game", "1")), options.get("fault", ""), int(options.get("hard", "3")))

func actions() -> Array:
	var gate: bool = game.passed >= int(game.v.licence_at) and not game.licence
	var list := []
	if game.passed < Harbour.TRIPS:
		list.append({"id": "trip", "kind": "play", "new": true, "open": not gate})
	for what: String in ["sail", "hull", "compass", "fish", "hat"]:
		if not (what == "compass" and game.compass or what == "hat" and game.hat or what == "sail" and game.sail >= 14 or what == "hull" and game.hull >= 14):
			list.append({"id": "buy:" + what, "kind": "buy", "pay": "coins", "price": game.price(what), "helps": not what in ["hat", "fish"]})
	if gate:
		list.append({"id": "buy:licence", "kind": "buy", "pay": "pearls" if game.v.pearl_price > 0.0 else "coins", "price": game.price("licence"), "needed": true})
	if game.fish > 0:
		list.append({"id": "sell:fish", "kind": "sell"})
	list.append({"id": "gift", "kind": "claim", "limit": 1, "open": game.gift_day != game.today})
	for n in 4:
		if game.passed >= (n + 1) * 5 and not game.chest.has(n):
			list.append({"id": "chest:%d" % n, "kind": "claim", "once": true})
	list.append({"id": "ad", "kind": "ad", "limit": 3, "open": game.ads_today < int(game.v.ads)})
	list.append({"id": "ticket", "kind": "skip", "pay": "coins", "price": game.price("ticket"), "open": not gate and game.passed < Harbour.TRIPS - 2})
	list.append({"id": "leave", "kind": "leave"})
	list.append({"id": "pearls", "kind": "buy", "pay": "money", "price": 2.0, "helps": gate and game.v.pearl_price > 0.0})
	list.append({"id": "sleep", "kind": "wait"})
	return list

func act(id: String, skill: Dictionary, rng: RandomNumberGenerator) -> bool:
	match id.get_slice(":", 0):
		"trip": return game.trip(skill.strength, rng.randf())
		"buy": return game.buy(id.get_slice(":", 1))
		"sell": return game.sell_fish()
		"gift": return game.gift()
		"chest": return game.open_chest(int(id.get_slice(":", 1)))
		"ad": return game.ad()
		"ticket": return game.ticket()
		"leave": game.leave()
		"pearls": game.pearls_for_money()
		"sleep": game.sleep()
	return true

func purse() -> Dictionary: return {"coins": game.coins, "pearls": game.pearls}
func state() -> Variant: return [game.passed, game.sail, game.hull, game.fish, game.compass, game.hat, game.licence, game.gift_day == game.today, game.chest.keys(), game.ads_today]
func order() -> Array: return range(Harbour.TRIPS).map(func(n: int) -> String: return "trip %d" % (n + 1))
func reached() -> Array: return game.passed_list.map(func(n: int) -> String: return "trip %d" % (n + 1))
func day() -> int: return game.today
func give(currency: String, amount: float) -> void:
	if currency == "coins":
		game.coins += amount
	elif currency == "pearls":
		game.pearls += amount
func patience() -> int: return 12
func knobs() -> Array:
	var what := {"fish_back": ["fish", "what the market pays for a fish, as a share of its price"], "licence_price": ["licence", "price of the licence"], "pearl_price": ["licence", "pearls for the licence"], "compass_help": ["compass", "help of the compass"], "reward_growth": ["coins", "how much more each trip pays"], "reward": ["coins", "coins for the first trip"]}
	return what.keys().filter(func(k: String) -> bool: return game.v[k] > 0.0).map(func(k: String) -> Dictionary: return {"id": k, "value": game.v[k], "what": what[k][1], "for": ["buy:" + what[k][0], "sell:" + what[k][0], what[k][0]]})
func turn(id: String, value: float) -> void: game.v[id] = value
func left_out() -> Array: return ["The price of pearls in real money: the game does not show it."]
