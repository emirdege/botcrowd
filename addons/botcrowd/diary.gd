extends RefCounted
## Turns what each bot measured into its diary: what it saw, how it felt, why it left. No AI model writes these lines.
## Every sentence is filled with numbers from the run. The mood follows the rules below and nothing else.

const NAMES := ["Ada", "Bora", "Cleo", "Deniz", "Emil", "Fay", "Goran", "Hana", "Ivo", "June", "Kaan", "Lola", "Milo", "Nora", "Omar", "Pia", "Quinn", "Rosa", "Sami", "Tess", "Umut", "Vera", "Wim", "Zoe"]
const START := 70.0
const WIN := 10.0          # and RELIEF more after three losses or more
const RELIEF := 12.0
const AGAIN := 0.5         # a loss at the same spot as the last one hurts this much more
const FURTHER := 0.5       # a loss further on than ever before hurts this much less
const LEAVE := 5.0         # below this the player would leave
const EASY := 4.0          # every level won at the first try after the third in a row costs this much
const STUCK := 20.0        # an attempt that neither ends nor goes on
const RULES := "Every player starts at %d of 100. A level won gives %d points, and %d more after three losses. A loss costs 65 points divided by the patience of the player: 9 losses for a novice, 4 for an impatient one, 25 for an expert. It costs half as much again at the same spot as the losses before it. Otherwise, from the second loss on, it costs half as much if the player got further than ever. An attempt that never ends costs %d. A long row of levels won at the first try gives nothing any more: from the fourth on, each costs %d for boredom. Below %d the player would leave, and the diary ends there, although the test itself went on. The rules are our own guess. Compare moods, do not read them as real feelings."
const WHY := {"unseen": "thought their way was safe until it happened", "late": "saw it when it was already too late", "trapped": "got into a place without a way out", "slip": "still had a way out, but did not make it"}
const HELP := {
	"unseen": "Either the danger shows too late, or a hand that is a little off is enough to lose. Try the level yourself before you change it.",
	"late": "Show it earlier, slow down before it or make more room. If experts lose here too, check that it can be passed at all.",
	"trapped": "The mistake was made before this spot. Look at what leads into it.",
	"slip": "Make the gap wider or the controls softer. If experts lose this way too, check the adapter.",
}
const COLOR := {"unseen": "#8b5cf6", "late": "#e5484d", "trapped": "#f59e0b", "slip": "#3b82f6"}

