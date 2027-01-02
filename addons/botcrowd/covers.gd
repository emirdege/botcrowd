extends RefCounted
## What is new in the game since the good state, and do the adapters reach it? Used by again.gd.
## It reads the game's tables (JSON, CSV, tables in scripts, folders full of levels) and its functions. A table entry counts as covered when
## players really used it or passed it. When all players did exactly the same as before, nobody can have met anything new. A function counts as covered when the adapter calls it, or something the adapter calls does.
## It reads code by names, so it can be wrong in both directions. What it cannot judge it says, and never takes for fine.

const Alone := preload("alone.gd")
const DATA := ["json", "csv", "tres", "tscn", "cfg"]
const PURSE := "(?i)\\b\\w*(coin|gold|gem|cash|money|credit|pearl|token|shard|diamond|crystal|crown|reward|prize|ticket)\\w*\\b"
const CHANGES := "(?m)^\\s*[\\w.\\[\\]\"']+\\s*(\\+=|-=|\\*=|=)[^=]|\\.(append|push_back|erase|merge|insert|remove_at|clear)\\("

## {"entries": {"data/shop.json > items > lamp": {"name", "table", "size"}}, "functions": {"rules/mail.gd take": {"body", "rule"}}}
static func things() -> Dictionary:
	var out := {"entries": {}, "functions": {}, "files": {}}
	_folder("res://", out.entries, out.files)
	var code := _game_code()
	for path: String in code:
		var text: String = code[path]
		var file := path.trim_prefix("res://")
		var rest := text      # the file without its tables
		for m in RegEx.create_from_string("(?m)^(?:static )?(?:const|var) (\\w+)[^=\\n]*:?=\\s*(?=[\\[{])").search_all(text):
			_table("%s > %s" % [file, m.get_string(1)], _literal(text, m.get_end()), out.entries)
			for part: String in _parts(text, m.get_end()):
				rest = rest.replace(part, "")
		out.files[file] = RegEx.create_from_string("[\\s,]+").sub(rest, "", true).sha1_text()
		var node := RegEx.create_from_string("(?m)^extends\\s+(?!RefCounted|Resource|Object|\")\\w+").search(text) != null
		for f: Dictionary in _functions(text):
			out.functions["%s %s" % [file, f.name]] = {"body": _plain(f.body), "rule": not node, "changes": RegEx.create_from_string(CHANGES).search(f.body) != null,
				"money": _money(f.body), "lines": _lines(f.body)}
			for arm: Array in _arms(f.body):
				var at := "%s %s() match %s" % [file, f.name, arm[0]]
				out.entries["%s > %s" % [at, arm[1]]] = {"name": arm[1], "table": at, "size": 0, "at": -1, "v": ""}
	return out

