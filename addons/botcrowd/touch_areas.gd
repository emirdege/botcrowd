class_name BotcrowdTouchAreas
extends RefCounted
## Tells touch.gd where a game can be touched and what has to happen then. Claude writes a subclass for each game: touch_areas.gd.
## Only for what the game draws and measures itself: cards, tiles, pieces to drag. Ordinary buttons are measured by screens.gd.

var tree: SceneTree

## Opens the game in the state to be tested. Called again before every touch, so it has to give the same state every time, except for
## what is random in the game itself. Return the root of the game the first time and the same one later, or null if the main scene is fine.
func start() -> Node: return null
## Everything that can be touched now, in the game's own coordinates:
## [{"name": "card 1", "rect": Rect2(20, 900, 120, 160), "changes": {"chosen": 1}}]
## changes: what a short tap has to change in state(). A number means that it grows by so much, null that it changes at all.
## {} means that a tap must change nothing, as with a piece that has to be dragged.
func areas() -> Array: return []
## What a touch can change, by name: {"chosen": 0, "coins": 30}. Leave out what changes by itself, such as a clock.
func state() -> Dictionary: return {}