## order: levels, hardest first. title: turns a level number into its name.
## old: the rows of an earlier run to compare with, or nothing.
static func write(rows: Array, realtime: bool, journey: bool, order: Array, title: Callable, old: Array) -> Dictionary:
	var out := {"facts": [] as Array[String], "md": "", "html": "", "crowd": ""}
	var people := _people(rows, realtime)
	if people.is_empty():
		return out
	for one: Dictionary in people:
		_live(one, realtime, journey)
	var then := {}
	for one: Dictionary in _people(old, realtime):
		_live(one, realtime, journey)
		then[one.id] = one
	var html := ""
	var crowd := ""
	var md := ""
	if realtime:
		var why := _why(rows, order, title)
		out.facts = why.facts
		html += why.html
		md += why.md
	var levels: Array = order.slice(0, 14)
	levels.sort()
	crowd += "<h2>The crowd</h2><p>One line for each player, one face for each level: how the player felt when leaving it. The number is the losses there. Press a face to read the diary.%s%s</p>" % ["" if journey else " In this run each level is a new start for everybody, so nobody is tired or proud from the level before.", " Only the %d hardest levels are shown." % levels.size() if order.size() > levels.size() else ""]
	crowd += "<div class=crowd><table><thead><tr><th></th>%s<th>%s</th></tr></thead><tbody>" % ["".join(levels.map(func(l: int) -> String: return "<th>%s</th>" % str(title.call(l)).xml_escape())), "In the end" if journey else "Losses"]
	for i in people.size():
		var one: Dictionary = people[i]
		crowd += "<tr><th translate=no>%s <span class=who>%s</span></th>" % [one.name, one.kind]
		for l: int in levels:
			var was := ""
			if then.has(one.id) and then[one.id].levels.has(l):
				was = _face(then[one.id].levels[l].mood, then[one.id].levels[l].losses, "before: %s, %s" % [one.name, title.call(l)]) + "<span>→</span>"
			var now := _face(one.levels[l].mood, one.levels[l].losses, "%s, %s" % [one.name, title.call(l)]) if one.levels.has(l) else "<b title='did not get here this time'>–</b>" if was != "" else ""
			crowd += "<td>%s</td>" % ("<a href='#p%d'>%s%s</a>" % [i, was, now] if now != "" else "")
		var end := "left at %s" % title.call(one.left) if one.left >= 0 else "stayed"
		if not journey:
			end = ("%d → " % _sum(then[one.id]) if then.has(one.id) else "") + str(_sum(one))
		crowd += "<td>%s</td></tr>" % end.xml_escape()
	crowd += "</tbody></table></div>"
	html += "<h2>Diaries</h2><p>Written by fixed rules from what was measured, for up to 8 players of each kind. %s</p>" % (RULES % [START, WIN, RELIEF, STUCK, EASY, LEAVE])
	for i in people.size():
		var one: Dictionary = people[i]
		html += "<details id=p%d><summary>%s<b translate=no>%s</b> <span class=who>%s</span>%s<span>%s</span></summary><ol>" % [i, _face(one.mood, 0, one.name), one.name, one.kind, _curve(one.curve), _short(one, title, journey).xml_escape()]
		var last := -1
		for e: Dictionary in one.events:
			html += "<li><span>%s</span><q>%s</q></li>" % [str(title.call(e.level)).xml_escape() if e.level != last else "", str(e.thought).xml_escape()]
			last = e.level
		html += "</ol></details>"
	html += "<script>addEventListener('hashchange',o);function o(){let d=document.querySelector(location.hash||'x');if(d){d.open=true;d.scrollIntoView()}}o()</script>"
	# For Claude: the few players whose way through the game says most.
	md += "\n## Diaries (one of each kind, the unhappiest first)\nWritten by rules from measured events, not by a person. Mood 0 to 100.\n"
	var told := {}
	var sad := people.duplicate()
	sad.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.low < b.low)
	for one: Dictionary in sad:
		if told.has(one.kind) or told.size() >= 6:
			continue
		told[one.kind] = true
		md += "- **%s, %s**: %s\n" % [one.name, one.kind, _short(one, title, journey)]
		var worst: Array = one.events.filter(func(e: Dictionary) -> bool: return e.level == one.low_at)
		for e: Dictionary in worst.slice(-4):
			md += "  - %s: \"%s\" (mood %d)\n" % [title.call(e.level), e.thought, e.mood]
	out.html = html
	out.crowd = crowd
	out.md = md
	return out

