extends RefCounted
## Writes the page of briefs.gd: every brief with its state, its clips on a time line, and all sizes drawn to scale.

const Files := preload("brief_files.gd")
const Words := preload("words.gd")
const NAMES := {"character": "Characters", "animation": "Animations", "map": "Maps", "prop": "Props and map pieces", "screen": "Screens", "effect": "Effects", "sound": "Sounds"}
const STYLE := """
:root{--bg:#f6f4ef;--card:#fff;--ink:#24211c;--soft:#6d675c;--line:#dfd9cc;--good:#2f7d4f;--bad:#b3372b;--mark:#c98a1b}
@media(prefers-color-scheme:dark){:root{--bg:#1c1a17;--card:#26231f;--ink:#eee8dc;--soft:#a89f8f;--line:#3b362f;--good:#6fc28f;--bad:#ef8375;--mark:#e6b04f}}
body{background:var(--bg);color:var(--ink);font:16px/1.5 system-ui,sans-serif;max-width:1000px;margin:0 auto;padding:32px 20px}
h1{font-size:30px;margin:0}h2{font-size:20px;margin:40px 0 12px}h3{font-size:17px;margin:0}p{margin:6px 0}.soft{color:var(--soft)}
.cards{display:grid;grid-template-columns:repeat(auto-fill,minmax(300px,1fr));gap:14px}
.card{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:14px 16px;overflow-wrap:anywhere}
.wide{grid-column:1/-1}.wide svg{max-width:480px}.card img{width:100%;border-radius:6px;margin-top:8px}.head{display:flex;justify-content:space-between;gap:8px;align-items:baseline}
.state{font-size:13px;font-weight:600;white-space:nowrap}.good{color:var(--good)}.bad{color:var(--bad)}
.say{font-size:14px;border-left:3px solid var(--line);padding-left:9px;margin:8px 0}.say.problem{border-color:var(--bad)}
.facts{font-size:13px;color:var(--soft)}table{border-collapse:collapse;width:100%}td{border-top:1px solid var(--line);padding:6px 10px 6px 0;vertical-align:top}
td:first-child{text-align:right;white-space:nowrap;font-weight:600;font-variant-numeric:tabular-nums}
.swatch{display:inline-block;margin:0 14px 10px 0;font-size:13px}.swatch i{display:block;width:84px;height:48px;border-radius:8px;border:1px solid var(--line)}
svg{width:100%;height:auto;display:block}svg text{fill:var(--soft);font:12px system-ui,sans-serif}
"""

static var _words := {}

## The label in the language of the person, English if there is none.
static func _t(text: String) -> String:
	return str(_words[text]) if _words.has(text) else Words.say(text, _words)

static func _e(value: Variant) -> String:
	return str(value).xml_escape(true)

static func _n(value: float) -> String:
	return str(snappedf(value, 0.01)) if absf(value) < 100 else str(int(roundf(value)))

