class_name BotcrowdStoryAdapter
extends RefCounted
## Connects a game with a story that branches to story.gd. Claude writes a subclass of this for each game.
## Everything goes through the game's own rules: the same functions that a click calls.

## The story from its beginning, with nothing remembered. Called very often, so build only the story and no pictures.
func start() -> void: pass
## The name of the place in the story where the reader is now, as the game's data calls it.
func scene() -> String: return ""
## What the reader reads now and sees in numbers, if it can differ between two visits. Else leave it empty.
func shown() -> String: return ""
## What can be chosen now, also what is shown but locked: [{"id": "help her", "open": true}]. A plain "go on" is an option, too.
func options() -> Array: return []
## Does it. false if the game refuses.
func choose(_id: String) -> bool: return false
## Has an ending been reached?
func over() -> bool: return false
## All that the story remembers: flags, things, trust. No clock, no history of lines. Sort what has no order.
func state() -> Variant: return null
## Every scene in the game's data, reached or not.
func scenes() -> Array: return []
## What this adapter leaves out, in words. The report repeats it.
func left_out() -> Array: return []
