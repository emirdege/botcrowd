extends SceneTree
## Checks every card in the library: parts, sources, links and models.
## godot --headless --path . --script res://library/check.gd

const Cards := preload("res://addons/botcrowd/cards.gd")
var problems := 0

func _initialize() -> void:
	var overview := FileAccess.get_file_as_string("res://library/README.md")
	var count := 0
	for genre in DirAccess.get_directories_at("res://library"):
		for question in DirAccess.get_directories_at("res://library/" + genre):
			var folder := "%s/%s" % [genre, question]
			for file in DirAccess.get_files_at("res://library/" + folder):
				if file.get_extension() == "md":
					count += 1
					_check(folder, file, overview)
	_players()
	print("BOTCROWD %d cards, %d problems" % [count, problems])
	quit(1 if problems or count == 0 else 0)

func _check(folder: String, file: String, overview: String) -> void:
	var here := folder.path_join(file)
	var path := "res://library/" + here
	var text := FileAccess.get_file_as_string(path).replace("\r", "")
	var top := Cards.front_matter(path)
	for key: String in ["title", "checked"]:
		_need(top.has(key), here, "no %s at the top" % key)
	for part: String in ["How it works", "Good for", "Watch out for", "Sources"]:
		_need("\n## %s\n" % part in text, here, "no part called " + part)
	_need("](%s)" % here in overview, here, "not listed in library/README.md")
	if top.has("model"):
		var script: GDScript = load("res://library/".path_join(folder).path_join(top.model))
		_need(script != null and script.can_instantiate(), here, "its model does not load")
	var cut := text.split("\n## Sources\n")
	if cut.size() != 2:
		return
	var number := RegEx.create_from_string("\\[(\\d+)\\](?!\\()")
	var source := RegEx.create_from_string("(?m)^(\\d+)\\. \\[.+\\]\\(https://")
	var listed := source.search_all(cut[1]).map(func(m: RegExMatch) -> String: return m.get_string(1))
	var used := number.search_all(cut[0]).map(func(m: RegExMatch) -> String: return m.get_string(1))
	for n: String in used:
		_need(n in listed, here, "source %s is used but not listed" % n)
	for n: String in listed:
		_need(n in used, here, "source %s is listed but not used" % n)
	_need(not listed.is_empty() or not top.has("example_games"), here, "names a game without a source")
	for link in RegEx.create_from_string("\\]\\((?!https?://)([^)#]+)\\)").search_all(text):
		_need(FileAccess.file_exists("res://library/".path_join(folder).path_join(link.get_string(1))), here, "broken link " + link.get_string(1))

## The page about the players has to show the numbers that are in the code, and has to say something about each of them.
func _players() -> void:
	const Personas := preload("res://addons/botcrowd/personas.gd")
	const Spender := preload("res://addons/botcrowd/spender.gd")
	var text := FileAccess.get_file_as_string("res://library/players.md")
	for all: Dictionary in [Personas.REALTIME, Personas.ALL]:
		for value: String in all.novice:
			var three := ["novice", "impatient", "expert"].map(func(who: String) -> String: return str(all[who][value]))
			var row := "| `%s` | %s |" % [value, " / ".join(three)]
			_need(row + " Related |" in text or row + " Guess |" in text, "players.md", "no line that begins with " + row)
	for value: String in Spender.ALL.free:
		var all := Spender.ALL.values().map(func(p: Dictionary) -> String: return str(p[value]))
		_need("| `%s` | %s | Guess |" % [value, " / ".join(all)] in text, "players.md", "no line with %s: %s" % [value, " / ".join(all)])
	var visits := (load("res://addons/botcrowd/journey.gd") as GDScript).get_script_constant_map()
	for who: String in visits.PLAYERS:
		var p: Dictionary = visits.PLAYERS[who]
		_need("| %s | %d | %d | %d |" % [who, p.visits, p.minutes, p.days] in text, "players.md", "no line for \"%s\" with its visits, minutes and days" % who)

func _need(ok: bool, where: String, what: String) -> void:
	if not ok:
		problems += 1
		print("%s: %s" % [where, what])
