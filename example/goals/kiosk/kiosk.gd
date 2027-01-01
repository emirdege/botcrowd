extends RefCounted
## A tiny kiosk for draft_check.gd. Its money has unusual names and sits in several places, as in real games.

const Shelf := preload("shelf.gd")
const LAST_DAY := 8
var data := {"sparks": 30, "stock": 0, "cleared": 0}
var coins := 5
var shelf = Shelf.new()
var opened: Array = []
var counted := 0
var open_shop := false

func begin(number: int) -> bool:
	if open_shop or number != data.cleared + 1 or number > LAST_DAY:
		return false
	open_shop = true
	return true

func serve(good: bool) -> bool:
	if not open_shop:
		return false
	open_shop = false
	if good:
		data.cleared += 1
		data.sparks += 12
	return true

func buy(item: String) -> bool: return shelf.purchase(data, item)

func decorate(colour: String) -> bool:
	match colour:
		"red", "blue":
			if coins < 2:
				return false
			coins -= 2      # coins += 99 in a comment is not money
			return true
	return false

func open_gift(number: int) -> bool:
	if number > data.cleared / 4 or opened.has(number):
		return false
	opened.append(number)
	coins += 3
	return true

func count_visitors() -> void:
	var coins_seen := 0
	coins_seen += 1
	counted = coins_seen
