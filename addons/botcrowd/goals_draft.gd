extends SceneTree
## Reads the code of a game and writes the first version of the adapter for goals.gd: where the money is, every function that changes
## it, what these functions can be called with, and the lines that prove it. Plays nothing and changes nothing in the game.
## godot --headless --path GAME --script res://addons/botcrowd/goals_draft.gd
##   to=res://botcrowd_goals.gd   where to write (never over a file that exists)     money=coins,gems   if the names were not recognised
##   from=res://economy/   read only this folder
##   check=res://botcrowd_goals.gd   instead: tries every action of a finished adapter once and says what is wrong, in seconds
## What only a person or the texts of the game can say is marked with ASK in the draft.

const Alone := preload("alone.gd")
const MONEY := ["coin", "coins", "gold", "gem", "gems", "cash", "money", "credits", "dust", "pearl", "pearls", "shells", "tokens", "shards", "diamonds", "rubies", "crystals", "wallet", "silver", "bucks", "scrap", "tickets", "stardust", "balance", "funds", "purse", "currency", "marks", "copper", "essence", "souls", "bolts", "notes", "chips"]
const VERBS := {"sell": ["sell", "exchange", "trade", "swap", "return", "refund", "salvage", "recycle", "convert"], "ad": ["ad", "ads", "video", "double", "sponsor"], "skip": ["skip"], "claim": ["claim", "collect", "reward", "gift", "chest", "daily", "bonus", "bounty", "redeem", "receive"],
	"buy": ["buy", "purchase", "hire", "upgrade", "forge", "unlock", "acquire", "craft", "order", "rent", "pay", "fit", "build", "make", "refill"], "play": ["play", "start", "begin", "sail", "finish", "win", "settle", "complete", "launch", "level", "round", "end"]}
var o := {"to": "res://botcrowd_goals.gd", "money": "", "check": "", "worker": "", "from": "res://"}
var files := {}      # path -> {"text", "lines", "funcs": {name: {...}}, "vars": {name: first value}, "alias": {name: path}, "consts": {}, "node": bool}
var money := {}      # name -> how it was recognised
var purses := {}     # the names of what holds money: data in data.gold += 5
var places := []     # {"file", "func", "line", "text", "sign", "name"}

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2:
			o[kv[0]] = kv[1]
	if o.check != "":
		if o.worker != "yes":
			quit(_start_check())
		return
	_read()
	_find_money()
	if money.is_empty():
		print("BOTCROWD found no money in the code. If there is some, name it: money=coins,gems. If there is none, goals.gd has nothing to test here.")
		quit(1)
		return
	_find_places()
	for n: String in money.keys():      # only a counter with such a name
		if o.money == "" and not places.any(func(p: Dictionary) -> bool: return p.name == n):
			money.erase(n)
	quit(_write())

func _process(_delta: float) -> bool:
	if o.check != "" and o.worker == "yes":
		o.worker = "done"
		quit(_check())
	return true

# ---- reading ----

static func _match(pattern: String, text: String) -> Array[RegExMatch]:
	return RegEx.create_from_string(pattern).search_all(text)

static func _bare(line: String) -> String:      # without its comment. A # inside of a text stays.
	var quote := ""
	for i in line.length():
		var c := line[i]
		if quote != "":
			if c == quote and line[i - 1] != "\\":
				quote = ""
		elif c in "\"'":
			quote = c
		elif c == "#":
			return line.left(i)
	return line

