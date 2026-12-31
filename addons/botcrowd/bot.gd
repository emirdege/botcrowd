class_name BotcrowdBot
extends RefCounted
## One simulated player.

var a: BotcrowdAdapter
var p: Dictionary
var rng: RandomNumberGenerator
var wallet: BotcrowdSpender   # null when the game sells nothing or money is not tested
var sure := 0.0             # how good the last plan looked to this player, not how good it is
var failed := {}            # plans that already lost on this level
var locked: Array[int] = []  # moves shown by a hint; the bot trusts them


func _init(adapter: BotcrowdAdapter, persona: Dictionary, seed_: int) -> void:
	a = adapter
	p = persona
	rng = RandomNumberGenerator.new()
	rng.seed = seed_


## Plays one level until it is won or the bot gives up.
func play_level(level: int, max_losses: int) -> Dictionary:
	a.begin_level(level)
	if wallet:
		wallet.start_level()
		wallet.browse()
	failed.clear()
	locked = []
	var out := {"level": level, "won": false, "losses": 0, "hints": 0, "seconds": 0.0, "waits": 0, "waited": 0.0, "reasons": {}, "issues": [], "tries": [], "quit": ""}
	var plan: Array[int] = []
	var limit := max_losses if max_losses > 0 else maxi(1, int(round(p["patience"] * rng.randf_range(0.5, 1.5))))
	var hint_at: int = p["hint_after"]
	var made := 0      # moves in a game that is played one move at a time
	while true:
		var wait := a.blocked_for()
		if wait > 0.0 and wallet and wallet.want("lives", 1.0):
			continue
		if wait > 0.0:
			out["waits"] += 1
			if max_losses <= 0 and rng.randf() > p["wait_ok"]:
				out["quit"] = "no_lives"
				return out
			out["waited"] += wait
			a.pass_time(wait)
		if out["losses"] >= hint_at:
			var h = a.hint(plan)
			if h == null and wallet:
				var pressure := clampf(float(out["losses"]) / limit, 0.2, 1.0)
				if wallet.want("hint", pressure):
					h = a.hint(plan)
				else:
					wallet.want("power", pressure)
			if h != null:
				locked = a.trusted_after_hint(h)
				plan = h
				out["hints"] += 1
			hint_at = out["losses"] + 1
		plan = _think(plan, out)
		var r := a.commit(plan)
		if r.get("going", false):      # one move of many: neither won nor lost, so think again about the new position
			out["seconds"] += r["seconds"]
			a.pass_time(r["seconds"])
			failed.clear()
			locked = []      # the hint was about the position before
			plan = []
			made += 1
			if made < 2000:
				continue
			out["issues"].append("no end after 2000 moves")
			out["quit"] = "no_end"
			return out
		if out["tries"].size() < 40:
			out["tries"].append({"sure": snappedf(clampf(sure, 0.0, 1.0), 0.01), "won": r["won"], "reason": r["reason"], "hint": out["hints"]})
		out["seconds"] += r["seconds"]
		a.pass_time(r["seconds"])
		if r.get("issue", "") != "":
			out["issues"].append(r["issue"])
		if r["won"]:
			out["won"] = true
			if r.has("reward"):
				out["reward"] = r["reward"]
			return out
		out["losses"] += 1
		if made == 0:
			failed[_key(plan)] = true
		else:
			plan = []      # another round, another position: the old move means nothing there
			failed.clear()
			locked = []
			made = 0
		out["reasons"][r["reason"]] = out["reasons"].get(r["reason"], 0) + 1
		if out["losses"] >= limit:
			out["quit"] = "too_many_losses"
			return out
	return out


## Noisy local search: try an idea, keep it if it looks better, start over when stuck.
## Remembers plans that already lost and does not repeat them.
func _think(start: Array[int], out: Dictionary) -> Array[int]:
	var moves := a.moves()
	var cap := a.max_moves()
	var plan := start.duplicate()
	var seen := _look(plan)
	var best := plan
	var best_seen := seen
	var stuck := 0
	for s in int(p["think_steps"]):
		out["seconds"] += p["seconds"]
		a.pass_time(p["seconds"])
		if best_seen >= 1.0 and not best.is_empty():
			break
		if stuck > 25:                      # fresh start, keeping only what a hint has shown
			plan = locked.duplicate()
			seen = _look(plan)
			stuck = 0
		var idea := plan.duplicate()
		var m := rng.randi() % moves.size()
		if moves[m].get("advanced", false) and rng.randf() > p["combo"]:
			continue
		if m in locked:
			continue
		if m in idea:
			idea.erase(m)
		else:
			if idea.size() >= cap:
				var free := idea.filter(func(x): return not x in locked)
				if free.is_empty():
					continue
				idea.erase(free[rng.randi() % free.size()])
			idea.append(m)
		var v := _look(idea)
		stuck += 1
		if v >= seen or rng.randf() < 0.08:
			if v > seen:
				stuck = 0
			plan = idea
			seen = v
			if v > best_seen or best.is_empty():
				best = idea
				best_seen = v
	sure = best_seen
	return best


func _look(plan: Array[int]) -> float:
	if _key(plan) in failed:
		return 0.0
	return a.judge(plan) + rng.randfn(0.0, p["noise"])


func _key(plan: Array[int]) -> String:
	var k := plan.duplicate()
	k.sort()
	return str(k)