## Up to 8 players of each kind, with their attempts in order: {"name", "kind", "p", "tries": [{level, won, ...}]}
static func _people(rows: Array, realtime: bool) -> Array:
	var by := {}
	for r: Dictionary in rows:
		if int(r.player) >= 8 or r.persona == "machine":
			continue
		var id := "%s/%s/%03d" % [r.persona, r.get("spender", ""), int(r.player)]
		var one: Dictionary = by.get_or_add(id, {"id": id, "persona": r.persona, "spender": r.get("spender", ""), "nr": int(r.player), "tries": [], "quit": {}})
		if realtime:
			one.tries.append({"level": int(r.level), "won": r.result == "won", "lost": r.result == "lost", "at": float(r.progress), "r": r})
		else:
			for t: Dictionary in r.get("tries", []):
				one.tries.append({"level": int(r.level), "won": t.won, "lost": not t.won, "at": -1.0, "r": t})
		if str(r.get("quit", "")) != "":
			one.quit = {"level": int(r.level), "why": r.quit}
	var keys: Array = by.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		var x := ["novice", "impatient", "expert"].find(by[a].persona)
		var y := ["novice", "impatient", "expert"].find(by[b].persona)
		return a < b if x == y else x < y)
	var list: Array = []
	var pays := {"free": "never pays", "ads": "watches ads", "small": "pays a little", "big": "pays a lot"}
	for key: String in keys:
		var one: Dictionary = by[key]
		# The same player keeps the name from run to run, and with every spending type.
		var place := ["novice", "impatient", "expert"].find(one.persona)
		one.name = NAMES[place * 8 + one.nr] if place >= 0 else "%s %d" % [str(one.persona).capitalize(), one.nr + 1]
		one.kind = one.persona + (", " + pays.get(one.spender, one.spender) if one.spender != "" else "")
		# Attempts of one level belong together and levels in order, whichever worker wrote them first.
		var sorted: Array = []
		for i in one.tries.size():
			sorted.append([one.tries[i].level, i, one.tries[i]])
		sorted.sort_custom(func(a: Array, b: Array) -> bool: return a[1] < b[1] if a[0] == b[0] else a[0] < b[0])
		one.tries = sorted.map(func(s: Array) -> Dictionary: return s[2])
		if not one.tries.is_empty():
			list.append(one)
	return list

## Goes through the attempts, keeps the mood and writes a thought for each.
static func _live(one: Dictionary, realtime: bool, journey: bool) -> void:
	var patience: float = BotcrowdPersonas.ALL.get(one.persona, {"patience": 9.0}).patience
	var eyes: Dictionary = BotcrowdPersonas.REALTIME.get(one.persona, BotcrowdPersonas.REALTIME.novice)
	var mood := START
	var easy := 0
	var level := -1
	var losses := 0
	var best := 0.0
	var spot := -1.0          # where the losses at the same place began
	var same := 1
	var last_reason := ""
	one.events = []
	one.levels = {}
	one.curve = PackedFloat32Array([mood])
	one.left = -1
	one.low = mood
	one.low_at = one.tries[0].level
	for t: Dictionary in one.tries:
		if one.left >= 0 and (journey or one.left == t.level):
			continue
		if t.level != level:
			level = t.level
			if not journey:
				mood = START
				easy = 0
				one.curve.append(mood)
			losses = 0
			best = 0.0
			spot = -1.0
			same = 1
			last_reason = ""
		var thought := ""
		if t.won:
			mood += WIN + (RELIEF if losses >= 3 else 0.0)
			easy = easy + 1 if losses == 0 else 0
			if easy > 3:
				mood -= WIN + EASY
			thought = _won(losses, easy, int(t.r.get("scares", 0)), t.r)
		elif t.lost:
			easy = 0
			losses += 1
			var reason := str(t.r.get("reason", ""))
			var again: bool = absf(t.at - spot) < 0.04 if realtime else reason != "" and reason == last_reason
			same = same + 1 if again else 1
			var cost := 65.0 / patience
			if again:
				cost *= 1.0 + AGAIN
			elif realtime and t.at > best + 0.03 and losses > 1:
				cost *= FURTHER
			mood -= cost
			thought = _lost(t, realtime, eyes, same, losses, best, reason)
			best = maxf(best, t.at)
			spot = spot if again else t.at
			last_reason = reason
		else:
			thought = "Nothing happens any more. Is it broken? (%s)" % t.r.get("result", "")
			mood -= STUCK
		mood = clampf(mood, 0.0, 100.0)
		if mood < LEAVE and one.quit.is_empty():
			one.left = level
			thought += " That is enough, I would stop playing."
		if mood < one.low:
			one.low = mood
			one.low_at = level
		one.curve.append(mood)
		if same >= 4 and t.lost and one.events[-1].level == level:
			one.events.pop_back()   # the same thing again: one line is enough
		one.events.append({"level": level, "thought": thought, "mood": mood})
		one.levels[level] = {"mood": mood, "losses": losses}
	if not one.quit.is_empty():
		one.left = one.quit.level
		one.events.append({"level": one.left, "thought": "No lives left, and I do not want to wait. I am gone." if one.quit.why == "no_lives" else "I have lost too often here. I am gone." if not realtime else "The run ends here: this was the last loss that losses= allows.", "mood": mood})
	one.mood = mood

