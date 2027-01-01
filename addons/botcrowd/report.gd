extends RefCounted
## Turns worker_*.jsonl into report.html (for people), summary.md (short, for Claude) and findings.json (for scripts).
## A finding is {"kind", "level" (the first is 1, 0 means the whole game), "text"}. Kinds: nobody_finishes, one_spot, left,
## pay_wall, jump, unconfirmed, not_measured, too_easy, nobody_buys, change, stuck, script_error, incomplete, issue (from the adapter), why.

## The findings about levels also have who, evidence, sure, change and expect. See advice.gd.

const Advice := preload("advice.gd")
const Personas := preload("personas.gd")
const Words := preload("words.gd")
const BINS := 20

static func write(dir: String, run: Dictionary) -> String:
	var climbers := _read(dir)
	var everybody := climbers.filter(func(r: Dictionary) -> bool: return not Advice.measured(r))
	climbers = climbers.filter(Advice.measured)
	var is_shaky := func(r: Dictionary) -> bool: return r.persona == "shaky"
	var shaky := everybody.filter(is_shaky)
	var rows := everybody.filter(func(r: Dictionary) -> bool: return not is_shaky.call(r))
	if rows.is_empty():
		if climbers:      # an older report here is not about this run
			for old_report: String in ["findings.json", "summary.md", "report.html"]:
				if FileAccess.file_exists(dir.path_join(old_report)):
					DirAccess.remove_absolute(dir.path_join(old_report))
		return "BOTCROWD only climbers played, so there is no report. What they measured is in %s" % dir if climbers else ""
	var realtime: bool = rows[0].has("attempt")
	var personas: Array = []
	var levels := {}
	var attempts := 0
	var played := 0.0
	var problems := {}
	for r: Dictionary in rows:
		var l := int(r.level)
		if not r.persona in personas:
			personas.append(r.persona)
		if not levels.has(l):
			levels[l] = {"level": l, "name": str(r.get("name", "")), "players": {}, "passed": {}, "lost": 0, "bins": [], "reasons": {}}
			levels[l].bins.resize(BINS)
			levels[l].bins.fill(0)
		var t: Dictionary = levels[l]
		if not t.players.has(r.persona):
			t.players[r.persona] = {}
			t.passed[r.persona] = 0
		var who := "%s/%s" % [r.player, r.get("spender", "")]
		t.players[r.persona][who] = true
		var bad := ""
		if realtime:
			attempts += 1
			played += float(r.sim_seconds)
			if r.result == "won":
				t.passed[r.persona] += 1
			elif r.result == "lost":
				t.lost += 1
				t.bins[clampi(int(float(r.progress) * BINS), 0, BINS - 1)] += 1
				_add(t.reasons, str(r.get("reason", "")))
			else:
				bad = r.result
			if r.has("errors"):
				bad += (", " if bad else "") + "script error: " + str(r.first_error)
		else:
			attempts += int(r.losses) + int(r.won)
			played += float(r.seconds)
			t.passed[r.persona] += int(r.won)
			t.lost += int(r.losses)
			for k: String in r.reasons:
				_add(t.reasons, k, int(r.reasons[k]))
			if not r.issues.is_empty():
				bad = str(r.issues[0])
		if bad:
			var one: Dictionary = problems.get_or_add("%s: %s" % [_title(t), bad], {"kind": "stuck" if "stuck" in bad or "frozen" in bad else "script_error" if "script error" in bad else "issue", "level": l + 1, "times": 0})
			one.times += 1
	for r: Dictionary in climbers:
		var bad := "script error: " + str(r.first_error) if r.has("errors") else "frozen, seen by those who measure" if r.has("frozen") else ""
		if bad:
			var one: Dictionary = problems.get_or_add("Level %d: %s" % [int(r.level) + 1, bad], {"kind": "script_error" if r.has("errors") else "stuck", "level": int(r.level) + 1, "times": 0})
			one.times += 1
	var old := _read(run.before).filter(func(r: Dictionary) -> bool: return not Advice.measured(r)) if run.get("before", "") != "" else []
	personas.sort_custom(func(a: String, b: String) -> bool: return _rank(a) < _rank(b))
	var list: Array = levels.values()
	for t: Dictionary in list:
		t.share = 0.0
		for p: String in t.passed:
			t.share += float(t.passed[p]) / t.players[p].size() / t.players.size()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.level < b.level if a.share == b.share and a.lost == b.lost else (a.lost > b.lost if a.share == b.share else a.share < b.share))

	var facts: Array[Dictionary] = []
	var journey: bool = run.get("mode", "") == "journey"
	var knobs := Advice.read_knobs(dir)
	var broken: Array = list.filter(func(t: Dictionary) -> bool: return t.share == 0.0 and not journey).map(func(t: Dictionary) -> int: return t.level)
	for t: Dictionary in list:
		if t.level in broken:
			var people: int = t.players.values().reduce(func(a: int, b: Dictionary) -> int: return a + b.size(), 0)
			var one := Advice._say("nobody_finishes", t.level, "Nobody finished %s." % _title(t), "everybody", "0 of %d players" % people, knobs, true, run.get("adapter", ""), "some players finish it")
			one.text += " Play it yourself: the level may be broken, or the bots may be." if not Advice.passable(climbers, t.level) else " It can be passed, but only with much steadier or quicker hands than those of the usual players. If this is so on many levels, look at decide() first."
			facts.append(one)
	facts.append_array(Advice.findings(rows, shaky, climbers, realtime, journey, knobs, func(l: int) -> String: return _title(levels[l]), broken, run.get("adapter", "")))
	# Losses are part of a game. Where and why they happen is only worth reading if there are many, by several people.
	var hard: Array = facts.map(func(f: Dictionary) -> int: return f.level)
	for t: Dictionary in list:
		var losers := {}
		for r: Dictionary in rows:
			if int(r.level) == t.level and (r.result == "lost" if realtime else int(r.losses) > 0):
				losers["%s/%s/%s" % [r.persona, r.get("spender", ""), r.player]] = true
		var people: int = t.players.values().reduce(func(a: int, b: Dictionary) -> int: return a + b.size(), 0)
		if losers.size() >= 4 and t.lost >= 3 * people:
			hard.append(t.level + 1)
	if run.get("mode", "") == "journey":
		var left := {}
		var left_at := {}
		for r: Dictionary in rows:
			if str(r.get("quit", "")) != "":
				_add(left, "%s on %s" % [r.persona, _title(levels[int(r.level)])])
				left_at["%s on %s" % [r.persona, _title(levels[int(r.level)])]] = int(r.level) + 1
		var order: Array = left.keys()
		order.sort_custom(func(x: String, y: String) -> bool: return left[x] > left[y])
		for k: String in order.slice(0, 5):
			facts.append(_finding("left", left_at[k], "Left the game: %d %s." % [left[k], k]))
	if realtime:
		for t: Dictionary in list:
			var top: int = t.bins.max()
			if t.level + 1 in hard and t.lost >= 8 and top >= t.lost * 0.4:
				var i: int = t.bins.find(top)
				facts.append(_finding("one_spot", t.level + 1, "%s: %d of %d losses happen between %d%% and %d%% of the way." % [_title(t), top, t.lost, i * 100 / BINS, (i + 1) * 100 / BINS]))
	var diary: Dictionary = preload("diary.gd").write(rows, realtime, run.get("mode", "") == "journey", list.map(func(t: Dictionary) -> int: return t.level), func(l: int) -> String: return _title(levels[l]), old)
	facts = _changes(levels, rows, old, realtime) + facts
	var money := _money(rows, realtime, knobs, run.get("adapter", ""))
	var why: Array = diary.facts.map(func(x: String) -> Dictionary:
		var about := list.filter(func(t: Dictionary) -> bool: return x.begins_with(_title(t) + ":"))
		return _finding("why", about[0].level + 1 if about else 0, x))
	why = why.filter(func(f: Dictionary) -> bool: return f.level in hard)
	var everything: Array = money.facts + facts + why
	facts.assign(money.facts + facts.slice(0, 10) + why)
	var trouble: Array[Dictionary] = []
	for k: String in problems:
		trouble.append(_finding(problems[k].kind, problems[k].level, "%s (%d times)" % [k, problems[k].times]))
	if run.get("unfinished", 0) > 0:
		trouble.append(_finding("incomplete", 0, "%d of %d workers %s, so results are incomplete." % [run.unfinished, run.get("games", run.workers), "ran out of time" if run.late else "stopped early (see worker_*.log)"]))
	_save(dir.path_join("findings.json"), JSON.stringify(everything + trouble, "\t"))
	var head := "%d attempts, %.1f hours of play, done in %.1f minutes with %d games at once" % [attempts, played / 3600.0, run.minutes, run.workers]

	var nothing := "Nothing stands out. That is not proof that all is well: levels are compared with their neighbours%s."
	if realtime and climbers and not climbers.any(func(r: Dictionary) -> bool: return r.care):
		nothing += " The adapter keeps one fixed distance from danger, and that can hide a hard level. Multiply it with p.care in decide(), then others are tried as well."
	nothing = nothing % (", and a jump at the last level is never reported" if run.get("mode", "") != "journey" else "")
	var md := "# Botcrowd summary\n%s\n\nSimulated players, not real ones. Compare levels with each other; do not read the numbers as real player percentages.\n\n" % head
	md += "## Worth a look\n" + ("- " + "\n- ".join(facts.map(_text)) if facts else nothing) + "\n\n"
	md += "## Problems\n" + ("- " + "\n- ".join(trouble.slice(0, 10).map(_text)) if trouble else "No stuck games or script errors seen.") + "\n\n"
	md += "## Hardest levels (players who finished)\n| level | %s | losses | main reason |\n|%s\n" % [" | ".join(personas), "---|".repeat(personas.size() + 3)]
	for t: Dictionary in list.slice(0, 12):
		md += "| %s | %s | %d | %s |\n" % [_title(t), " | ".join(personas.map(func(p: String) -> String: return _passed(t, p))), t.lost, _main(t.reasons)]
	md += diary.md + money.md
	_save(dir.path_join("summary.md"), md)

	var worst := 1
	for t: Dictionary in list:
		worst = maxi(worst, t.bins.max())
	var html := ""
	for t: Dictionary in list:
		html += "<tr><th>%s</th>" % _title(t).xml_escape(true)
		if realtime:
			html += "<td class=s><div>"
			for i in BINS:
				html += "<i style='--v:%.2f' title='%d losses between %d%% and %d%%'></i>" % [float(t.bins[i]) / worst, t.bins[i], i * 100 / BINS, (i + 1) * 100 / BINS]
			html += "</div></td>"
		else:
			html += "<td translate=no>%s</td>" % _main(t.reasons).xml_escape(true)
		for p: String in personas:
			html += "<td class=n>%s</td>" % _passed(t, p)
		html += "<td class=n>%d</td></tr>" % t.lost
	var li := func(a: Array[Dictionary], none: String) -> String:
		return "<ul>%s</ul>" % "".join(a.map(func(x: Dictionary) -> String: return "<li>%s</li>" % x.text.xml_escape())) if a else "<p>%s</p>" % none
	var page: String = PAGE % [head, li.call(facts, nothing), li.call(trouble, "No stuck games or script errors seen.") + diary.crowd,
		"Each row is a level, from start on the left to finish on the right. Redder means more losses there. " if realtime else "", "Where players lose" if realtime else "Main reason for losing",
		"".join(personas.map(func(p: String) -> String: return "<th class=n>%s</th>" % p.capitalize())), html, diary.html + money.html]
	_save(dir.path_join("report.html"), Words.page(page, Words.of(run.get("lang", "")), run.get("lang", "")))      # summary.md and findings.json stay English
	return "BOTCROWD %s\nREPORT %s\nSUMMARY %s" % [head, dir.path_join("report.html"), dir.path_join("summary.md")]