func _read() -> void:
	var names := {}
	for path: String in Alone.code(o.from):
		if not path.ends_with(".gd") or path.get_file().begins_with("botcrowd_") or path == o.to:
			continue
		var lines: Array = Array(FileAccess.get_file_as_string(path).replace("\r", "").split("\n")).map(_bare)
		var f := {"lines": lines, "text": "\n".join(lines), "funcs": {}, "vars": {}, "alias": {}, "consts": {}, "node": true}
		var base := _match("(?m)^(?:class_name\\s+\\w+\\s+)?extends\\s+([\\w\".:/]+)", f.text)
		f.base = base[0].get_string(1) if base else "RefCounted"
		if f.base.begins_with("Botcrowd"):      # an adapter, not the game
			continue
		f.node = not f.base in ["RefCounted", "Resource", "Object"]
		for m in _match("(?m)^class_name\\s+(\\w+)", f.text):
			names[m.get_string(1)] = path
		for m in _match("(?m)^(?:const|var|@onready var)\\s+(\\w+)[^=\\n]*=\\s*(?:pre)?load\\(\\s*[\"']([^\"']+\\.gd)[\"']", f.text):
			f.alias[m.get_string(1)] = m.get_string(2) if m.get_string(2).begins_with("res://") else path.get_base_dir().path_join(m.get_string(2)).simplify_path()
		for m in _match("(?m)^(?:@\\w+(?:\\([^)]*\\))?\\s+)*(static\\s+)?var\\s+(\\w+)\\s*(?::\\s*[\\w\\[\\], .]+?)?\\s*(?::?=\\s*(.+))?$", f.text):
			f.vars[m.get_string(2)] = m.get_string(3)
		for m in _match("(?m)^const\\s+(\\w+)[^=\\n]*=\\s*(.*)$", f.text):
			f.consts[m.get_string(1)] = m.get_string(2)
		var now: Variant = null
		for i in lines.size():
			var line: String = lines[i]
			var head := _match("^(static\\s+)?func\\s+(\\w+)\\s*\\((.*)", line)
			if head:
				var all := line
				var j := i
				while all.count("(") > all.count(")") and j + 1 < lines.size():
					j += 1
					all += " " + lines[j].strip_edges()
				var inside := all.substr(all.find("(") + 1)
				inside = inside.left(inside.rfind(")")) if not "->" in inside else inside.left(inside.left(inside.rfind("->")).rfind(")"))
				now = {"name": head[0].get_string(2), "static": head[0].get_string(1) != "", "line": i, "params": _params(inside), "body": []}
				f.funcs[now.name] = now
				if all.strip_edges().get_slice(":", all.strip_edges().get_slice_count(":") - 1).strip_edges() != "":
					now.body.append([i, all])      # everything on one line
			elif line.strip_edges() != "" and not line[0] in "\t ":
				now = null
			elif now != null and line.strip_edges() != "":
				now.body.append([i, line])
		files[path] = f
	for path: String in files:
		for n: String in names:
			if not files[path].alias.has(n):
				files[path].alias[n] = names[n]

static func _params(text: String) -> Array:
	var out := []
	for part in _split(text):
		var m := _match("^(\\w+)\\s*(?::\\s*([\\w\\[\\]]*))?\\s*(?::?=\\s*(.+))?$", part.strip_edges())
		if m:
			out.append({"name": m[0].get_string(1), "type": m[0].get_string(2), "default": m[0].get_string(3)})
	return out

static func _split(text: String) -> Array[String]:      # at commas that are not inside of brackets
	var out: Array[String] = []
	var depth := 0
	var part := ""
	for c in text:
		if c in "([{":
			depth += 1
		elif c in ")]}":
			depth -= 1
		if c == "," and depth == 0:
			out.append(part.strip_edges())
			part = ""
		else:
			part += c
	return out + ([part.strip_edges()] as Array[String]) if part.strip_edges() != "" else out

# ---- money ----

func _find_money() -> void:
	for n: String in o.money.split(",", false):
		money[n.strip_edges()] = "you named it"
	if money:
		return
	var up := {}
	var down := {}
	var priced := {}
	for path: String in files:
		for m in _match("(\\w+)[\"']?\\]?\\s*([+-])=", files[path].text):
			(up if m.get_string(2) == "+" else down)[m.get_string(1)] = true
		for m in _match("(\\w+)[\"']?\\]?\\s*-=\\s*[^\\n]*(?:cost|price)", files[path].text):
			priced[m.get_string(1)] = true
	for n: String in priced:
		if up.has(n):
			money[n] = "because a price is taken from it"
	for n: String in up:
		if money.has(n):
			continue
		var words := n.to_snake_case().split("_")
		if Array(words).any(func(w: String) -> bool: return w in MONEY) and not Array(words).any(func(w: String) -> bool: return w in ["spent", "earned", "total", "label", "max", "best"]):
			money[n] = "by its name" if down.has(n) else "by its name, but nothing takes it away"