## Everything new that no player met. played: what goals.gd and run.gd did, see met(). [{"what", "why"}]
static func missing(now: Dictionary, was: Dictionary, played: Dictionary, adapters: Array) -> Array:
	var out := []
	var grown := {}      # a table with several new entries is told once
	var gone := {}       # what stands somewhere else now is not new
	for key: String in was.entries:
		if not now.entries.has(key):
			gone[was.entries[key].name] = true
	var alone := _only_more(now, was)
	var reached := _reached(adapters)
	var read := {}       # new tables in scripts that a function reads which the adapter reaches
	if not played.get("same", false):
		for text: String in _game_code().values():
			for f: Dictionary in _functions(text):
				if reached.has(f.name):
					for m in RegEx.create_from_string("\\b[A-Z_]\\w+\\b").search_all(f.body):
						read[m.get_string()] = true
	for key: String in now.entries:
		if was.entries.has(key) or gone.has(now.entries[key].name):
			continue
		var e: Dictionary = now.entries[key]
		var old := _size(was.entries, e.table)
		# A single number or a line of a match may be anything. It is a thing of the game when players used others of its kind.
		if e.size == 0 and not now.entries.values().any(func(x: Dictionary) -> bool: return x.table == e.table and played.get("used", {}).has(_word(x.name))):
			continue
		if old == 0 and ".gd > " in e.table and read.has(e.table.get_slice(" > ", 1)):
			continue
		var why := _unmet(e, old, played, alone)
		if why != "":
			grown.get_or_add([e.table, why], []).append(e.name)
	for k: Array in grown:
		out.append({"what": "%s in %s" % [", ".join(grown[k].slice(0, 8)) + (" and %d more" % (grown[k].size() - 8) if grown[k].size() > 8 else ""), k[0]], "why": k[1], "table": k[0], "names": grown[k]})
	var bodies := {}
	for key: String in was.functions:
		bodies[was.functions[key].body] = true
	var left := {}      # lines of functions that are not there any more like this
	for key: String in was.functions:
		if not now.functions.has(key) or now.functions[key].body != was.functions[key].body:
			for l: Variant in was.functions[key].get("lines", []):
				left[str(l)] = true
	for key: String in now.functions:
		var f: Dictionary = now.functions[key]
		var before: Dictionary = was.functions.get(key, {})
		var name_ := key.get_slice(" ", 1)
		if bodies.has(f.body) or not f.changes or reached.has(name_):      # the same under another name or in another file is not new
			continue
		if before.is_empty() and f.lines.filter(func(l: String) -> bool: return left.has(l)).size() >= 0.8 * f.lines.size():      # split off
			continue
		if before.is_empty() and (f.rule or f.money) or not before.is_empty() and f.money and not before.money:
			out.append({"what": "%s() in %s" % [name_, key.get_slice(" ", 0)], "why": "no adapter calls it" if adapters else "there is no adapter that could call it", "function": key})
	return out

## The list for the next time: what was not covered stays new until it is, also after accept=yes.
static func without(now: Dictionary, not_covered: Array) -> Dictionary:
	var out := now.duplicate(true)
	for x: Dictionary in not_covered:
		if x.has("function"):
			out.functions.erase(x.function)
		else:
			for key: String in now.entries:
				if now.entries[key].table == x.table and now.entries[key].name in x.names:
					out.entries.erase(key)
	return out

## Is the rest of the game the same, and the only difference that tables have more in them?
static func _only_more(now: Dictionary, was: Dictionary) -> bool:
	if not was.has("files") or was.files != now.files or was.functions.size() != now.functions.size():
		return false
	return was.entries.keys().all(func(k: String) -> bool: return now.entries.has(k) and now.entries[k].get("v", "") == was.entries[k].get("v", ""))

static func _unmet(e: Dictionary, old: int, played: Dictionary, alone: bool) -> String:
	if played.is_empty():
		return "no test plays levels or the economy, so nothing can be said about it"
	var words: Dictionary = played.get("used", {})
	if words.has(_word(e.name)):
		return ""
	if played.get("offered", {}).has(_word(e.name)):
		return "the adapter offers it, but no player used it"
	# Levels: the table was as long as the way through the game, and the way has grown with it.
	var level := false
	for tool: String in played.get("ways", {}):
		var way: Dictionary = played.ways[tool]
		if old > 0 and way.was == old:
			level = true
			if way.now < e.size:
				return "%s still knows only %d levels" % [tool, way.now]
			if way.far < e.size:
				return "no player of %s came that far" % tool
	if level:
		return ""
	# "quest:14": the adapter counts through the table, and its numbers have grown with it.
	for group: String in played.get("counted", {}):
		var c: Array = played.counted[group]
		if e.at >= 0 and c[0] and c[0].max() < old and (c[1].has(e.at) or old > 0 and c[1].has(e.at + 1) and c[0].max() == old):
			return ""
	if played.get("same", false):
		return "every player did exactly the same as before, so nobody met it"
	return "" if alone else "no action of an adapter has this name"

