extends RefCounted
## A small harbour game without pictures: 20 trips, coins, pearls, a shop, daily gifts and ads. With fault= one rule is broken.
## The same seed gives the same game, healthy or not. Made for check.gd beside this file.

const TRIPS := 20
var fault := ""
var hard := 3            # 1 mild, 2, 3 strong
var coins := 0.0
var pearls := 0.0
var passed := 0
var passed_list := []
var sail := 0            # upgrades, these make trips easier
var hull := 0
var fish := 0            # goods that can be sold again
var compass := false     # the product that may help nobody
var hat := false
var licence := false     # needed from one trip on
var gift_day := -1
var chest := {}          # chests opened, one for every five trips
var ads_today := 0
var today := 0
var v := {}              # every value of the game

func _init(seed_: int, fault_: String, hard_: int) -> void:
	fault = fault_
	hard = clampi(hard_, 1, 3)
	var r := RandomNumberGenerator.new()
	r.seed = seed_ + 99
	v = {"reward": r.randf_range(18.0, 26.0), "reward_growth": r.randf_range(1.5, 2.5), "sail_price": r.randf_range(24.0, 34.0), "sail_growth": r.randf_range(1.17, 1.21),
		"hull_price": r.randf_range(30.0, 42.0), "hull_growth": r.randf_range(1.18, 1.23), "fish_price": roundf(r.randf_range(12.0, 20.0)), "fish_back": 0.6, "licence_price": r.randf_range(90.0, 130.0),
		"licence_at": r.randi_range(7, 11), "compass_price": r.randf_range(50.0, 80.0), "compass_help": 0.09, "gift": 15.0, "chest": 40.0, "ad": 20.0, "ads": 3.0, "pearl_price": 0.0, "ticket": r.randf_range(25.0, 40.0)}
	match fault:
		"loop":       # sold for more than it costs: at once, only with two upgrades, or only after trip 8
			v.fish_back = [1.05, 1.15, 1.3][hard - 1]
		"piles":      # the rewards run away from the prices
			v.reward_growth *= [40.0, 60.0, 100.0][hard - 1]
		"short":      # a licence that nobody can afford in time
			v.licence_price *= [40.0, 60.0, 90.0][hard - 1]
		"wall":       # the licence costs pearls, and those are only sold for money
			v.pearl_price = [8.0, 15.0, 30.0][hard - 1]
		"useless":    # help so small that it is rounded away
			v.compass_help = [0.0015, 0.0005, 0.0][hard - 1]

func price(what: String) -> float:
	match what:
		"sail": return roundf(v.sail_price * pow(v.sail_growth, sail))
		"hull": return roundf(v.hull_price * pow(v.hull_growth, hull))
		"fish": return v.fish_price
		"compass": return roundf(v.compass_price)
		"licence": return roundf(v.pearl_price if v.pearl_price > 0.0 else v.licence_price)
		"hat": return 45.0
		"ticket": return roundf(v.ticket)
	return 0.0

func fish_worth() -> float:
	if fault == "loop" and (hard == 2 and sail < 2 or hard == 1 and passed < 8):
		return floorf(v.fish_price * 0.6)
	return ceilf(v.fish_price * v.fish_back) if v.fish_back > 1.0 else floorf(v.fish_price * v.fish_back)

func chance(strength: float) -> float:
	var need := passed * 0.065
	return clampf(0.3 + strength * 0.5 + sail * 0.07 + hull * 0.05 + (v.compass_help if compass else 0.0) - need, 0.05, 0.97)

func trip(strength: float, luck: float) -> bool:
	if passed >= TRIPS or passed >= int(v.licence_at) and not licence:
		return false
	today += 1 if luck < 0.0 else 0
	if luck < chance(strength):
		_pass(passed)
		coins += roundf(v.reward + v.reward_growth * passed)
		passed += 1
		return true
	coins += roundf((v.reward + v.reward_growth * passed) * 0.35)
	return true

func _pass(n: int) -> void:
	if not n in passed_list:
		passed_list.append(n)

func buy(what: String) -> bool:
	var cost := price(what)
	if what == "licence" and (licence or passed < int(v.licence_at)) or what == "compass" and compass or what == "hat" and hat or what == "sail" and sail >= 14 or what == "hull" and hull >= 14:
		return false
	if what == "licence" and v.pearl_price > 0.0:
		if pearls < cost:
			return false
		pearls -= cost
	elif coins < cost:
		return false
	else:
		coins -= cost
	match what:
		"sail": sail += 1
		"hull": hull += 1
		"fish": fish += 1
		"compass": compass = true
		"hat": hat = true
		"licence": licence = true
	return true

func sell_fish() -> bool:
	if fish < 1:
		return false
	fish -= 1
	coins += fish_worth()
	return true

func gift() -> bool:
	# Broken, strong: every time. Medium: again after the shop was left. Mild: that happens only from trip 5 on.
	if gift_day == today and not (fault == "again" and hard == 3):
		return false
	gift_day = today
	coins += v.gift
	return true

func leave() -> void:
	if fault == "again" and (hard == 2 or hard == 1 and passed >= 5):
		gift_day = -1
	if fault == "lost":      # not everything comes back: a third of the coins, late; a part of the ship, later than most people test; the sails, at once
		match hard:
			1: coins -= floorf(coins / 3.0) if passed >= 5 else 0.0
			2: hull -= int(passed >= 10 and hull > 0)
			3: sail = 0

func open_chest(n: int) -> bool:
	if chest.has(n) or passed < (n + 1) * 5:
		return false
	chest[n] = true
	coins += v.chest
	return true

func ad() -> bool:
	if ads_today >= int(v.ads):
		return false
	ads_today += 1
	coins += v.ad
	return true

## Goes on after the trip that is lost again and again. Broken: two at once, or past the licence.
func ticket() -> bool:
	if coins < price("ticket") or passed >= TRIPS - 2 or passed >= int(v.licence_at) and not licence:
		return false
	coins -= price("ticket")
	_pass(passed)
	passed += 1
	if fault == "skipped" and (hard == 3 or hard == 2 and passed % 4 == 0 or hard == 1 and passed == 13):
		passed += 1
	return true

func sleep() -> void:
	today += 1
	ads_today = 0
	coins += 12.0

func pearls_for_money() -> void:
	pearls += 50.0