## Lines that change money, also in the form data[currency] -= cost.
func _find_places() -> void:
	var any := "|".join(money.keys())
	for path: String in files:      # report.gold = 5 is only a note about money, as long as nothing is ever added to or taken from it there
		for m in _match("([\\w.]*?)\\b(%s)\\b[\"']?\\]?\\s*[+-]=" % any, files[path].text):
			purses[m.get_string(1).trim_suffix(".").get_slice(".", m.get_string(1).trim_suffix(".").count("."))] = true
	for path: String in files:
		for fn: Dictionary in files[path].funcs.values():
			for line: Array in fn.body:
				for m in _match("(?:\\b(%s)\\b[\"']?\\]?|\\[\\s*[\\w.]*(?:currency|wallet|money|coin)[\\w.]*\\s*\\])\\s*(\\+=|-=|=(?!=))\\s*(.*)" % any, line[1]):
					if "var " in line[1].left(m.get_start()) and m.get_string(2) == "=":
						continue
					var before: String = line[1].left(m.get_start()).strip_edges().trim_suffix("[\"").trim_suffix("['").trim_suffix(".")
					var holder: String = before.get_slice(".", before.count(".")).get_slice(" ", 0)
					if m.get_string(1) != "" and (m.get_string(2) == "=" and not purses.has(holder) or holder == "" and _match("(?m)^\\s+var\\s+%s\\b" % m.get_string(1), "\n".join(fn.body.map(func(l: Array) -> String: return l[1])))):
						continue
					places.append({"file": path, "func": fn.name, "line": line[0] + 1, "text": line[1].strip_edges(), "sign": m.get_string(2)[0], "name": m.get_string(1), "door": false})

## Every function that reaches one of these lines, with the places it reaches.
func _reach() -> Dictionary:
	var out := {}
	for i in places.size():
		_add(out, places[i].file, places[i].func, [i])
	for turn in 12:
		var more := false
		for path: String in files:
			for fn: Dictionary in files[path].funcs.values():
				for call: Dictionary in _calls(path, fn):
					if out.has(call.file) and out[call.file].has(call.func):
						more = _add(out, path, fn.name, out[call.file][call.func].keys()) or more
		if not more:
			break
	return out

static func _add(out: Dictionary, file: String, fn: String, which: Array) -> bool:
	if not out.has(file):
		out[file] = {}
	if not out[file].has(fn):
		out[file][fn] = {}
	var before: int = out[file][fn].size()
	for i: int in which:
		out[file][fn][i] = true
	return out[file][fn].size() > before

## {"file", "func", "args"} for every call to a function of the game.
func _calls(path: String, fn: Dictionary) -> Array:
	if fn.has("calls"):
		return fn.calls
	fn.calls = []
	for line: Array in fn.body:
		for m in _match("(?:([\\w]+)\\.)?(\\w+)\\s*\\(", line[1]):
			var owner_ := m.get_string(1)
			var name_ := m.get_string(2)
			var where := ""
			if owner_ == "" or owner_ == "self":
				where = path if files[path].funcs.has(name_) and not (m.get_start() > 0 and line[1][m.get_start() - 1] == ".") else ""
			elif files[path].alias.has(owner_):
				where = files[path].alias[owner_]
			else:
				var made := _match("^(\\w+)\\.new\\(", str(files[path].vars.get(owner_, "")))
				if made and files[path].alias.has(made[0].get_string(1)):
					where = files[path].alias[made[0].get_string(1)]
			if where == "" and owner_ != "":      # a variable without a known type: the only script with such a function
				var all := files.keys().filter(func(p: String) -> bool: return p != path and files[p].funcs.has(name_))
				where = all[0] if all.size() == 1 else ""
			if where != "" and files.has(where) and files[where].funcs.has(name_):
				var rest: String = line[1].substr(m.get_end())
				var depth := 1
				var i := 0
				while i < rest.length() and depth > 0:
					depth += int(rest[i] in "([{") - int(rest[i] in ")]}")
					i += 1
				fn.calls.append({"file": where, "func": name_, "args": _split(rest.left(i - 1))})
	return fn.calls

# ---- what a function can be called with ----

