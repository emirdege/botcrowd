extends SceneTree
## Does check_adapter.gd find what is wrong with an adapter, and leave good ones alone?
## godot --headless --path . --script res://example/adapter_check.gd
## Makes fourteen broken adapters out of the three templates, one mistake in each, and checks them beside all good ones.

const Alone := preload("res://addons/botcrowd/alone.gd")
const Idle := preload("res://addons/botcrowd/idle.gd")
const T := "res://addons/botcrowd/templates/"
const GOOD := [T + "match3/adapter.gd", T + "platform/adapter.gd", T + "idle/adapter.gd", "res://example/botcrowd_adapter.gd"]
## name: [template, the function that has to be named, what is written instead]
const BROKEN := {
	"move not made": ["match3", "commit()", "func commit(_plan: Array[int]) -> Dictionary:\n\treturn {\"won\": false, \"reason\": \"out of moves\", \"seconds\": 1.5, \"going\": true}"],
	"judging plays": ["match3", "judge()", "func judge(plan: Array[int]) -> float:\n\trules.swap(swaps[plan[0]][0], swaps[plan[0]][1])\n\treturn 0.5"],
	"judge out of range": ["match3", "judge()", "func judge(plan: Array[int]) -> float:\n\treturn 50.0 * super(plan)"],
	"random planning game": ["match3", "new_player() or begin_level()", "func begin_level(level: int) -> void:\n\trules.start(level, Time.get_ticks_usec())\n\tswaps = rules.swaps()"],
	"planning never ends": ["match3", "commit()", "func commit(plan: Array[int]) -> Dictionary:\n\tvar r := super(plan)\n\tr.going = true\n\treturn r"],
	"keys do nothing": ["platform", "act()", "func act(control: Vector2) -> void:\n\thold(&\"run_right\", control.x > 0.3)"],
	"live object": ["platform", "sense()", "var eyes := {}\nfunc sense() -> Variant:\n\teyes.at = game.player.position\n\teyes.speed = game.player.velocity\n\teyes.floor = game.player.is_on_floor()\n\treturn eyes"],
	"random steering game": ["platform", "begin_level()", "func begin_level(level: int, rng: RandomNumberGenerator) -> void:\n\tsuper(level, rng)\n\tgame.player.position.x += Time.get_ticks_usec() % 97"],
	"steering never ends": ["platform", "state()", "func state() -> String:\n\treturn \"playing\""],
	"ends in waiting": ["platform", "state()", "func state() -> String:\n\treturn \"wait\" if super() == \"won\" or super() == \"lost\" else super()"],
	"turn does nothing": ["match3", "turn()", "func turn(_level: int, _id: String, _value: float) -> void: pass"],
	"choice of one": ["platform", "choices()", "func choices() -> Array:\n\treturn [{\"id\": \"hero\", \"options\": [\"knight\"]}]"],
	"never starts": ["platform", "launch()", "func state() -> String:\n\treturn \"ready\""],
	"nothing is bought": ["idle", "buy()", "func buy(_id: String) -> bool:\n\treturn true"],
	"time stands still": ["idle", "pass_time() or tap()", "func pass_time(_seconds: float, _watching: bool) -> void: pass\nfunc tap() -> void: pass"],
}

func _initialize() -> void:
	var out: String = Alone.folder("res://botcrowd_out/adapter_check")
	var jobs := []
	for path: String in GOOD:
		jobs.append({"name": path, "path": path, "where": ""})
	for name_: String in BROKEN:
		var b: Array = BROKEN[name_]
		var path := out.path_join(name_.replace(" ", "_") + ".gd")
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string("extends \"%s%s/adapter.gd\"\n%s\n" % [T, b[0], b[2]])
		if b[0] == "platform":      # a script in another folder has to say where the game is
			f.store_string("func start_game() -> Node:\n\tgame = load(\"%splatform/game.tscn\").instantiate()\n\treturn game\n" % T)
		f.close()
		jobs.append({"name": name_, "path": path, "where": b[1]})
	var running := []
	for job: Dictionary in jobs:
		while running.size() >= maxi(1, OS.get_processor_count() / 4):      # each of them starts one more
			running = running.filter(func(pid: int) -> bool: return OS.is_process_running(pid))
			OS.delay_msec(20)
		job.log = out.path_join(str(job.name).get_file().get_basename().replace(" ", "_") + "_" + str(job.name).md5_text().left(4) + ".txt")
		if FileAccess.file_exists(job.log):
			DirAccess.remove_absolute(job.log)
		running.append(_start(job))
	while running.any(func(pid: int) -> bool: return OS.is_process_running(pid)):
		OS.delay_msec(20)
	# A process that stopped without a word says nothing about the adapter. It gets one more start, and that is told.
	for job: Dictionary in jobs:
		var text := FileAccess.get_file_as_string(job.log)
		if not "PROBLEM" in text and not "BOTCROWD the adapter is connected" in text:
			print("note    %s: the process ended without an answer, started once more. Its last words: %s" % [job.name, text.strip_edges().right(200)])
			var again := _start(job)
			while OS.is_process_running(again):
				OS.delay_msec(20)
	var found := 0
	var false_ := 0
	for job: Dictionary in jobs:
		var text := FileAccess.get_file_as_string(job.log).replace("\r", "")
		var fine := "BOTCROWD the adapter is connected" in text
		var said: Array = Array(text.split("\n")).filter(func(l: String) -> bool: return l.begins_with("PROBLEM"))
		if job.where == "":
			false_ += int(not fine)
			print("good    %s: %s" % [job.name, "nothing to complain about" if fine else " / ".join(said)])
		else:
			var hit: bool = not fine and said.any(func(l: String) -> bool: return l.contains(job.where + ":"))
			found += int(hit)
			print("broken  %s: %s" % [job.name, "found. " + said[0] if hit else "MISSED. It should name %s, and %s" % [job.where, "called it good" if fine else "said: " + " / ".join(said)]])
	var idle := _thirty_days()
	var stands := _bots_play()
	print("BOTCROWD %d of %d broken adapters found, %d of %d good ones wrongly blamed, idle game %s, bots %s" % [found, BROKEN.size(), false_, GOOD.size(), "as expected" if idle else "WRONG", "play the templates" if stands else "DO NOT play the templates"])
	quit(0 if found == BROKEN.size() and false_ == 0 and idle and stands else 1)

