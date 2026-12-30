class_name PretendStore
extends Node
## A store and an ad network that only pretend. It behaves as badly as the real ones can, always in the same order,
## so that a test can check that every reward comes exactly once. Never ship it: _ready() refuses in a release build.
##
## Let the game talk to one small script of its own with these signals and functions. Behind it stands this store while
## you test, and the real addon in the finished game.
##   store.answers = ["cancelled", "ok"]    # what happens to the next purchases or ads, one after another
##   store.buy("coins_100")

signal purchased(product: String, order: String)     # give it, remember the order, then call finish(order)
signal failed(product: String, why: String)          # "cancelled", "offline" or "pending"
signal ad_done(kind: String, rewarded: bool)

const ANSWERS := ["ok", "twice", "cancelled", "offline", "pending", "killed", "stopped"]
var answers: Array[String] = []
var delay := 0.05
var open := {}             # paid but not finished: {order: product}. A real store keeps these over a new start
var owned: Array[String] = []   # products that are bought once and restored on a new phone
var count := 0

func _ready() -> void:
	assert(OS.is_debug_build())
	if not OS.is_debug_build():
		push_error("PretendStore does not belong into a finished game")
		queue_free()

func buy(product: String, once := false) -> void:
	var answer: String = answers.pop_front() if not answers.is_empty() else "ok"
	await get_tree().create_timer(delay).timeout
	if answer in ["cancelled", "offline"]:
		failed.emit(product, answer)
		return
	count += 1
	var order := "pretend-%d" % count
	if answer == "pending":   # a parent has to agree, or cash is paid at a shop. It arrives later, perhaps days
		waiting[order] = product
		failed.emit(product, "pending")
		return
	open[order] = product
	if once and not product in owned:
		owned.append(product)
	if answer == "killed":   # the money is gone and the game was closed. It comes with the next look()
		return
	purchased.emit(product, order)
	if answer == "twice":    # the same order again, for example after a bad connection
		purchased.emit(product, order)

var waiting := {}

## The parent agreed: what was pending is paid now.
func approve() -> void:
	open.merge(waiting)
	waiting = {}

## Call at every start of the game and when it comes back: sends everything that is paid and not finished.
func look() -> void:
	for order: String in open.duplicate():
		purchased.emit(open[order], order)

## The game has given the reward and saved it.
func finish(order: String) -> void:
	open.erase(order)

## "Restore purchases", which Apple asks for. Only for things that are bought once.
func restore() -> void:
	for product in owned:
		purchased.emit(product, "restored-" + product)

func show_ad(kind: String) -> void:
	var answer: String = answers.pop_front() if not answers.is_empty() else "ok"
	await get_tree().create_timer(delay).timeout
	if answer == "offline":
		failed.emit(kind, "offline")
		return
	ad_done.emit(kind, answer != "stopped" and answer != "cancelled")
