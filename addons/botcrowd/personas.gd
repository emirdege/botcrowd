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
##   care         how many times the distance from danger that the author of the adapter chose. 1 for everybody but the climbers below
const REALTIME := {
	"novice": {"reaction": 0.30, "foresight": 0.95, "lookahead": 0.5, "think_every": 0.15, "error": 0.28, "learn_floor": 0.6, "boldness": 0.2, "care": 1.0},
	"impatient": {"reaction": 0.22, "foresight": 0.95, "lookahead": 0.5, "think_every": 0.12, "error": 0.20, "learn_floor": 0.8, "boldness": 0.9, "care": 1.0},
	"expert": {"reaction": 0.16, "foresight": 1.0, "lookahead": 1.2, "think_every": 0.04, "error": 0.07, "learn_floor": 0.4, "boldness": 0.7, "care": 1.0},
	## Not a person: no delay, no mistakes. If even this loses, the level itself may be broken.
	"machine": {"reaction": 0.0, "foresight": 1.0, "lookahead": 1.2, "think_every": 0.03, "error": 0.0, "learn_floor": 1.0, "boldness": 0.0, "care": 1.0},
	## Not a person either: a novice whose hand strays three times as far. On easy levels nobody else ever loses, and then
	## nothing tells an easy level from a far too easy one. The report uses these players for that and shows them nowhere.
	"shaky": {"reaction": 0.30, "foresight": 0.95, "lookahead": 0.5, "think_every": 0.15, "error": 0.84, "learn_floor": 0.6, "boldness": 0.2, "care": 1.0},
}

## Climbers. They are not people but a measuring tool (an adaptive staircase, as used for eyesight and hearing): after every win
## their hands get worse, after every loss better, until they lose about half of the time. How bad the hands may be is how
## forgiving the level is. The distance from danger in an adapter is a guess of its author, and it can hide a hard level. So a climber
## that loses tries the same load again with other distances, and one that works is enough. A distance that lost twice where another one
## won is left out, to save time. The rest of the report never mentions them.
##   from   the value of "what" at the start of the ladder. Each octave doubles it
const CLIMBERS := {
	"hands": {"what": "error", "from": 0.01, "octaves": 8.0},
	"timing": {"what": "think_every", "from": 1.0 / 60.0, "octaves": 6.5},      # rarely decides anew
	"reaction": {"what": "reaction", "from": 1.0 / 60.0, "octaves": 6.5, "people": 5},      # sees everything late: how long a warning lasts
}
const CARES := [1.0, 5.0, 0.2, 25.0]
const CLIMBS := 10      # rounds of each climber on each level
## run.gd saves time: a first round of few climbers with fewer rounds, then others where those saw a difference. They start near what
## was measured, with a smaller step, and they alone decide.
const FIRST_CLIMBS := 7
const MORE_CLIMBS := 8
const STEP := 0.5         # octaves, the smallest step of a climber

## Where climber i of n starts, beside the octave they all aim at. Late eyes have no luck in them: from the same start every climber gives
## the same answer, rounded to the same step. Two levels then differ by most of a step for nothing, and five equal answers look certain.
## So the starts are spread evenly over one step, the same way on every level, and the rounding cancels out.
static func spread(i: int, n: int) -> float:
	return STEP * ((i + 0.5) / n - 0.5)

static func climber(kind: String, octave: float, care: float) -> Dictionary:
	var p := {"reaction": 0.1, "foresight": 1.0, "lookahead": 0.0, "think_every": 0.05, "error": 0.0, "learn_floor": 1.0, "boldness": 0.2, "care": care}
	p[CLIMBERS[kind].what] = CLIMBERS[kind].from * pow(2.0, octave)
	return p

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
