extends SceneTree
## The pages for people open in other languages, and no sentence is forgotten: reports of real runs and every sentence that the
## brief checks can say are put into each language of addons/botcrowd/words. What a file does not have is a mistake here.
## godot --headless --path . --script res://example/words_check.gd

const Alone := preload("res://addons/botcrowd/alone.gd")
const Words := preload("res://addons/botcrowd/words.gd")
const Report := preload("res://addons/botcrowd/report.gd")
var bad := 0
var tried := 0

func _initialize() -> void:
	var out: String = Alone.folder("res://botcrowd_out/words")
	_engine()
	var runs := {}
	for run: Array in [["fine", ["adapter=res://example/exam/adapter.gd", "exam=1000"]], ["jump", ["adapter=res://example/exam/adapter.gd", "exam=1000", "fault=jump", "severity=3", "place=4"]],
			["easy", ["adapter=res://example/exam/adapter.gd", "exam=1001", "fault=too_easy", "severity=3", "place=4"]], ["impossible", ["adapter=res://example/exam/adapter.gd", "exam=1002", "fault=impossible", "severity=3", "place=4"]],
			["paying", ["adapter=res://example/exam/adapter.gd", "exam=1003", "fault=pay_wall", "severity=3", "place=4", "shop=closed", "mode=journey"]], ["ladder", ["adapter=res://example/ladder_adapter.gd"]]]:
		runs[run[0]] = [run[1], out.path_join(run[0])]
	var pids := []
	for id: String in runs:
		pids.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/run.gd", "--", "import=no", "n=4", "workers=1", "lang=tr", "out=" + runs[id][1]] + runs[id][0]))
	while pids.any(func(p: int) -> bool: return OS.is_process_running(p)):
		OS.delay_msec(50)
	for file in DirAccess.get_files_at("res://addons/botcrowd/words"):
		var lang := file.get_basename()
		var words := Words.of(lang)
		_is("%s can be read" % file, words.size() > 100)
		Words.missed = {}
		for id: String in runs:
			var text := FileAccess.get_file_as_string(runs[id][1].path_join("summary.md"))
			_is("the run %s has results" % id, "# Botcrowd summary" in text)
			Report.write(runs[id][1], {"minutes": 0.5, "workers": 1, "mode": "journey" if id == "paying" else "sweep", "late": false, "unfinished": 1 if id == "jump" else 0, "lang": lang,
				"before": runs.fine[1] if id == "easy" else "", "adapter": "res://botcrowd_adapter.gd"})
			var page := FileAccess.get_file_as_string(runs[id][1].path_join("report.html"))
			_is("%s: the page of %s says its language" % [lang, id], "<html lang='%s'>" % lang in page)
			_is("%s: the texts for Claude stay English" % id, "## Worth a look" in FileAccess.get_file_as_string(runs[id][1].path_join("summary.md")))
		_is("%s: nothing in a report is forgotten: %s" % [lang, Words.missed.keys().slice(0, 40)], Words.missed.is_empty())
		Words.missed = {}
		var said := _brief_sentences()
		_is("the sentences of the brief checks were read: %d" % said.size(), said.size() > 70)
		for one: String in said:
			Words.say(one, words)
		_is("%s: nothing on a brief page is forgotten: %s" % [lang, Words.missed.keys()], Words.missed.is_empty())
	_third(out, runs.fine[1])
	print("BOTCROWD %d checks, %d wrong" % [tried, bad])
	quit(1 if bad else 0)

func _engine() -> void:
	var w := {"%d of %d players": "von {2} Leuten {1}", "Level %d": "Stufe {1}", "%s: a jump.": "{1}: ein Sprung.", "novice": "Anfang", "expert": "Profi", "(%s).": "({1}).", "only %d%% now": "nur noch {1} %"}
	for test: Array in [["3 of 24 players", "von 24 Leuten 3"], ["Level 4: a jump. 3 of 24 players (novice, expert).", "Stufe 4: ein Sprung. von 24 Leuten 3 (Anfang, Profi)."], ["Only 49% now", "Nur noch 49 %"], ["Something else", "Something else"], ["Level 4: a jump. novice", "Stufe 4: ein Sprung. Anfang"], [" Level 2 ", " Stufe 2 "]]:
		_is("%s: %s" % [test[0], Words.say(test[0], w)], Words.say(test[0], w) == test[1])
	_is("tags, styles and names stay", Words.page("<style>novice</style><b title='Level 1'>novice</b><i translate=no>novice</i>", w, "de") == "<style>novice</style><b title='Stufe 1'>Anfang</b><i translate=no>novice</i>")
	_is("no file, no language", not Words.exists("xx") and Words.exists("en") and Words.exists("tr"))

## A language of one's own, without touching the addon: here only one word is different.
func _third(out: String, run: String) -> void:
	var file := out.path_join("eo.json")
	var f := FileAccess.open(file, FileAccess.WRITE)
	f.store_string(JSON.stringify({"Botcrowd report": "Raporto de Botcrowd"}))
	f.close()
	Report.write(run, {"minutes": 0.5, "workers": 1, "mode": "sweep", "late": false, "unfinished": 0, "lang": file, "before": "", "adapter": ""})
	var page := FileAccess.get_file_as_string(run.path_join("report.html"))
	_is("a third language is one file", "<h1>Raporto de Botcrowd</h1>" in page and "<html lang='eo'>" in page and "Worth a look" in page)

## Every sentence in the source that ends up on a brief page, with something in its gaps.
func _brief_sentences() -> Array:
	var all := []
	for file: String in ["briefs.gd", "brief_files.gd"]:
		for line in FileAccess.get_file_as_string("res://addons/botcrowd/" + file).split("\n"):
			var found := RegEx.create_from_string("(?:note\\(item, \"(?:problem|note)\", |_bad\\(item, |_note\\(item, |general\\.append\\(\\[\"(?:problem|note)\", )\"((?:[^\"\\\\]|\\\\.)*)\"").search(line)
			if found:
				all.append_array(_filled(found.get_string(1).c_unescape()))
	return all

## Where a gap takes a piece of a sentence, all pieces are tried.
const PIECES := {"so it would %s": ["float", "sink into the ground"], "the steps look %s": ["tiny and hurried", "like giant leaps"], "the brief says %.2f%s": ["", ". Centimetres instead of metres?", ". Metres were divided by 100?", ". Inches?"],
	"They would slide. %s": ["Change the stride, or play it 0.25 times as fast", "The stride is far too short"], "%.2f %s %s": ["high", "wide", "high (y)", "wide (x)", "deep (z)"], "%d %s, the brief allows": ["triangles", "materials", "bones", "px in the largest texture"]}

static func _filled(text: String) -> Array:
	var all := [text + ("run" if text.ends_with(" ") else "")]
	for where: String in PIECES:
		var at := where.rfind("%s")
		for one: String in all.duplicate():
			if where in one:
				all.erase(one)
				for piece: String in PIECES[where]:
					all.append(one.replace(where, where.left(at) + piece + where.substr(at + 2)))
	return all.map(func(one: String) -> String:
		for gap: Array in [["%%", "%"], ["%.0f", "3"], ["%.1f", "2.5"], ["%.2f", "0.25"], ["%d", "12"], ["%s", "run"]]:
			one = one.replace(gap[0], gap[1])
		return one)

func _is(what: String, ok: bool) -> void:
	tried += 1
	if not ok:
		bad += 1
		print("BOTCROWD PROBLEM not true: ", what)
