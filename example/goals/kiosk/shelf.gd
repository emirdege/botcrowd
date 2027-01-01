extends RefCounted

const GOODS := {
	"tea": {"cost": 9},
	"cake": {"cost": 14}
}

func purchase(data: Dictionary, item: String) -> bool:
	if not GOODS.has(item) or data.sparks < GOODS[item].cost:
		return false
	data.sparks -= GOODS[item].cost
	data.stock += 1
	return true