static func _won(losses: int, easy: int, scares: int, r: Dictionary) -> String:
	var text := "Won at the first try." if losses == 0 else "Finally! It took %d tries." % (losses + 1) if losses >= 3 else "Won at try %d." % (losses + 1)
	if easy > 3:
		text += " %d in a row now. I am waiting for something new." % easy
	elif scares >= 2:
		text += " I saw trouble coming %d times and got around it." % scares
	elif int(r.get("hint", 0)) > 0:
		text += " But a hint did part of it."
	return text

static func _lost(t: Dictionary, realtime: bool, eyes: Dictionary, same: int, losses: int, best: float, reason: String) -> String:
	if not realtime:
		var sure := int(float(t.r.get("sure", 0.0)) * 100.0)
		reason = reason.to_lower().replace("_", " ")
		var text := "I was %d%% sure, and it was wrong: %s." % [sure, reason if reason != "" else "lost"] if sure >= 70 else "I had no good idea (%d%% sure) and tried anyway: %s." % [sure, reason if reason != "" else "lost"]
		return text + (" The same thing %d times now." % same if same >= 3 else "")
	var where := "%s at %d%%" % [reason.capitalize() if reason != "" else "Lost", roundi(t.at * 100.0)]
	var text := where + ". "
	match cause(t.r, eyes):
		"unseen": text += "I thought I was safe."
		"late":
			if float(t.r.warned) <= float(eyes.reaction):
				text += "I saw it %.2f s before. My hands need %.2f s." % [t.r.warned, eyes.reaction]
			else:
				text += "When I saw it, %.1f s before, it was already too late." % t.r.warned
		"trapped": text += "I steered into a place with no way out."
		"slip": text += "There was still a way out. I did not make it."
	if same >= 3:
		text += " The same spot, %d times in a row." % same
	elif losses > 1 and t.at > best + 0.03:
		text += " But further than ever."
	elif t.at >= 0.85:
		text += " So close!"
	return text.strip_edges()

## Why this attempt was lost, or "" if the adapter cannot look ahead.
static func cause(r: Dictionary, eyes: Dictionary) -> String:
	if not r.has("scares"):
		return ""
	if not r.has("warned"):
		return "unseen"
	# Too short for the hand, or lost from the first moment this player could see it.
	if float(r.warned) <= float(eyes.reaction) or not r.way_out and float(r.warned) >= float(eyes.lookahead) - 0.15:
		return "late"
	return "slip" if r.way_out else "trapped"