static func html(numbers: Dictionary, derived: Dictionary, items: Dictionary, general: Array) -> String:
	_words = Words.of(str(numbers.get("language", "en"))).duplicate()
	var own := Files.of(numbers, "words")
	_words.merge(own, true)
	var problems := general.filter(func(g: Array) -> bool: return g[0] == "problem").size()
	var due := 0
	var here := 0
	for item: Dictionary in items.values():
		problems += item.found.filter(func(g: Array) -> bool: return g[0] == "problem").size()
		due += int(item.spec.has("file"))
		here += int(item.measured.get("here", false) and item.spec.has("file"))
	var body := "<h1>%s</h1><p class=soft>%s: %d · %s: %d / %d · <b class=%s>%s</b></p>" % [_e(numbers.get("game", "Briefs")), _e(_t("Briefs")), items.size(), _e(_t("Files delivered")), here, due, "bad" if problems else "good", "%s: %d" % [_e(_t("Problems")), problems] if problems else _e(_t("Everything fits together"))]
	for one: Array in general:
		body += "<p class='say %s'>%s</p>" % [one[0], _e(_t(one[1]))]
	body += _scale(numbers, derived, items)
	for kind: String in NAMES:
		var cards := ""
		for item: Dictionary in items.values():
			if item.kind == kind:
				cards += _card(item)
		if cards:
			body += "<h2>%s</h2><div class=cards>%s</div>" % [_e(_t(NAMES[kind])), cards]
	body += "<h2>%s</h2><table>" % _e(_t("What follows from the numbers"))
	for key: String in derived:
		body += "<tr><td>%s %s</td><td>%s</td></tr>" % [_n(derived[key][0]), _e(derived[key][1]), _e(_words.get("means " + key, _words.get(key, derived[key][2]) if own.has(key) else derived[key][2]))]
	body += "</table>"
	var palette := Files.of(numbers, "palette")
	if not palette.is_empty():
		body += "<h2>%s</h2>" % _e(_t("Palette"))
		for name_: String in palette:
			if Color.html_is_valid(str(palette[name_])):
				body += "<span class=swatch><i style='background:#%s'></i>%s<br>%s</span>" % [Color.html(palette[name_]).to_html(false), _e(name_), _e(palette[name_])]
	return "<!doctype html><html lang='%s'><meta charset=utf-8><meta name=viewport content='width=device-width'><title>%s</title><style>%s</style>%s" % [_e(numbers.get("language", "en")), _e(numbers.get("game", "Briefs")), STYLE, body]

static func _card(item: Dictionary) -> String:
	var bad: bool = item.found.any(func(g: Array) -> bool: return g[0] == "problem")
	var state := "brief" if not item.measured.get("here", false) else "delivered"
	var text := "<div class='card%s'><div class=head><h3>%s</h3><span class='state %s'>%s</span></div>" % [" wide" if item.kind == "animation" and not item.pictures.is_empty() else "", _e(item.id), "bad" if bad else ("good" if state == "delivered" else "soft"), _e(_t(state)) + (", " + _e(_t("with problems")) if bad else (", " + _e(_t("fits")) if state == "delivered" else ""))]
	if item.about:
		text += "<p class=soft>%s</p>" % _e(item.about)
	for picture: String in item.pictures:
		text += "<img src='%s' alt='%s'>" % [_e(picture), _e(item.id)]
	var facts := PackedStringArray()
	for key: String in item.measured:
		if key != "here":
			facts.append("%s: %s" % [_e(key), _e(item.measured[key])])
	if not facts.is_empty():
		text += "<p class=facts>%s: %s</p>" % [_e(_t("Measured")), " · ".join(facts)]
	text += _clips(Files.list(item.spec, "clips"))
	for one: Array in item.found:
		text += "<p class='say %s'>%s</p>" % [one[0], _e(_t(one[1]))]
	return text + "</div>"

## One bar for each clip, with a mark where something happens.
static func _clips(clips: Array) -> String:
	var longest := 0.0
	for clip: Variant in clips:
		if clip is Dictionary:
			longest = maxf(longest, Files.num(clip, "seconds"))
	if longest <= 0:
		return ""
	var text := ""
	var y := 0
	for clip: Variant in clips:
		if not clip is Dictionary:
			continue
		var events := Files.of(clip, "events")
		text += "<text x=0 y=%d>%s</text><text x=300 y=%d text-anchor=end>%s s%s</text>" % [y + 11, _e(clip.get("name", "")), y + 11, _n(Files.num(clip, "seconds")), ", " + _e(_t("repeats")) if clip.get("loop", false) else ""]
		text += "<rect x=0 y=%d width=%.1f height=6 rx=3 fill='var(--line)'/>" % [y + 16, Files.num(clip, "seconds") / longest * 300]
		y += 28
		var said := PackedStringArray()
		for event: String in events:
			text += "<rect x=%.1f y=%d width=3 height=12 rx=1 fill='var(--mark)'/>" % [clampf(Files.num(events, event) / longest * 300, 0, 297), y - 15]
			said.append("%s %s" % [event, _n(Files.num(events, event))])
		text += "<text x=0 y=%d>%s</text>" % [y + 7, _e(" · ".join(said))]
		if not events.is_empty():
			y += 14
		y += 4
	return "<svg viewBox='0 0 300 %d' style='margin-top:10px'>%s</svg>" % [y + 2, text]

