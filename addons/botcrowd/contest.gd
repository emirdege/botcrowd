extends SceneTree
## Lets players of different skill try the same challenge many times and compares how each idea treats them.
## godot --headless --path . --script res://addons/botcrowd/contest.gd -- cards=res://library/puzzle/difficulty
##   tries=150   n=200 players for each skill   patience=12 losses in a row before a player leaves
##   seed=1      out=res://botcrowd_out/contest.md

const Cards := preload("cards.gd")
const Challenge := preload("challenge.gd")   # by path, so that it also works before the first import
## Skill on the first try, and how much practice can add. Guesses.
const PLAYERS := {"beginner": [0.30, 0.20], "regular": [0.45, 0.20], "expert": [0.65, 0.15]}
const PRACTICE := 80.0   # tries until about two thirds of that is learned

func _initialize() -> void:
	quit(_run())

func _run() -> int:
	var o := Cards.options({"cards": "res://library/puzzle/difficulty", "tries": "150", "n": "200", "patience": "12", "seed": "1", "out": "res://botcrowd_out/contest.md"})
	if int(o.tries) < 1 or int(o.n) < 1 or int(o.patience) < 1:
		printerr("BOTCROWD needs tries, n and patience of 1 or more")
		return 1
	var cards := Cards.models(o.cards)
	if cards.is_empty():
		return 1
	var lines: Array[String] = ["# %s tries each" % o.tries, "",
		"%s simulated players for each skill. They get better with practice and leave after %s losses in a row." % [o.n, o.patience], "",
		"| Model | Player | Wins in 10 tries | Close finishes | Longest losing run | Left early | Finished |",
		"|---|---|---|---|---|---|---|"]
	for card in cards:
		for who: String in PLAYERS:
			var all: Array[Dictionary] = []
			for i in int(o.n):
				all.append(_live(card.script, PLAYERS[who], int(o.tries), int(o.patience), hash([int(o.seed), i])))
			var mean := func(key: String) -> float:
				return all.reduce(func(sum: float, r: Dictionary) -> float: return sum + r[key], 0.0) / all.size()
			lines.append("| %s | %s | %.1f | %s | %.0f | %.0f%% | %.0f |" % [card.title, who, mean.call("won") * 10,
				"%.0f%%" % (mean.call("close") * 100) if all[0].close >= 0.0 else "",
				Cards.median(all.map(func(r: Dictionary) -> float: return r.streak)), mean.call("left") * 100,
				Cards.median(all.map(func(r: Dictionary) -> float: return r.cleared))])
	lines += ["", "The players and most numbers inside the models are guesses, so this shows the shape of each idea, not how a finished game will do. Put your own numbers in the models and run it again."]
	Cards.write(o.out, lines)
	return 0

func _live(script: GDScript, player: Array, tries: int, patience: int, seed_: int) -> Dictionary:
	var m: Challenge = script.new()
	m.rng.seed = seed_
	m.start()
	var won := 0
	var close := 0
	var knows_close := false
	var streak := 0
	var longest := 0
	var done := 0
	while done < tries and streak < patience:
		var r := m.play(player[0] + player[1] * (1.0 - exp(-done / PRACTICE)))
		done += 1
		won += int(r.won)
		knows_close = knows_close or r.has("close")
		close += int(r.get("close", false))
		streak = 0 if r.won else streak + 1
		longest = maxi(longest, streak)
	return {"won": float(won) / done, "close": float(close) / done if knows_close else -1.0, "streak": longest, "left": float(streak >= patience), "cleared": m.cleared}