static func _why(rows: Array, order: Array, title: Callable) -> Dictionary:
	var out := {"facts": [] as Array[String], "md": "", "html": ""}
	var by := {}
	for r: Dictionary in rows:
		if r.get("result", "") != "lost" or not BotcrowdPersonas.REALTIME.has(r.persona):
			continue
		var c := cause(r, BotcrowdPersonas.REALTIME[r.persona])
		if c != "":
			var level: Dictionary = by.get_or_add(int(r.level), {})
			var who: Dictionary = level.get_or_add(r.persona, {})
			who[c] = int(who.get(c, 0)) + 1
	if by.is_empty():
		return out
	out.html = "<h2>Why they lost</h2><p class=why>What the bots knew when they lost: %s.</p><table class=why><thead><tr><th>Level</th><th>Player</th><th>Losses</th><th class=n></th><th>What would help most of them</th></tr></thead><tbody>" % ", ".join(WHY.keys().map(func(k: String) -> String: return "<i style='width:12px;background:%s'></i> %s" % [COLOR[k], WHY[k]]))
	out.md = "\n## Why they lost\n| level | player | %s |\n|---|---|%s\n" % [" | ".join(WHY.values()), "---|".repeat(WHY.size())]
	for l: int in order.filter(func(x: int) -> bool: return by.has(x)).slice(0, 8):
		var all := {}
		var sum := 0
		var first := true
		for persona: String in ["novice", "impatient", "expert"] + by[l].keys().filter(func(k: String) -> bool: return not k in ["novice", "impatient", "expert"]):
			if not by[l].has(persona):
				continue
			var who: Dictionary = by[l][persona]
			var n: int = who.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
			var bar := ""
			var most := "unseen"
			for k: String in WHY:
				var here := int(who.get(k, 0))
				all[k] = int(all.get(k, 0)) + here
				if here > int(who.get(most, 0)):
					most = k
				bar += "<i style='width:%.1f%%;background:%s' title='%d %s'></i>" % [100.0 * here / n, COLOR[k], here, WHY[k]]
			sum += n
			out.html += "<tr><th>%s</th><td>%s</td><td class=b>%s</td><td class=n>%d</td><td>%s</td></tr>" % [str(title.call(l)).xml_escape() if first else "", persona, bar, n, HELP[most] if n >= 8 else "Too few losses to say"]
			out.md += "| %s | %s | %s |\n" % [title.call(l), persona, " | ".join(WHY.keys().map(func(k: String) -> String: return str(int(who.get(k, 0)))))]
			first = false
		if sum >= 8:
			for k: String in WHY:
				if all[k] >= sum * 0.6 and out.facts.size() < 3:
					out.facts.append("%s: in %d of %d losses the player %s. %s" % [title.call(l), all[k], sum, WHY[k], HELP[k]])
	out.html += "</tbody></table>"
	return out

static func _sum(one: Dictionary) -> int:
	return one.levels.values().reduce(func(n: int, l: Dictionary) -> int: return n + l.losses, 0)

static func _short(one: Dictionary, title: Callable, journey: bool) -> String:
	var text := "lowest at %s" % title.call(one.low_at) if one.low < START - 5.0 else "never really in trouble"
	if not journey:
		return text + (", would have stopped playing there" if one.low < LEAVE else "")
	return text + (", %s at %s" % ["left" if not one.quit.is_empty() else "would have left", title.call(one.left)] if one.left >= 0 else ", stayed to the end")

static func _color(mood: float) -> String:
	return "hsl(%d 65%% 62%%)" % int(lerpf(4.0, 130.0, mood / 100.0))

static func _face(mood: float, losses: int, label: String) -> String:
	var bend := (mood - 50.0) / 50.0 * 5.0
	var brow := "<path d='M8 9l5 2M24 9l-5 2' stroke='#222' stroke-width='1.6'/>" if mood < 30.0 else ""
	return "<svg width=32 height=32 viewBox='0 0 32 32' role=img aria-label='%s: mood %d, %d losses'><title>%s: mood %d, %d losses</title><circle cx=16 cy=16 r=14 fill='%s'/>%s<circle cx=11 cy=13 r=1.8 fill='#222'/><circle cx=21 cy=13 r=1.8 fill='#222'/><path d='M10 %.1fQ16 %.1f 22 %.1f' fill=none stroke='#222' stroke-width=2 stroke-linecap=round />%s</svg>" % [label.xml_escape(true), mood, losses, label.xml_escape(true), mood, losses, _color(mood), brow, 21.0 - bend * 0.3, 21.0 + bend, 21.0 - bend * 0.3, "<g transform='translate(25 26)'><circle r=6 fill='#222'/><text y=3 fill='#fff' font-size=9 text-anchor=middle>%d</text></g>" % losses if losses > 0 else ""]

static func _curve(moods: PackedFloat32Array) -> String:
	var points := PackedStringArray()
	for i in moods.size():
		points.append("%.1f,%.1f" % [120.0 * i / maxi(1, moods.size() - 1), 26.0 - moods[i] * 0.24])
	return "<svg width=124 height=28 viewBox='-2 0 124 28' aria-hidden=true><path d='M0 26H120' stroke='currentColor' opacity=.25 /><polyline points='%s' fill=none stroke='currentColor' stroke-width=1.6 /></svg>" % " ".join(points)
