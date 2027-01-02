extends SceneTree
## Breaks the two example journeys in known ways and looks whether journey.gd finds each one, and nothing worse.
## Then asks the term list for things that people say.
## godot --headless --path . --script res://library/journey/check.gd

const DIR := "user://journey_check"
var failed := 0
var done := 0

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var ads: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://library/journey/ads.json"))
	var shop: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://library/journey/shop.json"))
	_try("the example with ads", ads, [])
	_try("the example with a shop", shop, [])
	_try("an ad before a level", _with(ads, "ads/0/where", "before_level"), ["Google Play forbids it"])
	_try("an ad that gives nothing", _with(ads, "ads/1/gives", ""), ["has to say what it gives"])
	_try("ads in a game without ads", _with(ads, "earn", "once"), ["but there are ads"])
	_try("a shop without anything", _with(shop, "shop", []), ["nothing is sold"])
	_try("a purchase that is lost with the phone", _with(shop, "shop/0/restore", false), ["Apple requires a way to restore"])
	_try("a box without its chances", _with(shop, "shop/0/kind", "random"), ["chances have to be shown"])
	_try("a screen without a way out", _with(shop, "screens/shop/leads_to", []), ["no way out of shop"])
	_try("a screen that nothing leads to", _with(shop, "screens/home/leads_to", ["game", "peoples"]), ["nothing leads to settings"])
	_try("a way to nowhere", _with(shop, "screens/home/leads_to", ["game", "peoples", "settings", "clan"]), ["\"clan\", which is no screen"])
	_try("nothing to do in the first minutes", _with(shop, "first_minutes", [{"at": 0, "what": "A film"}]), ["for the first time?"])
	_try("a rating before the first round", _with(ads, "ask/0/round", 0), ["\"rating\" is asked before"])

	_month(ads, "", "New on day: 1 (")
	_month(_with(ads, "later", []), "nothing new for somebody who plays every day on day", "")
	_month(_with(ads, "later/0/many", 3), "on day 12 to 30", "")
	_month(_with(ads, "later/0/every", 4), "on day 6 to 8", "guest with a cup of their own 7")      # three quiet days in a row are found
	_try("something later without a day", _with(ads, "later/0/day", 0), ["needs the day it comes first"])
	_rounds()
	_find("ein Boss soll mächtig wirken", "low-angle")
	_find("पात्र पृष्ठभूमि से अलग दिखे", "rim light")
	_find("make it more professional", "?")
	_find("karakterin kenarı parlasın", "rim")
	_find("the punch has no force", "hit stop")
	_find("kamera titresin", "shake")
	_find("tatlı bir bahçe robotu", "cute")
	_find("oyunu bırakanı geri getirmek", "back")
	_find("the button feels dead", "press state")
	_find("kahramanın tüyleri yumuşak görünsün", "hair cards")
	_find("the dog's fur is one solid block", "hair cards")
	print("BOTCROWD %d of %d right" % [done - failed, done])
	quit(1 if failed else 0)

func _with(from: Dictionary, path: String, value: Variant) -> Dictionary:
	var copy := from.duplicate(true)
	var at: Variant = copy
	var parts := path.split("/")
	for i in parts.size() - 1:
		at = at[int(parts[i])] if at is Array else at[parts[i]]
	if at is Array:
		at[int(parts[-1])] = value
	else:
		at[parts[-1]] = value
	return copy

func _run(script: String, options: PackedStringArray) -> Array:
	var out: Array = []
	var code := OS.execute(OS.get_executable_path(), PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/" + script, "--"]) + options, out, true)
	return [code, "".join(PackedStringArray(out))]

## Every wanted sentence has to be a PROBLEM, and there may be no other one.
func _try(what: String, journey: Dictionary, wanted: Array) -> void:
	done += 1
	var path := DIR + "/journey.json"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(journey))
	file.close()
	var page := ProjectSettings.globalize_path(DIR).path_join("journey.html")
	DirAccess.remove_absolute(page)
	var ran := _run("journey.gd", ["file=" + ProjectSettings.globalize_path(path), "out=" + page.get_base_dir()])
	var problems := Array(ran[1].split("\n")).filter(func(line: String) -> bool: return line.contains("BOTCROWD PROBLEM"))
	var ok: bool = ran[0] == (1 if wanted else 0) and problems.size() == wanted.size() and not "SCRIPT ERROR" in ran[1] and FileAccess.file_exists(page)
	for text: String in wanted:
		ok = ok and problems.any(func(line: String) -> bool: return text in line)
	if not ok:
		failed += 1
		print("WRONG %s: wanted %s\n%s" % [what, wanted, ran[1]])

## quiet: the days that have to be named, or "" when there may be none. said: what else has to stand there.
func _month(journey: Dictionary, quiet: String, said: String) -> void:
	done += 1
	var file := FileAccess.open(DIR + "/journey.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(journey))
	file.close()
	var ran := _run("journey.gd", ["file=" + ProjectSettings.globalize_path(DIR + "/journey.json"), "out=" + ProjectSettings.globalize_path(DIR)])
	if "SCRIPT ERROR" in ran[1] or said != "" and not said in ran[1] or ("nothing new for somebody who plays every day" in ran[1]) != (quiet != "") or quiet != "" and not quiet in ran[1]:
		failed += 1
		print("WRONG a month: wanted \"%s\" and \"%s\"\n%s" % [quiet, said, ran[1]])

## Walk to the end of a line with holes: jumping over them costs strength, so not every habit gets there.
const RULES := """extends RefCounted
func begin(round, luck):
	var r = RandomNumberGenerator.new()
	r.seed = luck
	var line = []
	for i in 6 + round: line.append(r.randi() % 3 == 0)
	line[0] = false
	return {"line": line, "at": 0, "strength": 5 + round / 3, "over": 0}
func moves(_s): return [1, 2]
func play(s, m):
	s.at += m
	s.strength -= 1 if m == 1 else 2 - s.at % 2
	if s.at < s.line.size() and s.line[s.at] or s.strength < 0: s.over = -1
	elif s.at >= s.line.size() - 1: s.over = 1
func ended(s): return s.over
func worth(s): return s.at + s.strength
func habits(): return {"always one": func(_s, _m): return 1}
"""

func _rounds() -> void:
	done += 1
	var file := FileAccess.open(DIR + "/rules.gd", FileAccess.WRITE)
	file.store_string(RULES)
	file.close()
	var ran := _run("rounds.gd", ["rules=" + DIR + "/rules.gd", "rounds=5", "seeds=20", "out=" + DIR + "/rounds.json"])
	var made: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIR + "/rounds.json"))
	if ran[0] != 0 or "SCRIPT ERROR" in ran[1] or not made is Dictionary or made.size() != 5:
		failed += 1
		print("WRONG choosing levels\n", ran[1])

func _find(words: String, first: String) -> void:
	done += 1
	var ran := _run("terms.gd", ["find=" + words, "show=1"])
	if ran[0] != 0 or "SCRIPT ERROR" in ran[1] or not first in ran[1].to_lower():
		failed += 1
		print("WRONG \"%s\" does not find \"%s\"\n%s" % [words, first, ran[1]])
