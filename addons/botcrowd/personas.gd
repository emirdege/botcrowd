class_name BotcrowdPersonas
extends RefCounted
## Player personalities. They are plain numbers: no AI model is called while bots play.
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

## Real-time games. Uncalibrated starting guesses, to be tuned against real players.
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
}
