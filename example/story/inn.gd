extends BotcrowdStoryAdapter
## A night in an inn: a small story with a key, trust and three endings, made for check.gd. fault= breaks it, hard= 1 (hidden) to 3 (plain). fault=ring: no ending any more.
## Game and adapter are one file here. In a real game the adapter calls the game.

var options_ := {}
var at := ""
var flags := {}
var trust := 0
const TEXT := ["door", "hall", "host", "host_story", "host_cold", "kitchen", "cellar", "cellar_dark", "stranger", "song", "song_low", "song_loud", "room", "window", "attic", "end_dawn", "end_flight", "end_secret"]

func _bad(kind: String, hard: int) -> bool: return options_.get("fault", "") == kind and int(options_.get("hard", "3")) == hard
func start() -> void:
	at = "door"
	flags = {}
	trust = 0
func scene() -> String: return at
func over() -> bool: return at.begins_with("end_")
func state() -> Variant: return [flags, trust]
func scenes() -> Array: return TEXT
func options() -> Array:
	var l := []
	for x: Array in _ways():
		l.append({"id": x[0], "open": x[2] if x.size() > 2 else true})
	return l

## [what is chosen, where it leads, possible now]
func _ways() -> Array:
	match at:
		"door": return [["knock", "hall"], ["go round", "kitchen"]]
		"hall": return [["talk to the host", "host", not flags.has("host")], ["sit with the stranger", "stranger", not flags.has("stranger")], ["kitchen", "kitchen", not flags.has("kitchen")], ["sing", "song", not flags.has("song") and (not _bad("same", 1) or trust > 0)], ["go to bed", "room"]]
		"host": return [["ask about the inn", "host_story"], ["ask for the price", "host_cold"]]
		"host_story", "host_cold", "song_low", "song_loud": return [["go on", "hall"]]
		"kitchen": return [["take the key", "cellar" if not _bad("unreachable", 3) else "hall"], ["leave it", "hall"]]
		"cellar": return [["light a candle", "hall"], ["feel the way", "cellar_dark"]]
		"cellar_dark":
			if _bad("stuck", 3) or _bad("stuck", 2) and flags.has("host") or _bad("stuck", 1) and trust > 1:
				return [["open the hatch", "hall", false]]
			return [["open the hatch", "hall"]]
		"stranger": return [["share the soup", "hall"], ["keep quiet", "hall"]]
		"song": return [["sing low", "hall" if _bad("same", 3) or _bad("same", 2) or _bad("same", 1) else "song_low"], ["sing loud", "hall" if _bad("same", 3) or _bad("same", 2) or _bad("same", 1) else "song_loud"]]
		"room" when options_.get("fault", "") == "ring": return [["sleep", "hall"], ["look out", "hall"]]
		"room": return [["sleep", "end_dawn"], ["look out", "window"]]
		"window": return [["climb down", "end_flight"], ["try the small door", "attic", flags.has("key") and (not _bad("unreachable", 2)) and (not _bad("unreachable", 1) or trust > 9)], ["sleep", "end_dawn"]]
		"attic": return [["read the letter", "end_secret" if trust > 0 else "end_dawn"], ["go back", "window"]]
	return []

func choose(id: String) -> bool:
	for x: Array in _ways():
		if x[0] == id and (x[2] if x.size() > 2 else true):
			if at in ["host", "stranger", "kitchen"]:
				flags[at] = true
			if id in ["ask about the inn", "share the soup"]:
				trust += 1
			if id == "take the key" and x[1] == "cellar":
				flags.key = true
			if at == "song":
				flags.song = true
				if not _bad("same", 3):
					flags.loud = id == "sing loud"      # written down. Nobody asks for it
			at = x[1]
			return true
	return false
