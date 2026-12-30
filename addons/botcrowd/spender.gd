class_name BotcrowdSpender
extends RefCounted
## The wallet side of a simulated player. Uncalibrated starting guesses, like the other personalities.
##   ads     chance of watching an ad that would help right now
##   pay     chance of paying real money when a want is strongest
##   budget  most this player ever spends, counted in the game's cheapest money offer
##   looks   chance of buying something for show between two levels, when coins allow

const ALL := {
	"free": {"ads": 0.2, "pay": 0.0, "budget": 0.0, "looks": 0.1},
	"ads": {"ads": 0.95, "pay": 0.0, "budget": 0.0, "looks": 0.1},
	"small": {"ads": 0.4, "pay": 0.35, "budget": 2.0, "looks": 0.15},
	"big": {"ads": 0.1, "pay": 0.9, "budget": 30.0, "looks": 0.4},
}

var e: BotcrowdEconomy
var p: Dictionary
var rng: RandomNumberGenerator
var spent := 0.0          # real money, in the game's own currency
var ads := 0
var budget := -1.0
var log_: Array = []      # what happened on this level: {"id", "pay", "price", "want"}
var missed := {}          # wants that nothing affordable could answer, by kind
var refused := {}         # kinds of want this player already said no to paying for, on this level

func _init(economy: BotcrowdEconomy, kind: String, rng_: RandomNumberGenerator) -> void:
	e = economy
	p = (ALL.get(kind, {}) as Dictionary).duplicate()
	p.merge(e.spenders().get(kind, {}), true)
	rng = rng_

func start_level() -> void:
	log_ = []
	missed = {}
	refused = {}

## The player wants something now. pressure 0..1: how badly. Returns true if it was bought.
func want(kind: String, pressure: float) -> bool:
	var useful := e.offers().filter(func(x: Dictionary) -> bool: return x.helps == kind)
	if useful.is_empty():
		return false
	for x: Dictionary in _cheapest(useful, "coins"):
		if x.price <= e.coins() and _buy(x, kind):
			return true
	for x: Dictionary in useful:
		if x.pay == "ad" and rng.randf() < float(p.ads) and _buy(x, kind):
			return true
	if not refused.has(kind):
		if rng.randf() < float(p.pay) * pressure:
			for x: Dictionary in _cheapest(useful, "money"):
				if _can_pay(x) and _buy(x, kind):
					return true
			# No direct offer: a coin pack that covers the price, then the thing itself.
			for x: Dictionary in _cheapest(useful, "coins"):
				for pack: Dictionary in _cheapest(e.offers(), "money"):
					if pack.helps == "coins" and e.coins() + int(pack.gives) >= x.price and _can_pay(pack):
						if _buy(pack, kind) and _buy(x, kind):
							return true
		refused[kind] = true
	missed[kind] = int(missed.get(kind, 0)) + 1
	return false

## A look at the shop between two levels.
func browse() -> void:
	for i in 5:
		if rng.randf() > 0.8 or not want("power", 0.3):
			break
	missed.erase("power")   # just looking is not a need
	if rng.randf() < float(p.looks):
		want("looks", 0.3)
		missed.erase("looks")

func _cheapest(list: Array, pay: String) -> Array:
	var l := list.filter(func(x: Dictionary) -> bool: return x.pay == pay)
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.price < b.price)
	return l

func _can_pay(x: Dictionary) -> bool:
	if budget < 0.0:
		budget = float(p.budget) * float(_cheapest(e.offers(), "money")[0].price)
	return spent + float(x.price) <= budget + 0.001

func _buy(x: Dictionary, kind: String) -> bool:
	if not e.buy(x.id):
		return false
	if x.pay == "money":
		spent += float(x.price)
	elif x.pay == "ad":
		ads += 1
	log_.append({"id": x.id, "pay": x.pay, "price": x.get("price", 0), "want": kind})
	return true

func facts() -> Dictionary:
	return {"bought": log_, "missed": missed, "spent": snappedf(spent, 0.01), "ads": ads, "coins": e.coins(), "shop": e.offers().map(func(x: Dictionary) -> String: return x.id)}