## What the tests did. good and now: their folders. tests: the lines of the list.
static func met(tests: Array, now: String, good: String) -> Dictionary:
	var out := {"used": {}, "offered": {}, "ways": {}, "counted": {}, "same": false}
	var same := []
	var any := false
	for i in tests.size():
		var tool: String = tests[i].get_slice(" ", 0)
		var a := now.path_join(str(i))
		var b := good.path_join(str(i))
		if tool == "goals.gd":
			var x: Variant = _json(a.path_join("goals.json"))
			var y: Variant = _json(b.path_join("goals.json"))
			if x is Dictionary and y is Dictionary:
				any = true
				for id: String in x.get("tried", []):
					_words(id, out.used)
				for id: String in x.get("offered", []):
					_words(id, out.offered)
				for id: Variant in x.order.slice(0, int(x.far)):
					if not str(id).is_valid_int() or not str(id) in y.order.map(func(z: Variant) -> String: return str(z)):
						_words(str(id), out.used)
				for which in 2:
					for id: String in [y, x][which].get("tried", []):
						var n := id.get_slice(":", id.get_slice_count(":") - 1)
						if ":" in id and n.is_valid_int():
							out.counted.get_or_add(id.trim_suffix(":" + n), [[], []])[which].append(int(n))
				same.append(x.get("played", "") != "" and x.get("played", "") == y.get("played", ""))
				out.ways[tool] = {"was": y.order.size(), "now": x.order.size(), "far": int(x.far)}
		elif tool == "run.gd":
			any = true
			var way: Dictionary = out.ways.get_or_add(tool, {"was": 0, "now": 0, "far": 0})      # several lines may share the levels
			var n := _levels(a)
			way.was = maxi(way.was, _levels(b))
			way.now = maxi(way.now, n)
			way.far = maxi(way.far, n)
	out.same = not same.is_empty() and same.all(func(s: bool) -> bool: return s)
	return out if any else {}

static func _levels(folder: String) -> int:
	var most := 0
	for r: Dictionary in preload("report.gd")._read(folder):
		most = maxi(most, int(r.get("level", -1)) + 1)
	return most

static func _json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null

static func _word(text: Variant) -> String:
	return str(text).to_lower().strip_edges()

static func _words(id: String, to: Dictionary) -> void:
	to[_word(id)] = true
	for part in id.split(":"):
		if not part.is_valid_int():      # "chest:2" says nothing about the second line of another table
			to[_word(part)] = true
	if ":" in id and not id.get_slice(":", 1).is_valid_int():
		to[_word(id.get_slice(":", 1))] = true
	elif "_" in id:      # buy_lamp
		to[_word(id.substr(id.find("_") + 1))] = true

static func _size(entries: Dictionary, table: String) -> int:
	return entries.values().filter(func(e: Dictionary) -> bool: return e.table == table).size()

# ---- tables ----

static func _folder(path: String, out: Dictionary, files: Dictionary) -> void:
	var same := {}
	for file in DirAccess.get_files_at(path):
		var kind := file.get_extension()
		if not kind in DATA or file.begins_with("botcrowd_"):
			continue
		same.get_or_add(kind, []).append(file)
		var full := path.path_join(file)
		var short := full.trim_prefix("res://")
		if kind == "json":
			_table(short, _json(full), out)
		elif kind in ["tres", "tscn"]:
			files[short] = FileAccess.get_sha256(full)
		elif kind == "csv":
			var rows := Array(FileAccess.get_file_as_string(full).split("\n", false)).slice(1).map(func(l: String) -> Dictionary: return {"id": l.get_slice(",", 0)})
			_table(short, rows, out)
	for kind: String in same:
		if same[kind].size() >= 3 and kind != "cfg":      # levels/1.tres, levels/2.tres, ...
			for file: String in same[kind]:
				out["%s/*.%s > %s" % [path.trim_prefix("res://"), kind, file]] = {"name": file.get_basename(), "table": "%s/*.%s" % [path.trim_prefix("res://"), kind], "size": same[kind].size(), "at": same[kind].find(file), "v": ""}
	for sub in DirAccess.get_directories_at(path):
		var there := path.path_join(sub)
		if not sub.begins_with(".") and not there in ["res://addons", "res://botcrowd_out", "res://botcrowd_saves"] and not FileAccess.file_exists(there.path_join(".gdignore")):
			_folder(there, out, files)