func _start(job: Dictionary) -> int:
	return OS.create_process(OS.get_executable_path(), ["--headless", "--log-file", job.log, "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/check_adapter.gd", "--", "import=no", "adapter=" + job.path])

## The tea garden has a wall made on purpose: the Glass house is so dear that nothing new comes after the first week.
func _thirty_days() -> bool:
	var a: Object = load(T + "idle/adapter.gd").new()
	var play := func(cheaper: float) -> Array:
		var lives := []
		for purse: String in Idle.PURSES:
			for i in 4:
				a.new_player(RandomNumberGenerator.new())
				var wrap: Object = Cheaper.new(a, cheaper)
				lives.append(Idle.live(wrap, "a bit every day", purse, i, 30, 1))
		return lives
	var one: Array = play.call(1.0)
	var good := JSON.stringify(one) == JSON.stringify(play.call(1.0))
	var quiet := func(lives: Array) -> int:
		var list: Array = Idle.findings(lives, 30, 3).filter(func(f: Dictionary) -> bool: return f.kind == "quiet")
		return list[0].days if list else 0
	var was: int = quiet.call(one)
	var then: int = quiet.call(play.call(0.02))
	good = good and _sums()
	good = good and was >= 20 and then < was and one[8].count[29] >= one[0].count[29] and one[0].spent == 0.0 and one[0].ads == 0 and one[4].ads > 0 and one[8].spent > 0.0
	print("idle    the wall lasts %d days, %d when the last three buildings cost a fiftieth" % [was, then])
	return good

## Small cases with a known answer: breaks of single players do not add up to a wall, and a bot that plays move by move.
func _sums() -> bool:
	var lives := []
	for count: Array in [[1, 1, 2, 2], [1, 2, 2, 3]]:
		lives.append({"who": "a bit every day", "purse": "never pays", "count": count, "strange": "", "waits": 0, "visits": 4})
	var ok := Idle.findings(lives, 4, 3).is_empty()
	var steps := Steps.new()
	var bot := BotcrowdBot.new(steps, BotcrowdPersonas.ALL.novice, 1)
	var r := bot.play_level(0, 8)
	ok = ok and r.losses == 8 and r.issues.is_empty() and r.quit == "too_many_losses"
	print("sums    %s" % ("right" if ok else "WRONG: %s" % r))
	return ok

## A round of 401 moves that is always lost, with one legal move and a hint for it.
class Steps extends BotcrowdAdapter:
	var n := 0
	func level_count() -> int: return 1
	func moves() -> Array[Dictionary]: return [{}]
	func judge(plan: Array[int]) -> float: return 0.5 if plan == [0] else 0.0
	func hint(_plan: Array[int]) -> Variant: return [0] as Array[int]
	func commit(plan: Array[int]) -> Dictionary:
		if plan == [0]:
			n += 1
		return {"won": false, "reason": "moves", "seconds": 0.0, "going": n % 401 != 0 or plan != [0]}

## The same adapter, with other prices for the last three buildings.
class Cheaper extends BotcrowdIdleAdapter:
	var a: Object
	var part: float
	func _init(a_: Object, part_: float) -> void:
		a = a_
		part = part_
	func new_player(rng: RandomNumberGenerator) -> void:
		a.new_player(rng)
		for i in 3:
			a.rules.buildings[-1 - i].price *= part
	func pass_time(s: float, w: bool) -> void: a.pass_time(s, w)
	func tap() -> void: a.tap()
	func offers() -> Array[Dictionary]: return a.offers()
	func coins() -> float: return a.coins()
	func income() -> float: return a.income()
	func buy(id: String) -> bool: return a.buy(id)
	func reached() -> Array: return a.reached()

func _bots_play() -> bool:
	var good := true
	for t: String in ["match3", "platform"]:
		var out: String = Alone.folder("res://botcrowd_out/adapter_check/" + t)
		OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://addons/botcrowd/run.gd", "--", "adapter=%s%s/adapter.gd" % [T, t], "import=no", "n=4", "shaky=no", "out=" + out])
		var rows: Array = load("res://addons/botcrowd/report.gd")._read(out)
		var stuck := rows.filter(func(r: Dictionary) -> bool: return r.has("errors") or not r.get("result", "won") in ["won", "lost"] or not r.get("issues", []).is_empty()).size()
		var won := rows.filter(func(r: Dictionary) -> bool: return r.persona == "expert" and (r.get("result", "") == "won" or r.get("won", false))).size()
		var lost := rows.filter(func(r: Dictionary) -> bool: return r.get("result", "") == "lost" or int(r.get("losses", 0)) > 0).size()
		print("bots    %s: %d rows, experts won %d, %d with losses, %d stuck" % [t, rows.size(), won, lost, stuck])
		good = good and stuck == 0 and won > 0 and lost > 0
	return good