static func _finding(kind: String, level: int, text: String) -> Dictionary:
	return {"kind": kind, "level": level, "text": text}

static func _text(f: Dictionary) -> String:
	return f.text

static func _read(dir: String) -> Array:
	var rows: Array = []
	for f in DirAccess.get_files_at(dir):
		if f.begins_with("worker_") and f.ends_with(".jsonl"):
			for line in FileAccess.get_file_as_string(dir.path_join(f)).split("\n", false):
				var v: Variant = JSON.parse_string(line)   # the last line may be cut off if a worker was stopped
				if v is Dictionary:
					rows.append(v)
	return rows

## What became easier or harder for whom since an earlier run, the largest change first. Counted for each player,
## so that runs with more or fewer players can be compared. What two crowds of the same kind could differ by anyway is left out.
static func _changes(levels: Dictionary, rows: Array, old: Array, realtime: bool, most_ := 4) -> Array[Dictionary]:
	var now := _each(rows, realtime)
	var was := _each(old, realtime)
	var list: Array = []
	for l: int in levels:
		var parts: Array[String] = []
		var most := 0.0
		for p: String in now.get(l, {}):
			if not was.get(l, {}).has(p):
				continue
			var a: Array = was[l][p]     # losses, finished, losses of each player
			var b: Array = now[l][p]
			var players_a: int = a[2].size()
			var players_b: int = b[2].size()
			var chance := 2.0 * sqrt(_spread(a[2].values()) / players_a + _spread(b[2].values()) / players_b)
			var share := float(a[1] + b[1]) / (players_a + players_b)
			var chance_finished := 2.0 * sqrt(maxf(0.0, share * (1.0 - share)) * (1.0 / players_a + 1.0 / players_b))
			var change := float(b[0]) / players_b - float(a[0]) / players_a
			var finished := float(b[1]) / players_b - float(a[1]) / players_a
			if absf(change) >= maxf(0.4, chance) or absf(finished) >= maxf(0.25, chance_finished):
				most = maxf(most, absf(change) + absf(finished))
				parts.append("%s for %s players (%.1f losses each before, %.1f now; finished by %d of %d before, %d of %d now)" % ["harder" if change > 0.0 or change == 0.0 and finished < 0.0 else "easier", p, float(a[0]) / players_a, float(b[0]) / players_b, a[1], players_a, b[1], players_b])
		if not parts.is_empty():
			list.append([most, _finding("change", l + 1, "%s became %s." % [_title(levels[l]), ", ".join(parts)])])
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var out: Array[Dictionary] = []
	for c: Array in list.slice(0, most_):
		out.append(c[1])
	return out