## Entries that hold something: an object or a list. Single numbers count under a new name too. Texts alone are no content to play.
static func _table(at: String, value: Variant, out: Dictionary, deep := 0) -> void:
	if deep > 2:
		return
	if value is Array:
		var i := 0
		for x: Variant in value:
			i += 1
			if x is Dictionary and not _only_text(x) or x is Array and not x.is_empty():
				var name_ := str(i)
				if x is Dictionary:
					for k: String in ["id", "key", "name", "title"]:
						if x.has(k):
							name_ = str(int(x[k]) if x[k] is float else x[k])
							break
				out["%s > %s" % [at, name_]] = {"name": name_, "table": at, "size": value.size(), "at": i - 1, "v": _value(x)}
	elif value is Dictionary:
		var things_: Array = value.keys().filter(func(k: Variant) -> bool: return value[k] is Dictionary or value[k] is Array)
		for k: Variant in value:
			var x: Variant = value[k]
			if x is Array or x is Dictionary and deep == 0 and things_.size() < 3:
				_table("%s > %s" % [at, k], x, out, deep + 1)
			elif x is Dictionary and not _only_text(x):
				out["%s > %s" % [at, k]] = {"name": str(k), "table": at, "size": things_.size(), "at": value.keys().find(k), "v": _value(x)}
			elif x is float or x is int:
				out["%s > %s" % [at, k]] = {"name": str(k), "table": at, "size": 0, "at": -1, "v": str(x)}

static func _only_text(x: Dictionary) -> bool:
	return x.values().all(func(v: Variant) -> bool: return v is String) and not x.has("_t")

static func _value(x: Variant) -> String:
	return x._t if x is Dictionary and x.has("_t") else JSON.stringify(x).sha1_text()

## A table in a script, without running it: names and how many, no values. [..] or {..} that begins at `from`.
static func _literal(text: String, from: int) -> Variant:
	var parts := _parts(text, from)
	if text[from] == "[":
		return parts.map(func(p: String) -> Variant:
			var id := RegEx.create_from_string("[\"']?(?:id|key|name|title)[\"']?\\s*[:=]\\s*[\"']([^\"']+)[\"']").search(p)
			if not (p[0] in ["[", "{"] or "(" in p) or p.begins_with("{") and RegEx.create_from_string("\\d|\\btrue\\b|\\[").search(RegEx.create_from_string("\"[^\"]*\"|'[^']*'").sub(p, "", true)) == null:
				return p      # a word, or nothing but texts
			return {"id": id.get_string(1), "_t": p.sha1_text()} if id else {"_t": p.sha1_text()})
	var out := {}
	for p: String in parts:
		var key := RegEx.create_from_string("^[\"']?([\\w. -]+)[\"']?\\s*[:=]\\s*").search(p)
		if key:
			var rest := p.substr(key.get_end())
			out[key.get_string(1)] = _literal(rest, 0) if rest.begins_with("[[") or rest.begins_with("[{") else {"_t": rest.sha1_text()} if rest[0] in ["[", "{"] else float(rest) if rest.is_valid_float() else rest
	return out

static func _parts(text: String, from: int) -> Array:
	var out := []
	var deep := 0
	var quote := ""
	var start := from + 1
	var i := from
	while i < text.length():
		var c := text[i]
		if quote != "":
			if c == "\\":
				i += 1
			elif c == quote:
				quote = ""
		elif c == "#":
			var end := text.find("\n", i)
			end = end if end >= 0 else text.length()
			text = text.substr(0, i) + text.substr(end)
			continue
		elif c in ["\"", "'"]:
			quote = c
		elif c in ["[", "{", "("]:
			deep += 1
		elif c in ["]", "}", ")"]:
			deep -= 1
		if quote == "" and (deep == 0 or deep == 1 and c == ","):
			var part := text.substr(start, i - start).strip_edges()
			if part != "":
				out.append(part)
			start = i + 1
			if deep == 0:
				return out
		i += 1
	return out

