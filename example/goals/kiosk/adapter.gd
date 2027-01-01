extends BotcrowdGoalsAdapter
## The draft for kiosk.gd with every ASK answered. spoil= breaks one thing on purpose, for draft_check.gd.

const Game := preload("kiosk.gd")
static var left := 0
var options := {}
var game: Game

func new_player(_rng: RandomNumberGenerator) -> void:
	game = Game.new()
	if options.get("spoil", "") == "leftover":
		game.coins += left
	left += 1

func actions() -> Array:
	var list := [{"id": "day", "kind": "play", "new": true, "open": game.data.cleared < Game.LAST_DAY}]
	for item: String in Game.Shelf.GOODS:
		var price: int = Game.Shelf.GOODS[item].cost + (1 if options.get("spoil", "") == "price" else 0)
		list.append({"id": "buy:" + item, "kind": "buy", "pay": "sparks", "price": float(price), "helps": false})
	for colour: String in ["red", "blue"] + (["green"] if options.get("spoil", "") == "refused" else []):
		list.append({"id": "decorate:" + colour, "kind": "buy", "pay": "coins", "price": 2.0, "helps": false})
	for n in [1, 2]:
		if not game.opened.has(n):
			list.append({"id": "gift:%d" % n, "kind": "claim", "once": true, "open": n <= game.data.cleared / 4})
	return list

func act(id: String, skill: Dictionary, rng: RandomNumberGenerator) -> bool:
	match id.get_slice(":", 0):
		"day": return game.begin(game.data.cleared + 1) and game.serve(rng.randf() < 0.3 + skill.strength * 0.6)
		"buy": return game.buy(id.get_slice(":", 1))
		"decorate": return game.decorate(id.get_slice(":", 1))
		"gift": return game.open_gift(int(id.get_slice(":", 1)))
	return false

func purse() -> Dictionary: return {"sparks": float(game.data.sparks), "coins": float(game.coins)}
func state() -> Variant:
	if options.get("spoil", "") == "slow":
		OS.delay_msec(20)      # as if the game saved to disk every time
	return everything(game, ["sparks", "coins", "counted"])
func order() -> Array: return [] if options.get("spoil", "") == "order" else range(Game.LAST_DAY).map(func(n: int) -> String: return "day %d" % (n + 1))
func reached() -> Array: return range(game.data.cleared).map(func(n: int) -> String: return "day %d" % (n + 1))
func give(currency: String, amount: float) -> void:
	if currency == "coins":
		game.coins += int(amount)
	elif options.get("spoil", "") != "give":
		game.data.sparks += int(amount)
func left_out() -> Array: return ["menu.gd:8, a code of the people who make the game"]