## For again.gd: {level, the first is 1: what became easier or harder there}, from the folders of two runs.
static func changed(now: String, good: String) -> Dictionary:
	var usual := func(r: Dictionary) -> bool: return not Advice.measured(r) and r.persona != "shaky"
	var rows := _read(now).filter(usual)
	var levels := {}
	for r: Dictionary in rows:
		levels[int(r.level)] = {"level": int(r.level), "name": str(r.get("name", ""))}
	var out := {}
	if rows:
		for f: Dictionary in _changes(levels, rows, _read(good).filter(usual), rows[0].has("attempt"), levels.size()):
			out[int(f.level)] = f.text
	return out

static func _each(rows: Array, realtime: bool) -> Dictionary:
	var out := {}
	for r: Dictionary in rows:
		var one: Array = out.get_or_add(int(r.level), {}).get_or_add(r.persona, [0, 0, {}])
		one[0] += int(r.result == "lost") if realtime else int(r.losses)
		one[1] += int(r.result == "won") if realtime else int(r.won)
		_add(one[2], "%s/%s" % [r.get("spender", ""), r.player], int(r.result == "lost") if realtime else int(r.losses))
	return out

static func _spread(values: Array) -> float:
	var middle: float = values.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / values.size()
	return values.reduce(func(a: float, b: float) -> float: return a + (b - middle) * (b - middle), 0.0) / maxi(1, values.size() - 1)