## "" or an expression that gives every value this parameter can have.
func _values(path: String, fn: Dictionary, n: int, deep := 0) -> String:
	var p: Dictionary = fn.params[n]
	var text := "\n".join(fn.body.map(func(l: Array) -> String: return l[1]))
	if p.type == "bool":
		return "[false, true]"
	var words := {}
	var depth := -1
	for line: Array in fn.body:      # the branches of match
		var here: int = line[1].length() - line[1].strip_edges(true, false).length()
		if _match("^\\s*match\\s+%s\\s*:" % p.name, line[1]):
			depth = here
		elif depth >= 0 and here <= depth:
			depth = -1
		elif depth >= 0 and here == depth + 1:
			for m in _match("[\"']([\\w:-]+)[\"']", line[1].get_slice(":", 0) if not line[1].strip_edges().begins_with("\"") else line[1].left(line[1].rfind(":") + 1)):
				words[m.get_string(1)] = true
	for m in _match("\\b%s\\s*[!=]=\\s*[\"']([\\w:-]+)[\"']" % p.name, text):
		words[m.get_string(1)] = true
	for m in _match("\\b(?:(\\w+)\\.)?([A-Z][A-Z0-9_]+)(?:\\[%s\\]|\\.has\\(\\s*%s\\s*\\)|\\.size\\(\\))" % [p.name, p.name], text):
		if m.get_string().ends_with("size()") and not _match("\\b%s\\s*[<>]=?[^\\n]*%s" % [p.name, m.get_string(2)], text):
			continue
		var home: String = files[path].alias.get(m.get_string(1), path) if m.get_string(1) != "" else path
		var value: String = files[home].consts.get(m.get_string(2), "") if files.has(home) else ""
		var where := "load(\"%s\").%s" % [home, m.get_string(2)]
		if value.begins_with("{"):
			return where + ".keys()"
		if value.begins_with("["):
			return "range(%s.size())" % where
	if words.size() > 1:
		return JSON.stringify(words.keys())
	for m in _match("\\b(?:(\\w+)\\.)?([A-Z][A-Z0-9_]*(?:COUNT|LEVELS|TOTAL|MAX|LAST)[A-Z0-9_]*)\\b", text):      # level > Catalog.COUNT
		if _match("\\b%s\\b\\s*[<>]=?[^\\n]*%s" % [p.name, m.get_string(2)], text):
			var home: String = files[path].alias.get(m.get_string(1), path) if m.get_string(1) != "" else path
			if files.has(home) and files[home].consts.has(m.get_string(2)):
				return "range(1, load(\"%s\").%s + 1)" % [home, m.get_string(2)]
	if deep < 4:
		for call: Dictionary in _calls(path, fn):
			var to: Dictionary = files[call.file].funcs[call.func]
			for i in mini(call.args.size(), to.params.size()):
				if call.args[i] == p.name:
					var found := _values(call.file, to, i, deep + 1)
					if found != "":
						return found
	if deep == 0 and words.is_empty():      # what the rest of the game calls it with
		for file: String in files:
			for m in _match("\\b%s(?:\\.bind)?\\(([^()\\n]*)\\)" % fn.name, files[file].text):
				var args := _split(m.get_string(1))
				if n < args.size() and _match("^(-?\\d+|[\"'][\\w:-]+[\"'])$", args[n]):
					words[args[n].trim_prefix("\"").trim_suffix("\"").trim_prefix("'").trim_suffix("'")] = true
	return JSON.stringify(words.keys()) if words else ""

static func _kind(text: String, signs: Dictionary) -> String:
	var words := text.to_snake_case().split("_")
	for kind: String in VERBS:
		if Array(words).any(func(w: String) -> bool: return w in VERBS[kind]):
			if not (kind == "buy" and signs.has("+") and not signs.has("-")):
				return kind
	return "claim" if signs.has("+") and not signs.has("-") else "buy" if signs.has("-") and not signs.has("+") else "play" if signs else ""

# ---- the draft ----

