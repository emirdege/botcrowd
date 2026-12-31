class_name BotcrowdAdapter
extends RefCounted
## Connects one game to the bots. Claude writes a subclass of this for each game.
## This version fits games where a player plans moves and then commits (puzzles, turn based).

## true in sweep mode: give no starting stock of hints, so levels are compared fairly.
var practice := false

## New player, clean save. Must not touch the real save file or the network.
func new_player(_rng: RandomNumberGenerator) -> void: pass
func level_count() -> int: return 0
func begin_level(_level: int) -> void: pass
## Every move the player could put in the plan. "advanced": true marks moves beginners overlook.
func moves() -> Array[Dictionary]: return []
func max_moves() -> int: return 1
## How solved the plan looks, 0..1. 1.0 means the rules say it wins.
func judge(_plan: Array[int]) -> float: return 0.0
## Plays the plan with the real game code: {"won", "reason", "seconds", "issue"}
## In games that are played one move at a time (match-3, cards) add "going": true until the level is won or lost.
func commit(_plan: Array[int]) -> Dictionary: return {}
## Optional: everything in the game that a move can change. check_adapter.gd compares it before and after.
func fingerprint() -> Variant: return null
## Free or paid hint; returns the corrected plan, or null if none is available.
func hint(_plan: Array[int]) -> Variant: return null
## Which moves of the plan the hint confirmed as right; the bot will not change them.
func trusted_after_hint(plan: Array[int]) -> Array[int]: return plan
## Seconds the player must wait before the next attempt (lives, energy). 0 = can play.
func blocked_for() -> float: return 0.0
func pass_time(_seconds: float) -> void: pass
## What this game sells, or null if nothing. Called after new_player(). See economy.gd.
func economy() -> BotcrowdEconomy: return null

# ---- only if the report and try.gd should name values to change ----
## Values of this level that its maker can change:
## [{"id": "gap", "what": "width of the gaps", "value": 120.0, "unit": "px", "min": 60.0, "max": 300.0, "step": 1.0, "easier": 1}]
## easier: 1 if a larger value makes the level easier, -1 if a smaller one does. Use the same ids on every level.
func knobs(_level: int) -> Array: return []
## Sets one of them for this run only, never in the project's files. Called before the first level, and has to last for all players.
func turn(_level: int, _id: String, _value: float) -> void: pass

# ---- only if choice.gd should find out whether a choice matters ----
## What the player chooses before or during the levels: [{"id": "hero", "what": "the hero", "options": ["knight", "archer"]}].
## Only real choices. A better sword that comes after a worse one is no choice, it is an upgrade.
func choices() -> Array: return []
## Every player takes this option from now on, in this run only. Called before the first level, and has to last for all players.
func choose(_id: String, _option: String) -> void: pass
