class_name BotcrowdGrowth
extends RefCounted
## One way a character (or a business, or a town) can grow over days and weeks.
## Library cards have a small subclass of this, so that a growth idea can be tried before it is built.

var rng := RandomNumberGenerator.new()
var money := 0.0
## Moments a player would notice: a new tier, a reset, a rare item. Not every small level.
var highlights := 0

func start() -> void: pass
## How strong the character is. Only compared with itself, never between two models.
func power() -> float: return 1.0
## Time goes by. "online" is false while the game is closed.
func pass_time(_seconds: float, _online: bool) -> void: pass
## A new day began: daily gifts and limits.
func new_day() -> void: pass
## What the player could do right now: [{"id", "price", "gain"}]; gain 0.1 = 10% stronger.
func choices() -> Array[Dictionary]: return []
func take(_id: Variant) -> void: pass