## What each spending type went through, and what the shop sold. Empty when the game sells nothing.
static func _money(rows: Array, realtime: bool, knobs: Dictionary, adapter: String) -> Dictionary:
	var out := {"facts": [] as Array[Dictionary], "md": "", "html": ""}
	var types := {}     # spender -> player -> totals
	var sold := {}      # offer -> {"coins", "ad", "money"}
	for r: Dictionary in rows:
		if not r.has("spender"):
			continue
		var s: String = r.spender
		var who := "%s/%s" % [r.persona, r.player]
		if not types.has(s):
			types[s] = {}
		if not types[s].has(who):
			types[s][who] = {"passed": 0, "tries": 0, "waited": 0.0, "spent": 0.0, "ads": 0, "coins": 0, "missed": 0, "levels": {}}
		var t: Dictionary = types[s][who]
		var won: bool = r.result == "won" if realtime else r.won
		t.passed += int(won)
		t.tries += 1 if realtime else int(r.losses) + int(r.won)
		t.waited += float(r.get("waited", 0.0))
		t.spent = maxf(t.spent, float(r.spent))
		t.ads = maxi(t.ads, int(r.ads))
		t.coins = int(r.coins)
		if not r.missed.is_empty():
			t.missed += 1
		t.levels[int(r.level)] = won or t.levels.get(int(r.level), false)
		for id: String in r.shop:
			if not sold.has(id):
				sold[id] = 0
		for b: Dictionary in r.bought:
			_add(sold, b.id)
	if types.is_empty():
		return out
	var order: Array = types.keys()
	order.sort_custom(func(a: String, b: String) -> bool: return _place(a) < _place(b))
	# Levels that open up mostly to people who pay.
	for w: Array in Advice.walls(rows, realtime).slice(0, 3):
		var f := Advice._say("pay_wall", w[1], "Level %d: those who paid get past it, others do not." % (w[1] + 1), "players who do not pay", "%d of %d finished it after paying, %d of %d without" % w.slice(2), knobs, true, adapter, "more players finish it without paying")
		out.facts.append(f)
	var never: Array = sold.keys().filter(func(id: String) -> bool: return sold[id] == 0)
	if never:
		out.facts.append(_finding("nobody_buys", 0, "Nobody bought: %s%s." % [", ".join(never.slice(0, 6)), " and %d more" % (never.size() - 6) if never.size() > 6 else ""]))

	var heads := ["Player", "Levels finished", "Attempts per level", "Hours waited", "Ads watched", "Money spent", "Players who paid", "Coins left"]
	var md := "\n## Paying and not paying (middle player of each type)\n| %s |\n|%s\n" % [" | ".join(heads), "---|".repeat(heads.size())]
	var html := "<h2>Paying and not paying</h2><p>The middle player of each type, from the first level until they left. Money is in the game's own price tags. This is not a sales forecast.</p><table><thead><tr><th>%s</th></tr></thead><tbody>" % "</th><th class=n>".join(heads)
	for s: String in order:
		var l: Array = types[s].values()
		var cells := [NAMES.get(s, s), "%d" % _mid(l, "passed"), "%.1f" % _mid(l.map(func(t: Dictionary) -> Dictionary: return {"v": float(t.tries) / t.levels.size()}), "v"),
			"%.1f" % (_mid(l, "waited") / 3600.0), "%d" % _mid(l, "ads"), "%.2f" % _mid(l, "spent"), "%d of %d" % [l.filter(func(t: Dictionary) -> bool: return t.spent > 0.0).size(), l.size()], "%d" % _mid(l, "coins")]
		md += "| %s |\n" % " | ".join(cells)
		html += "<tr><th>%s</th><td class=n>%s</td></tr>" % [str(cells[0]).xml_escape(), "</td><td class=n>".join(cells.slice(1))]
	html += "</tbody></table><h2>What the shop sold</h2><table><thead><tr><th>Offer</th><th class=n>Times bought</th></tr></thead><tbody>"
	md += "\n## Shop (times bought)\n"
	var ids: Array = sold.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return sold[a] > sold[b] if sold[a] != sold[b] else a < b)
	for id: String in ids:
		html += "<tr><th translate=no>%s</th><td class=n>%d</td></tr>" % [id.xml_escape(), sold[id]]
	md += ", ".join(ids.slice(0, 12).map(func(id: String) -> String: return "%s %d" % [id, sold[id]])) + "\n"
	out.md = md
	out.html = html + "</tbody></table>"
	return out

