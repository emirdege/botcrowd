class_name BotcrowdPersonas
extends RefCounted
## Player personalities. They are plain numbers: no AI model is called while bots play.
## Most are guesses. library/players.md in the botcrowd repository compares them with published measurements.
##   think_steps  ideas tried in the head before committing to an attempt
##   noise        how wrong the bot can be when judging whether an idea is good
##   seconds      simulated seconds spent per idea
##   patience     average number of losses on one level before the bot leaves the game
##   hint_after   losses on a level before asking for a hint
##   wait_ok      chance of coming back after running out of lives
##   combo        chance of considering an advanced (multi-target) move

const ALL := {
	"novice": {"think_steps": 14, "noise": 0.14, "seconds": 2.5, "patience": 9.0, "hint_after": 3, "wait_ok": 0.8, "combo": 0.15},
	"impatient": {"think_steps": 10, "noise": 0.09, "seconds": 1.0, "patience": 4.0, "hint_after": 2, "wait_ok": 0.35, "combo": 0.3},
	"expert": {"think_steps": 400, "noise": 0.02, "seconds": 0.5, "patience": 25.0, "hint_after": 8, "wait_ok": 0.95, "combo": 0.6},
}

## Real-time games. Starting guesses, to be tuned against real players with calibrate.gd.
##   reaction     seconds between seeing something and the hand answering
##   foresight    how much of that delay the player has learned to allow for, 0..1
##   lookahead    seconds ahead the player notices trouble coming
##   think_every  seconds between two corrections
##   error        how far the hand strays from what was intended (1 = full stick)
##   learn_floor  share of that error left after many tries on the same level
##   boldness     0 safe route and gentle, 1 always the risky, fast choice
const REALTIME := {
	"novice": {"reaction": 0.30, "foresight": 0.95, "lookahead": 0.5, "think_every": 0.15, "error": 0.28, "learn_floor": 0.6, "boldness": 0.2},
	"impatient": {"reaction": 0.22, "foresight": 0.95, "lookahead": 0.5, "think_every": 0.12, "error": 0.20, "learn_floor": 0.8, "boldness": 0.9},
	"expert": {"reaction": 0.16, "foresight": 1.0, "lookahead": 1.2, "think_every": 0.04, "error": 0.07, "learn_floor": 0.4, "boldness": 0.7},
	## Not a person: no delay, no mistakes. If even this loses, the level itself may be broken.
	"machine": {"reaction": 0.0, "foresight": 1.0, "lookahead": 1.2, "think_every": 0.03, "error": 0.0, "learn_floor": 1.0, "boldness": 0.0},
	## Not people either: novices whose hands stray two, three and five times as far. How far the adapter stays away from danger
	## is a guess of its author, and with a wide distance no real person would ever lose: all levels then look the same.
	## Hands that get worse and worse bring the difference back, whatever the distance. See curve() in advice.gd. The report
	## uses these players for that and to find levels that are far too easy, and shows them nowhere.
	"unsteady": {"reaction": 0.30, "foresight": 0.95, "lookahead": 0.5, "think_every": 0.15, "error": 0.56, "learn_floor": 0.6, "boldness": 0.2},
	"shaky": {"reaction": 0.30, "foresight": 0.95, "lookahead": 0.5, "think_every": 0.15, "error": 0.84, "learn_floor": 0.6, "boldness": 0.2},
	"clumsy": {"reaction": 0.30, "foresight": 0.95, "lookahead": 0.5, "think_every": 0.15, "error": 1.4, "learn_floor": 0.6, "boldness": 0.2},
}

## The same player with worse and worse hands.
const LOADS := ["novice", "unsteady", "shaky", "clumsy"]
const PROBES := ["unsteady", "shaky", "clumsy"]

## The numbers of one personality after the options set=error:0.1 (this value) and scale=error:1.4 (its own value times this).
static func tuned(all: Dictionary, name_: String, set_: String, scale: String) -> Dictionary:
	var p: Dictionary = all[name_].duplicate()
	for kv: String in set_.split(",", false):
		p[kv.get_slice(":", 0)] = float(kv.get_slice(":", 1))
	for kv: String in scale.split(",", false):
		p[kv.get_slice(":", 0)] *= float(kv.get_slice(":", 1))
	return p

## "" or what is wrong with these options.
static func wrong_option(all: Dictionary, options: String) -> String:
	for kv: String in options.split(",", false):
		if not all.values()[0].has(kv.get_slice(":", 0)) or not kv.get_slice(":", 1).is_valid_float() or kv.count(":") != 1:
			return "cannot use \"%s\". Write it like %s:1.2. There are: %s" % [kv, all.values()[0].keys()[0], ", ".join(all.values()[0].keys())]
	return ""