func _write() -> int:
	var reach := _reach()
	# Where does a player's whole game live? In a script without a picture that no other such script makes, with the most doors.
	var best := ""
	var most := -1.0
	for path: String in reach:
		var f: Dictionary = files[path]
		var doors: int = reach[path].keys().filter(func(n: String) -> bool: return not n.begins_with("_") and not f.funcs[n].static).size()
		var made := reach.keys().any(func(p: String) -> bool: return p != path and not files[p].node and files[p].alias.keys().any(func(n: String) -> bool: return files[p].alias[n] == path and (n + ".new(") in files[p].text))
		var score := doors - (100.0 if f.node else 0.0) - (50.0 if made else 0.0) - (200.0 if doors == 0 else 0.0)
		if score > most or best == "":
			most = score
			best = path
	if best == "":
		print("BOTCROWD found the names ", ", ".join(money.keys()), " but no function that changes them.")
		return 1
	var home: Dictionary = files[best]
	var hold := {}      # money -> how to reach it from the game
	for n: String in money:
		hold[n] = _way(best, n)
	var t := ["extends BotcrowdGoalsAdapter", "## A draft by goals_draft.gd, read out of the code. Go through every line with ASK, then:", "## godot --headless --path . --script res://addons/botcrowd/goals_draft.gd -- check=%s" % o.to, "", "const Game := preload(\"%s\")" % best, "var game", "var today := 1", ""]
	var init: Array = home.funcs.get("_init", {"params": []}).params
	var args := init.map(func(p: Dictionary) -> String: return "false" if _match("disk|save|load|file|persist", p.name) else p.default if p.default != "" else "null")
	t += ["func new_player(_rng: RandomNumberGenerator) -> void:"]
	if "user://" in "".join(files.values().map(func(f: Dictionary) -> String: return f.text)):
		t.append("\tforget_saves()      # the game writes to user://: nobody may find the save of the player before")
	t += ["\tgame = Game.new(%s)%s" % [", ".join(args), "      # ASK: this script is a %s. Does it work without its scene? If not, open the scene here and free the old one" % home.base if home.node else ""], "\ttoday = 1", "", "func actions() -> Array:", "\tvar list := []"]
	var acts := []
	var used := {}
	for n: String in reach[best]:
		var fn: Dictionary = home.funcs[n]
		if n.begins_with("_") or fn.static or _match("restore|load|snapshot|import|apply|reset|save", n):
			continue
		for i: int in reach[best][n]:
			places[i].door = true
		var lists := []
		var call := []
		var free := -1
		for i in fn.params.size():
			var p: Dictionary = fn.params[i]
			if _match("^(day|today|date)$|_day$", p.name):
				call.append("today")
			elif _match("^(now|time|clock|stamp|seconds)$|_time$|_at$", p.name):
				call.append("today * 86400")
			elif p.default != "" and free >= 0:
				call.append(p.default)
			else:
				var v := _values(best, fn, i)
				lists.append(v)
				call.append("part[%d]" % lists.size())
				if v == "":
					call[-1] = "null"
				free = i
				if p.type in ["int", "float"] and v != "":
					call[-1] = "int(part[%d])" % lists.size()
				elif p.type == "bool" and v != "":
					call[-1] = "part[%d] == \"true\"" % lists.size()
		var signs := {}
		for i: int in reach[best][n]:
			signs[places[i].sign] = true
		t.append("\t# %s(%s)" % [n, ", ".join(fn.params.map(func(p: Dictionary) -> String: return p.name))])
		for i: int in reach[best][n].keys().slice(0, 6):
			t.append("\t#   %s:%d  %s" % [places[i].file.trim_prefix("res://"), places[i].line, places[i].text.left(110)])
		var id := "\"%s\"" % n
		var tab := "\t"
		var open := ""
		var ask := []
		for i in lists.size():
			if lists[i] == "":
				t.append("\t#   ASK: which values can %s have?" % fn.params[i].name)
				continue
			if lists.has(""):
				t.append("\t#   v%d in %s" % [i + 1, lists[i]])
			else:
				t.append("%sfor v%d in %s:" % [tab, i + 1, lists[i]])
			tab += "\t"
			id += " + \":\" + str(v%d)" % (i + 1)
		var kind := _kind(n, signs)
		var single: bool = lists.size() >= 1 and lists[0].begins_with("[\"")
		if single:
			open = ", \"kind\": {%s}.get(v1, \"%s\")" % [", ".join(JSON.parse_string(lists[0]).filter(func(w: String) -> bool: return not _kind(w, {}) in ["", kind]).map(func(w: String) -> String: return "\"%s\": \"%s\"" % [w, _kind(w, {})])), kind]
		else:
			open = ", \"kind\": \"%s\"" % kind
		if signs.has("-"):
			var of: Array = reach[best][n].keys().filter(func(i: int) -> bool: return places[i].sign == "-")
			open += ", \"pay\": \"%s\", \"price\": 0.0" % (places[of[0]].name if places[of[0]].name != "" else money.keys()[0])
			if places[of[0]].name == "":
				ask.append("pay: the code chooses the currency")
		if signs.has("-"):
			ask.append("price, with the game's own function if it has one")
		if kind in ["claim", "ad"]:
			ask.append("once or limit, as the game PROMISES it")
		if kind == "play":
			ask.append("is it a level? Then \"new\" and a real round in act()")
		var missing := lists.has("")
		if missing:
			ask.push_front("values, then take the # away here and in act()")
		t.append("%s%slist.append({\"id\": %s%s})%s" % [tab if not missing else "\t#", "", id, open, "      # ASK: " + "; ".join(ask) if ask else ""])
		used[n] = true
		acts.append("\t\t" + ("#" if missing else "") + "\"%s\": return done(%s)" % [n, "func() -> Variant: return game.%s(%s)" % [n, ", ".join(call)]])
	var quiet: Array = home.funcs.keys().filter(func(n: String) -> bool: return not used.has(n) and not n.begins_with("_") and not home.funcs[n].static and not _match("restore|load|snapshot|import|apply|reset|save", n) and home.funcs[n].body.any(func(l: Array) -> bool: return not _match("^\\s*(?!var |return|if |elif |for |while )[\\w.\\[\\]\"']+\\s*[+-]?=(?!=)", l[1]).is_empty()))
	if quiet:
		t.append("\t# These change the game, but no money. A round often begins with one of them: %s" % ", ".join(quiet.map(func(n: String) -> String: return "%s(%s)" % [n, ", ".join(home.funcs[n].params.map(func(p: Dictionary) -> String: return p.name))])))
	t += ["\tlist.append({\"id\": \"tomorrow\", \"kind\": \"wait\"})      # ASK: does a new day change anything here? If not, take it out", "\t# ASK: nothing that is listed here is tested unless it is \"open\". Say \"open\": false for what the game refuses at the moment.", "\treturn list", "", "func act(id: String, _skill: Dictionary, _rng: RandomNumberGenerator) -> bool:", "\tvar part := id.split(\":\")", "\tmatch part[0]:"] + acts
	t += ["\t\t\"tomorrow\": today += 1", "\treturn true", "", "## Did the game do something? Many functions give nothing back, so the whole game is compared.", "func done(what: Callable) -> bool:", "\tvar before := hash(everything(game))", "\twhat.call()", "\treturn before != hash(everything(game))", ""]
	var bag := hold.keys().filter(func(n: String) -> bool: return hold[n] != "")
	t += ["func purse() -> Dictionary: return {%s}" % ", ".join(bag.map(func(n: String) -> String: return "\"%s\": float(%s)%s" % [n, hold[n], _if(hold[n], " else 0.0")]))]
	for n: String in hold:
		if hold[n] == "":
			t.append("# ASK: %s was seen in the code, but not how to reach it from this script." % n)
	t += ["## Everything the game keeps, without the money. ASK: leave out clocks, counters and statistics too, by their names.", "func state() -> Variant: return everything(game, %s)" % JSON.stringify(money.keys()), "func day() -> int: return today", "func give(currency: String, amount: float) -> void:", "\tmatch currency:"]
	for n: String in bag:
		t.append("\t\t\"%s\":%s%s += %s" % [n, "\n\t\t\t%s:\n\t\t\t\t" % _if(hold[n], "").strip_edges() if _if(hold[n], "") != "" else " ", hold[n], "int(amount)" if _whole(n) else "amount"])
	t += ["", "## ASK: the levels, first to last, and which of them this player has passed.", "func order() -> Array: return []", "func reached() -> Array: return []", "func patience() -> int: return 12", ""]
	var knobs := []
	for path: String in files:
		for n: String in files[path].vars:
			if files[path].vars[n].is_valid_float() and _match("price|cost|reward|pay|rate|bonus|prize|fee|discount", n.to_lower()):
				knobs.append("%s %s = %s" % [path.trim_prefix("res://"), n, files[path].vars[n]])
	t += ["## ASK: values that may be changed, so that the tool can try a repair."] + knobs.slice(0, 12).map(func(k: String) -> String: return "#   " + k)
	t += ["func knobs() -> Array: return []", "func turn(_id: String, _value: float) -> void: pass", ""]
	var loose := places.filter(func(p: Dictionary) -> bool: return not p.door and not _match("^_init$|restore|load|import|apply|reset", p.func))
	t += ["## ASK: what this adapter does not do, in words. The report repeats it.", "func left_out() -> Array: return ["]
	for p: Dictionary in loose:
		t.append("\t\"%s:%d changes %s in %s(), and no action here leads to it\"," % [p.file.trim_prefix("res://"), p.line, p.name if p.name != "" else "money", p.func])
	t += ["]", ""]
	var to: String = o.to
	if FileAccess.file_exists(to):
		to = to.get_basename() + "_draft.gd"
	var file := FileAccess.open(to, FileAccess.WRITE)
	file.store_string("\n".join(t))
	file.close()
	print("BOTCROWD wrote ", to, ": ", used.size(), " actions from ", best, ", money: ", ", ".join(money.keys().map(func(n: String) -> String: return "%s (%s)" % [n, money[n]])), ".")
	print("  ", places.size(), " places in the code change money, ", loose.size(), " of them are not behind an action yet: see left_out().")
	print("  ", "\n".join(t).count("ASK"), " lines are marked ASK. Answer them, then run this script with check=", to)
	return 0

