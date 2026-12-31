extends RefCounted
## Writes the page of journey.gd: the first minutes, all screens with their ways, a week of play, and what was found.

const Words := preload("brief_words.gd")
const Look := preload("brief_page.gd")

static var _words := {}

static func _t(text: String) -> String:
	return str(_words.get(text, text)).xml_escape(true)

## What the person calls the screen, or our word for it in their language.
static func _name(id: String, one: Dictionary) -> String:
	return _e(one.name) if one.has("name") else _t("screen " + id if _words.has("screen " + id) else id)

static func _plain(j: Dictionary, what: String) -> String:
	return _name(what, j.screens[what]) if j.get("screens") is Dictionary and j.screens.has(what) else what

static func _e(value: Variant) -> String:
	return str(value).xml_escape(true)

static func html(j: Dictionary, found: Array, week: Dictionary, money: Array) -> String:
	var lang := str(j.get("language", "en"))
	_words = Words.ALL.get(lang, {}).duplicate()
	if j.get("words") is Dictionary:
		_words.merge(j.words, true)
	var body := "<h1>%s</h1><p class=soft>%s</p>" % [_e(j.get("game", "")), _e(j.get("genre", ""))]
	if j.get("first_minutes") is Array and not j.first_minutes.is_empty():
		body += "<h2>%s</h2><div class=card>%s</div>" % [_t("The first minutes"), _line(j.first_minutes)]
	if j.get("screens") is Dictionary:
		body += "<h2>%s</h2><div class=card style='overflow-x:auto'>%s</div>" % [_t("Screens"), _map(j.screens)]
	body += "<h2>%s</h2><div class=card style='overflow-x:auto'><table class=week style='min-width:820px'><tr>" % _t("A week, played")
	for head: String in ["", "visits", "rounds", "minutes", "full-screen ads", "ads they chose", "something new waits", "opens"]:
		body += "<th>%s</th>" % _t(head)
	body += "</tr>"
	for who: String in week:
		var w: Dictionary = week[who]
		body += "<tr><td>%s</td><td>%d</td><td>%d</td><td>%d</td><td>%d</td><td>%.1f</td><td>%d / %d</td><td>%s</td></tr>" % [_t(who), w.visits, w.rounds, roundi(w.minutes), w.full, w.chosen, w.ready, w.visits, _e(", ".join(PackedStringArray(w.log.map(func(x: Array) -> String: return "%s (%d)" % [_plain(j, x[1]), x[0]]))))]
	body += "</table><p class=soft>%s</p></div>" % _t("These players are guesses. They show what the plan does to them, not how many people will stay.")
	if not found.is_empty() and lang == "en":   # they are written for the one who plans, in English
		body += "<h2>%s</h2>" % _t("What to look at")
		for one: Array in found:
			body += "<p class='say %s'>%s</p>" % [one[0], _e(one[1])]
	if not Dictionary(j.get("assume", {})).is_empty():
		for line: String in money:
			body += "<p class=soft>%s</p>" % _e(line.strip_edges())
	return "<!doctype html><html lang='%s'><meta charset=utf-8><meta name=viewport content='width=device-width'><title>%s</title><style>%s.week td,.week th{text-align:right;padding:7px 12px;font-weight:400;white-space:nowrap}.week td:last-child{min-width:240px}.box{box-sizing:border-box;height:100%%;padding:8px 10px;display:flex;flex-direction:column;font:12px/1.2 system-ui,sans-serif;overflow-wrap:anywhere}.box b{font-size:14px}.box span{color:var(--soft);margin-top:2px}.box i{margin-top:auto;background:var(--mark);color:#1b1712;border-radius:7px;padding:5px;text-align:center;font-style:normal;font-weight:600}.week td:first-child{min-width:130px}.week td:first-child,.week td:last-child,.week th:last-child{text-align:left;white-space:normal}.week th{font-size:13px;color:var(--soft)}</style>%s" % [lang, _e(j.get("game", "")), Look.STYLE, body]

## One line of time, with the moment of the first play marked.
static func _line(points: Array) -> String:
	var text := ""
	var y := 14
	for x: Variant in points:
		if not x is Dictionary:
			continue
		var play: bool = x.get("play", false)
		text += "<circle cx=62 cy=%d r=%d fill='var(%s)'/>" % [y, 7 if play else 4, "--good" if play else "--soft"]
		text += "<text x=46 y=%d text-anchor=end>%s</text><text x=80 y=%d style='fill:var(--ink);font-size:14px'>%s</text>" % [y + 4, "%d:%02d" % [int(x.get("at", 0)) / 60, int(x.get("at", 0)) % 60], y + 5, _e(x.get("what", ""))]
		y += 28
	return "<svg viewBox='0 0 760 %d'><path d='M62 14V%d' stroke='var(--line)' stroke-width=2 />%s</svg>" % [y, y - 28, text]

## Screens as small phones. Columns are touches from the start.
static func _map(screens: Dictionary) -> String:
	var columns := {}
	for id: String in screens:
		var at := int(screens[id].get("steps", 0))
		columns[at] = columns.get(at, []) + [id]
	var place := {}
	var tall := 0.0
	for at: int in columns:
		for i in columns[at].size():
			place[columns[at][i]] = Vector2(16 + at * 210, 16 + i * 128)
			tall = maxf(tall, 16 + i * 128 + 118)
	var ways := ""
	var boxes := ""
	for id: String in screens:
		var a: Vector2 = place[id]
		for to: Variant in (screens[id].leads_to if screens[id].get("leads_to") is Array else []):
			if place.has(to) and place[to].x > a.x:   # ways back would only be noise
				var b: Vector2 = place[to]
				ways += "<path d='M%.0f %.0fC%.0f %.0f %.0f %.0f %.0f %.0f' stroke='var(--mark)' stroke-width=2 fill=none marker-end='url(#a)'/>" % [a.x + 150, a.y + 50, a.x + 180, a.y + 50, b.x - 30, b.y + 50, b.x - 5, b.y + 50]
		boxes += "<rect x=%.0f y=%.0f width=150 height=112 rx=12 fill='var(--bg)' stroke='var(%s)' stroke-width=%s />" % [a.x, a.y, "--good" if screens[id].get("start", false) else "--line", "3" if screens[id].get("start", false) else "2"]
		boxes += "<foreignObject x=%.0f y=%.0f width=150 height=112><div xmlns='http://www.w3.org/1999/xhtml' class=box><b>%s</b><span>%s</span>%s</div></foreignObject>" % [a.x, a.y, _name(id, screens[id]), _e(screens[id].get("for", "")), "<i>%s</i>" % _e(screens[id].main) if screens[id].get("main") else ""]
	var wide := 16 + columns.size() * 210
	return "<svg viewBox='0 0 %d %.0f' style='min-width:%dpx;max-width:%dpx'><defs><marker id=a viewBox='0 0 8 8' refX=7 refY=4 markerWidth=7 markerHeight=7 orient=auto><path d='M0 0L8 4L0 8z' fill='var(--mark)'/></marker></defs>%s%s</svg>" % [wide, tall + 8, mini(wide, 620), wide, ways, boxes]