# ---- functions ----

static func _game_code() -> Dictionary:
	var code := Alone.code()
	for path: String in code.keys():
		if path.get_file().begins_with("botcrowd_") or path.get_extension() != "gd":
			code.erase(path)
	return code

static func _functions(text: String) -> Array:
	var out := []
	var now := {}
	for line in text.replace("\r", "").split("\n"):
		var m := RegEx.create_from_string("^(?:static )?func (\\w+)").search(line.strip_edges(false, true).lstrip("\t"))
		if m:
			now = {"name": m.get_string(1), "body": line.get_slice("->", 1) if line.strip_edges().ends_with(":") == false else ""}
			out.append(now)
		elif line != "" and not line[0] in ["\t", " ", "#"]:
			now = {}
		elif now:
			now.body += line.get_slice(" #", 0) + "\n"
	return out

## "lamp": in a match is where many games keep their products. [[what is matched, name], ...]
static func _arms(body: String) -> Array:
	var out := []
	var open := []      # [indent, what is matched]
	for line in body.split("\n"):
		var text := line.strip_edges()
		if text == "":
			continue
		var deep := line.length() - line.lstrip("\t ").length()
		while open and deep <= open[-1][0]:
			open.pop_back()
		if open and open[-1].size() == 2:
			open[-1].append(deep)      # how far the lines of this match stand in
		if open and deep == open[-1][2] and text[0] in ["\"", "'"]:
			for m in RegEx.create_from_string("[\"']([^\"']+)[\"']").search_all(text.get_slice(":", 0)):
				out.append([open[-1][1], m.get_string(1)])
		if text.begins_with("match ") and text.ends_with(":"):
			open.append([deep, text.trim_prefix("match ").trim_suffix(":")])
	return out

## Without numbers and spaces: another price is no new rule.
static func _plain(body: String) -> String:
	return RegEx.create_from_string("\\b\\d[\\d._]*\\b").sub(body.replace("\t", "").replace(" ", ""), "0", true).sha1_text()

static func _lines(body: String) -> Array:
	var out := []
	for line in body.split("\n"):
		if line.strip_edges() != "":
			out.append(_plain(line).left(10))
	return out

static func _money(body: String) -> bool:
	for line in body.split("\n"):
		if RegEx.create_from_string(PURSE).search(line) and RegEx.create_from_string("\\+=|-=|\\b(earn|give|add|grant|pay|spend|award|receive)\\w*\\(").search(line):
			return true
	return false

## The names of all functions that the adapters call, and what those call. By name only: two functions with one name are one.
static func _reached(adapters: Array) -> Dictionary:
	var calls := {}
	for text: String in _game_code().values():
		for f: Dictionary in _functions(text):
			calls.get_or_add(f.name, {}).merge(_called(f.body))
	var out := {}
	var todo := []
	for path: String in adapters:
		todo.append_array(_called(_with_parts(path, {})).keys())
	todo.append("_init")
	while todo:
		var n: String = todo.pop_back()
		if not out.has(n) and calls.has(n):
			out[n] = true
			todo.append_array(calls[n].keys())
	return out

## The adapter and the files of its own that it loads.
static func _with_parts(path: String, seen: Dictionary) -> String:
	if seen.has(path) or not FileAccess.file_exists(path):
		return ""
	seen[path] = true
	var text := FileAccess.get_file_as_string(path)
	for m in RegEx.create_from_string("[\"'](res://[^\"']*botcrowd_[^\"']*\\.gd)[\"']").search_all(text):
		text += "\n" + _with_parts(m.get_string(1), seen)
	return text

static func _called(body: String) -> Dictionary:
	var out := {}
	for line in body.split("\n"):
		if ".connect(" in line:      # a button: nobody presses it here
			continue
		for m in RegEx.create_from_string("\\b(\\w+)\\s*\\(|\\.(\\w+)\\b").search_all(line.get_slice(" #", 0)):
			out[m.get_string(1) if m.get_string(1) != "" else m.get_string(2)] = true
	return out