## game.shift.coins: there is no shift between two rounds.
static func _if(way: String, other: String) -> String:
	var parts := way.get_slice("[", 0).split(".")
	var owners := range(2, parts.size()).map(func(i: int) -> String: return ".".join(parts.slice(0, i)))
	return " if %s%s" % [" and ".join(owners), other] if owners else ""

func _whole(n: String) -> bool:
	return not files.values().any(func(f: Dictionary) -> bool: return "." in str(f.vars.get(n, "")) or not _match("\\b%s\\s*:\\s*float" % n, f.text).is_empty())

## How to reach this money from the script at `path`: directly, in a dictionary, or through another object.
func _way(path: String, n: String, deep := 0) -> String:
	var f: Dictionary = files[path]
	var start := "game" if deep == 0 else ""
	if f.vars.has(n):
		return start + "." + n
	for m in _match("\\b(\\w+)(?:\\.%s\\b|\\[[\"']%s[\"']\\])" % [n, n], f.text):
		if f.vars.has(m.get_string(1)) and purses.has(m.get_string(1)) and not _made(path, m.get_string(1)) in files:
			return "%s.%s[\"%s\"]" % [start, m.get_string(1), n]
	for v: String in f.vars:
		if _match("(?m)^\\s*[\"']%s[\"']\\s*:" % n, f.text) and ("\n\t%s = {" % v) in f.text:
			return "%s.%s[\"%s\"]" % [start, v, n]
	if deep < 3:
		for v: String in f.vars:
			var other := _made(path, v)
			if files.has(other) and other != path:
				var rest := _way(other, n, deep + 1)
				if rest != "":
					return start + "." + v + rest
	return ""