const NAMES := {"free": "Never pays", "ads": "Watches ads", "small": "Pays a little", "big": "Pays a lot"}

static func _place(s: String) -> int:
	var i := NAMES.keys().find(s)
	return i if i >= 0 else 99

static func _mid(l: Array, key: String) -> float:
	var v := l.map(func(t: Dictionary) -> float: return float(t[key]))
	v.sort()
	return (v[(v.size() - 1) / 2] + v[v.size() / 2]) / 2.0

static func _add(d: Dictionary, k: String, n := 1) -> void:
	d[k] = int(d.get(k, 0)) + n

static func _rank(p: String) -> int:
	var i := ["novice", "impatient", "expert"].find(p)
	return i if i >= 0 else 99

static func _title(t: Dictionary) -> String:
	return "Level %d" % (t.level + 1) + ("" if t.name in ["", str(t.level), str(t.level + 1), "Level %d" % (t.level + 1)] else " (%s)" % t.name)

static func _passed(t: Dictionary, p: String) -> String:
	return "%d/%d" % [t.passed[p], t.players[p].size()] if t.players.has(p) else "-"

static func _main(d: Dictionary) -> String:
	var best := ""
	for k: String in d:
		if k != "" and (best == "" or d[k] > d[best]):
			best = k
	return best

