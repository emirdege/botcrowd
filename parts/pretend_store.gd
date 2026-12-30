class_name PretendStore
extends Node
## A store and an ad network that only pretend, to try the game against everything the real ones do. For tests only:
## in a release build every purchase fails.
##
## Let the game talk to one small script of its own with these signals and functions. Behind it stands this store while
## you test, and the real addon in the finished game.
##   store.answers = ["cancelled", "ok"]    # what happens to the next purchases or ads, one after another. Then always "ok"
##   store.buy("coins_100")
##   store.buy("no_ads", true)              # bought once and kept for ever
##
## The game has to do this, in this order:
##   func on_purchased(product: String, order: String) -> void:
##       if not order in save.data.orders:       # the same order can come more than once
##           save.data.orders.append(order)      # in the same file as the coins, so that both are saved or none
##           give(product)
##       if save.write(true) == OK:              # not saved: do not finish, then the store sends it again
##           store.finish(order)
## and call look() at every start. What is bought once is safer without counting: on means on, however often it comes.
##
## The purchases are kept in a file, as a real store keeps them on its server, also when the game's own save is gone.

signal purchased(product: String, order: String)
signal failed(product: String, why: String)          # "cancelled", "offline", "pending", "busy", "owned"
signal ad_done(kind: String, rewarded: bool)         # comes after every ad, also when it could not be shown

const FOR_BUY := ["ok", "twice", "cancelled", "offline", "pending", "killed"]
const FOR_ADS := ["ok", "stopped", "offline"]
const SERVER := "user://pretend_store.cfg"
var answers: Array[String] = []
var delay := 0.05
var server := {"count": 0, "open": {}, "waiting": {}, "owned": {}}   # orders: {order: product}. owned: {product: order}
var _busy := {}

func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(SERVER) == OK:
		server = c.get_value("store", "server", server)

func buy(product: String, once := false) -> void:
	if not OS.is_debug_build() or _busy.has(product):
		failed.emit(product, "busy" if _busy.has(product) else "offline")
		return
	if server.owned.has(product):
		failed.emit(product, "owned")
		return
	var answer := _answer(FOR_BUY)
	_busy[product] = true
	await get_tree().create_timer(delay, true, false, true).timeout
	_busy.erase(product)
	if answer in ["cancelled", "offline"]:
		failed.emit(product, answer)
		return
	server.count += 1
	var order := "pretend-%d" % server.count
	if answer == "pending":   # a parent has to agree, or cash is paid at a shop. It arrives later, perhaps in days
		server.waiting[order] = [product, once]
		_keep()
		failed.emit(product, "pending")
		return
	_paid(product, order, once)
	if answer == "killed":    # the money is gone and the game was closed. It comes with the next look()
		return
	purchased.emit(product, order)
	if answer == "twice":     # the same order again, for example after a bad connection
		purchased.emit(product, order)

func _paid(product: String, order: String, once: bool) -> void:
	server.open[order] = product
	if once:
		server.owned[product] = order
	_keep()

## The parent agreed, or did not. Without an order it means all that wait.
func approve(yes := true, order := "") -> void:
	for one: String in server.waiting.keys():
		if order in ["", one]:
			var what: Array = server.waiting[one]
			server.waiting.erase(one)
			if yes:
				_paid(what[0], one, what[1])
	_keep()

## Call at every start of the game and when it comes back: sends everything that is paid and not finished.
func look() -> void:
	for order: String in server.open.keys():
		if server.open.has(order):
			purchased.emit(server.open[order], order)

## The game has given the reward and saved it.
func finish(order: String) -> void:
	server.open.erase(order)
	_keep()

## "Restore purchases", which Apple asks for. Only for things that are bought once. Coins that were spent do not come back.
func restore() -> void:
	for product: String in server.owned.keys():
		purchased.emit(product, server.owned[product])

func show_ad(kind: String) -> void:
	var answer := _answer(FOR_ADS)
	await get_tree().create_timer(delay, true, false, true).timeout
	ad_done.emit(kind, answer == "ok" and OS.is_debug_build())

## Another customer, who never bought anything.
func forget() -> void:
	server = {"count": server.count, "open": {}, "waiting": {}, "owned": {}}
	_keep()

func _answer(allowed: Array) -> String:
	var answer: String = answers.pop_front() if not answers.is_empty() else "ok"
	if not answer in allowed:
		push_error("PretendStore: \"%s\" is not one of %s" % [answer, ", ".join(allowed)])
		return "offline"
	return answer

func _keep() -> void:
	var c := ConfigFile.new()
	c.set_value("store", "server", server)
	c.save(SERVER)
