extends RefCounted
## The pages for people in other languages. A language is one file, words/tr.json: the English sentence as the tools write it, and the
## same sentence in that language. Another language needs no code: copy tr.json, translate it, and name it like the language.
## Placeholders are those of GDScript (%s, %d, %.1f, %% for a percent sign). In the translation they are {1}, {2} ... in any order.
## "de" takes words/de.json, and res://my_words.json a file of your own. A sentence that is not in the file stays English.

static var missed := {}      # what was asked for and is not in the file. example/words_check.gd wants it empty
static var _known := {}      # language -> [words, patterns, what was translated already]

## {"English": "..."} of a language, empty for English and for languages without a file.
static func of(lang: String) -> Dictionary:
	var file := lang if lang.ends_with(".json") else "res://addons/botcrowd/words/%s.json" % lang.validate_filename()
	if lang in ["", "en"] or not FileAccess.file_exists(file):
		return {}
	var all: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	return all if all is Dictionary else {}

static func exists(lang: String) -> bool:
	return lang in ["", "en"] or not of(lang).is_empty()

## One text, which may be several sentences or a list.
static func say(text: String, words: Dictionary) -> String:
	if words.is_empty() or text.strip_edges() == "":
		return text
	var id := words.hash()
	if not _known.has(id):
		_known[id] = [_patterns(words), {}]
	var done: Dictionary = _known[id][1]
	if not done.has(text):
		var got: Variant = _say(text.strip_edges(), words, _known[id][0])
		if got == null and RegEx.create_from_string("\\p{L}{2}").search(text) != null:
			missed[text.strip_edges()] = true
		done[text] = text if got == null else text.left(text.length() - text.lstrip(" \n").length()) + str(got) + text.right(text.length() - text.rstrip(" \n").length())
	return done[text]

## All texts of a finished page, with the labels of its pictures. What stands in a tag with translate=no belongs to the game.
static func page(html: String, words: Dictionary, lang: String) -> String:
	if words.is_empty():
		return html
	var out := PackedStringArray()
	var keep := false
	var labels := RegEx.create_from_string("(title|aria-label)='([^']*)'")
	for part in RegEx.create_from_string("(?s)<(style|script)\\b.*?</\\1>|<[^>]*>|[^<]+").search_all(html):
		var piece := part.get_string()
		if not piece.begins_with("<"):
			out.append(piece if keep else say(piece.xml_unescape(), words).xml_escape())
			continue
		keep = "translate=no" in piece
		for label in labels.search_all(piece):
			piece = piece.replace(label.get_string(), "%s='%s'" % [label.get_string(1), say(label.get_string(2).xml_unescape(), words).xml_escape(true)])
		out.append(piece)
	return "".join(out).replace("<html lang=en>", "<html lang='%s'>" % lang.get_file().get_basename().xml_escape(true))

## [pattern, translation, how much of it is fixed text], the longest first: it says most about what is meant.
static func _patterns(words: Dictionary) -> Array:
	var all := []
	var holes := RegEx.create_from_string("%%|%s|%d|%\\+?\\.\\df")
	for key: String in words:
		var text := ""
		var from := 0
		var fixed := 0
		for hole in holes.search_all(key):
			text += _plain(key.substr(from, hole.get_start() - from))
			fixed += hole.get_start() - from
			text += {"%%": "%", "%s": "((?:(?!\\. ).)+?)", "%d": "(-?\\d+)"}.get(hole.get_string(), "([-+]?\\d+(?:\\.\\d+)?)")
			from = hole.get_end()
		text += _plain(key.substr(from))
		fixed += key.length() - from
		if fixed < 2 or text.is_empty():
			continue
		# A sentence may begin with the first letter large or small, whatever stood before it.
		if key[0].to_lower() != key[0].to_upper():
			text = "[%s%s]%s" % [key[0].to_lower(), key[0].to_upper(), text.substr(1)]
		all.append([RegEx.create_from_string("^%s(?=$|, |; %s)" % [text, "" if key.ends_with("%s") else "| "]), words[key], fixed, key])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2])
	return all

static func _plain(text: String) -> String:
	return RegEx.create_from_string("([\\\\.^$|?*+()\\[\\]{}])").sub(text, "\\$1", true)

## null: some of it is not in the file.
static func _say(text: String, words: Dictionary, patterns: Array, deep := 0) -> Variant:
	var out := ""
	var rest := text
	while rest != "":
		if words.has(rest) and not "%" in rest:
			return out + str(words[rest])
		var hit: RegExMatch = null
		var to := ""
		for whole: bool in [true, false]:
			for p: Array in patterns:
				var m: RegExMatch = p[0].search(rest)
				if m != null and (not whole or m.get_end() == rest.length()):
					hit = m
					to = p[1]
					if rest[0] != p[3][0] and rest[0].to_lower() == p[3][0].to_lower():
						to = (_upper(to[0], words) if rest[0] != rest[0].to_lower() else to[0].to_lower()) + to.substr(1)
					break
			if hit:
				break
		if hit == null:
			if rest[-1] in [",", ".", ":"] and rest.length() > 1 and out == "":      # the end of a list that has pictures between its words
				var bare: Variant = _say(rest.left(-1), words, patterns, deep)
				return null if bare == null else str(bare) + rest[-1]
			return null
		var values := {}
		for i in range(1, hit.get_group_count() + 1):
			var value := hit.get_string(i)
			var inner: Variant = _say(value, words, patterns, deep + 1) if deep < 4 and not value.is_valid_float() else null
			values[str(i)] = value if inner == null else inner
		var done := to.format(values)
		out += _upper(done[0], words) + done.substr(1) if out.ends_with(". ") and done else done
		rest = rest.substr(hit.get_end())
		for between: String in [", ", "; ", " "]:
			if rest.begins_with(between):
				out += between
				rest = rest.substr(between.length())
				break
	return out

## Turkish writes a large i with a dot, so a file may say what a large i is.
static func _upper(letter: String, words: Dictionary) -> String:
	return str(words.get("upper i", "I")) if letter == "i" else letter.to_upper()