## Everybody next to each other, in the frame of the camera, with the jump of the player.
static func _scale(numbers: Dictionary, derived: Dictionary, items: Dictionary) -> String:
	var shown := Files.num(Files.of(numbers, "camera"), "height_shown")
	var screen: Array = Files.list(numbers, "screen")
	if shown <= 0 or screen.size() != 2 or numbers.get("view", "") == "board":
		return ""
	var tall := 420.0 if float(screen[1]) > float(screen[0]) else 340.0
	var per := tall / shown
	var wide := tall * float(screen[0]) / float(screen[1])
	var u: String = "m" if numbers.get("dimension", "") == "3d" else "px"
	var floor_ := tall * 0.8
	var x := 16.0
	var text := "<rect x=1 y=1 width=%.0f height=%.0f rx=14 fill='var(--card)' stroke='var(--soft)' stroke-width=2 />" % [wide, tall]
	var palette := Files.of(numbers, "palette")
	var hero: String = "#" + Color.html(palette.hero).to_html(false) if Color.html_is_valid(str(palette.get("hero", ""))) else "var(--mark)"
	var end := 0.0
	if numbers.view != "top" and derived.has("gap"):
		var gap: float = derived.gap[0] * per
		var high := Files.num(Files.of(numbers, "player"), "jump_height") * per
		var left := maxf(16.0, (wide - gap) * 0.5)
		text += "<path d='M1 %.0fH%.0fM%.0f %.0fH%.0f' stroke='var(--soft)' stroke-width=3 fill=none />" % [floor_, left, minf(left + gap, wide), floor_, wide]
		text += "<path d='M%.0f %.0fQ%.0f %.0f %.0f %.0f' stroke='var(--mark)' stroke-width=2 stroke-dasharray='6 5' fill=none />" % [left, floor_, left + gap / 2, floor_ - high * 2, left + gap, floor_]
		text += "<text x=%.0f y=%.0f text-anchor=middle>%s %s %s</text>" % [left + gap / 2, floor_ + 18, _e(_t("easy gap")), _n(derived.gap[0]), u]
		end = left + gap + 24
		x = maxf(12.0, left - Files.num(Files.of(numbers, "player"), "width") * per - 4)
	elif numbers.view != "top":
		text += "<path d='M1 %.0fH%.0f' stroke='var(--soft)' stroke-width=3 />" % [floor_, wide]
	end = maxf(end, x + Files.num(Files.of(numbers, "player"), "width") * per + 90)
	for item: Dictionary in items.values():
		var h := Files.num(item.spec, "height") * per
		if item.kind != "character" or h <= 0:
			continue
		var w := Files.num(item.spec, "width", Files.num(item.spec, "height") * 0.4) * per
		var is_player: bool = item.spec.get("role", "") == "player"
		var at := x if is_player else end
		text += "<rect x=%.1f y=%.1f width=%.1f height=%.1f rx=%.1f fill='%s'/>" % [at, floor_ - h, w, h, w * 0.3, hero if is_player else "var(--soft)"]
		if is_player:
			text += "<text x=%.1f y=%.1f text-anchor=middle>%s %s %s</text>" % [maxf(at + w / 2, 60), floor_ - h - 6, _e(item.id), _n(item.spec.height), u]
		else:
			text += "<text x=%.1f y=%.1f>%s</text>" % [at, floor_ + 18, _e(item.id)]
			end += maxf(w, 7.0 * str(item.id).length()) + 16
	return "<h2>%s</h2><div class=card style='%s'><svg viewBox='0 0 %.0f %.0f'>%s</svg></div>" % [_e(_t("To scale, inside the screen")), "max-width:420px" if wide < 500 else "", maxf(end, wide + 2), tall + 2, text]