static func _save(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()

const PAGE := """<!DOCTYPE html><html lang=en><meta charset=utf-8><meta name=viewport content="width=device-width"><title>Botcrowd report</title><style>
:root{color-scheme:light dark;--bg:light-dark(#fff,#171a1d);--ink:light-dark(#15181b,#eef1f3);--mut:light-dark(#56606a,#a7b0b8);--line:light-dark(#dde2e6,#343b42);--hot:light-dark(#d9210f,#ff5a4a)}
body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.5 system-ui,sans-serif}main{max-width:1040px;margin:auto;padding:32px 16px}h1{margin:0 0 4px;font-size:32px}h2{margin:32px 0 8px;font-size:20px}p,li{max-width:72ch}p{margin:0 0 12px;color:var(--mut)}ul{margin:0;padding-left:20px}
table{border-collapse:collapse;width:100%%;font-size:14px}th,td{text-align:left;padding:4px 8px 4px 0;font-weight:400}thead th{color:var(--mut);border-bottom:1px solid var(--line)}.n{text-align:right;font-variant-numeric:tabular-nums}.s{width:55%%}.s div{display:grid;grid-template-columns:repeat(20,1fr);gap:2px}.s i{height:18px;background:color-mix(in oklab,var(--hot) calc(var(--v)*100%%),var(--line))}
.crowd{overflow-x:auto}.crowd td,.crowd th{padding:2px 6px 2px 0;white-space:nowrap}.crowd td{text-align:center}.crowd thead th{text-align:center;vertical-align:bottom;max-width:84px;white-space:normal}.crowd a{display:flex;justify-content:center;align-items:center;gap:2px;text-decoration:none;color:var(--mut)}.crowd svg{margin:0}.who{color:var(--mut)}
details{border-top:1px solid var(--line);padding:8px 0}summary{cursor:pointer;display:flex;gap:12px;align-items:center}summary svg{flex:none}details ol{list-style:none;margin:8px 0 8px 44px;padding:0}details li{display:grid;grid-template-columns:minmax(120px,190px) 1fr;gap:12px;padding:3px 0;font-size:14px}details li span{color:var(--mut)}q{quotes:none}.why i{display:inline-block;height:12px}.why td.b{width:50%%}
</style><main><h1>Botcrowd report</h1><p>%s</p><h2>Worth a look</h2>%s<h2>Problems</h2>%s<h2>Levels, hardest first</h2><p>%sNumbers are players who finished, out of all who tried.</p><table><thead><tr><th>Level</th><th>%s</th>%s<th class=n>Losses</th></tr></thead><tbody>%s</tbody></table>%s
<h2>How far to trust this</h2><p>These are simulated players with reaction times and patience set by hand, not measured from real people. Use the report to decide where to look, then play that spot yourself. A surprising result can also be a flaw in the bot.</p></main></html>
"""