func _made(path: String, v: String) -> String:
	for m in _match("\\b%s\\b[^=\\n]*=\\s*(\\w+)\\.new\\(" % v, files[path].text):
		if files[path].alias.has(m.get_string(1)):
			return files[path].alias[m.get_string(1)]
	return ""

# ---- does a finished adapter work? ----

func _start_check() -> int:
	var home := ProjectSettings.globalize_path("res://botcrowd_out/goals_userdata")
	DirAccess.make_dir_recursive_absolute(home)
	FileAccess.open(home.get_base_dir().path_join(".gdignore"), FileAccess.WRITE).close()
	OS.set_environment("BOTCROWD", "1")
	for key: String in ["XDG_DATA_HOME", "APPDATA"] + (["HOME"] if OS.get_name() == "macOS" else []):
		OS.set_environment(key, home)
	var said := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/goals_draft.gd", "--", "worker=yes"] + Array(OS.get_cmdline_user_args()), said, true)
	print(str(said[0]).strip_edges())
	return code if not "SCRIPT ERROR" in str(said[0]) else 1

func _check() -> int:
	var script: GDScript = load(o.check) if FileAccess.file_exists(o.check) else null
	var a: Object = script.new() if script and script.can_instantiate() else null
	if a == null or not a.has_method("left_out"):
		print("PROBLEM ", o.check, " does not load, or does not extend BotcrowdGoalsAdapter")
		return 1
	var bad := 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var skill := {"strength": 0.9, "slips": 0.0}
	if "options" in a:
		a.options = o
	a.new_player(rng)
	var first := str([a.purse(), a.state()])
	var ids: Array = a.actions().map(func(x: Dictionary) -> String: return x.id)
	for x: Dictionary in a.actions():      # leaves traces, which the next player must not find
		a.act(x.id, skill, rng)
	a.new_player(rng)
	if str([a.purse(), a.state()]) != first:
		bad += 1
		print("PROBLEM new_player(): the second player does not start like the first. Something of the first one is left, perhaps a save or a static variable")
	if a.purse().is_empty():
		bad += 1
		print("PROBLEM purse(): no money in it")
	for c: String in a.purse():
		var had: float = a.purse()[c]
		a.give(c, 7.0)
		if not is_equal_approx(a.purse()[c], had + 7.0):
			bad += 1
			print("PROBLEM give(): 7 %s were given, %s arrived" % [c, a.purse()[c] - had])
	if a.order().is_empty():
		bad += 1
		print("PROBLEM order(): empty, so nobody knows how far a player is. Name the levels")
	# A rich expert plays on for a while. What never works although it is said to be open?
	var tried := {}
	var worked := {}
	var costs := {}
	var spent := {"actions()": 0, "act()": 0, "state()": 0, "purse()": 0}      # where the time goes, in microseconds
	var steps := 0
	for life in 3:
		a.new_player(rng)
		for step in 200:
			for c: String in a.purse():
				if a.purse()[c] < 100000.0:
					a.give(c, 100000.0)
			var t := Time.get_ticks_usec()
			var all: Array = a.actions()
			spent["actions()"] += Time.get_ticks_usec() - t
			var list := all.filter(func(x: Dictionary) -> bool: return x.get("open", true) and x.get("pay", "") != "money")
			t = Time.get_ticks_usec()
			a.state()
			spent["state()"] += Time.get_ticks_usec() - t
			t = Time.get_ticks_usec()
			a.purse()
			spent["purse()"] += Time.get_ticks_usec() - t
			if list.is_empty():
				break
			list.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return tried.get(x.id, 0) < tried.get(y.id, 0))
			var x: Dictionary = list[0] if step % 2 == 0 else list[rng.randi() % list.size()]
			var before: Dictionary = a.purse().duplicate()
			tried[x.id] = tried.get(x.id, 0) + 1
			t = Time.get_ticks_usec()
			var did: bool = a.act(x.id, skill, rng)
			spent["act()"] += Time.get_ticks_usec() - t
			steps += 1
			if did:
				worked[x.id] = worked.get(x.id, 0) + 1
				if x.get("price", 0.0) > 0.0 and before.has(x.pay):
					costs[x.id] = [x.price, before[x.pay] - a.purse()[x.pay], x.pay]
				elif x.get("kind", "") == "buy" and before.keys().any(func(c: String) -> bool: return a.purse()[c] < before[c]):
					costs[x.id] = [0.0, 0.0, "?"]
					for c: String in before:
						if before[c] - a.purse()[c] > costs[x.id][1]:
							costs[x.id] = [0.0, before[c] - a.purse()[c], c]
	var never := tried.keys().filter(func(id: String) -> bool: return not worked.has(id))
	if never:
		bad += 1
		print("PROBLEM these are said to be open, but the game always refused them: ", ", ".join(never.slice(0, 12)), ". Set \"open\", or correct the call in act()")
	for id: String in costs:
		if not is_equal_approx(costs[id][0], costs[id][1]):
			bad += 1
			print("PROBLEM %s: the adapter says it costs %s, the game took %s %s" % [id, costs[id][0], costs[id][1], costs[id][2]])
	if a.order() and a.reached().is_empty():
		bad += 1
		print("PROBLEM reached(): a rich expert passed nothing in 600 actions. Can a level be won in act()?")
	var unsaid: Array = a.actions().filter(func(x: Dictionary) -> bool: return x.get("kind", "") in ["claim", "ad"] and not x.has("once") and not x.has("limit")).map(func(x: Dictionary) -> String: return x.id)
	if unsaid:
		print("LOOK    no promise is given for ", ", ".join(unsaid.slice(0, 8)), ": without once or limit nobody notices when it is given too often")
	var each: float = spent.values().reduce(func(x: int, y: int) -> int: return x + y) / 1000.0 / maxi(1, steps)
	if each > 1.0:      # 72 players with up to 600 actions, and as much again for the search of a repair
		var most: String = spent.keys().reduce(func(x: String, y: String) -> String: return x if spent[x] >= spent[y] else y)
		print("LOOK    one action takes %.1f ms, most of it in %s: goals.gd will need minutes, or play with fewer people. Usual reasons: the game saves to disk after every step (save only in \"leave\"), a round is solved again each time (use chance()), everything() on a large object (name the values that count)" % [each, most])
	if a.knobs().is_empty():
		print("LOOK    knobs() is empty, so the report cannot say which value should change, and by how much")
	var open_asks := FileAccess.get_file_as_string(o.check).count("ASK")
	if open_asks:
		print("LOOK    %d lines still say ASK" % open_asks)
	print("BOTCROWD %d actions at the start, %d tried, %d worked at least once, a rich expert passed %d of %d. %s" % [ids.size(), tried.size(), worked.size(), a.reached().size(), a.order().size(), "%d problems" % bad if bad else "The adapter works. Now run goals.gd"])
	return 1 if bad else 0
