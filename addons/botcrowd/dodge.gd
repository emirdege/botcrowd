extends SceneTree
## Can a player get away from an attack? Measures it in the game itself: the attack begins, the player stands still for a while and then
## runs, in eight directions. The last moment at which one of them still helps is what the warning is really worth.
## godot --headless --path GAME --script res://addons/botcrowd/dodge.gd -- adapter=res://botcrowd_dodge.gd
##   reaction=0.3    seconds of the slowest player between seeing and moving (guess: the novice of personas.gd). 0.1 is added for the thumb
##   longest=6       seconds after which an attack that never lands is given up
## The adapter is a small script of yours, "extends RefCounted", and uses the game's real enemy and the player's real speed:
##   func attacks() -> Array                       names, for example ["swing", "stomp"]
##   func places() -> Array                        optional: where the player stands, for example ["open", "corner"]
##   func begin(attack, place) -> void             a new fight: the player stands where this attack would hit, and the warning begins now
##   func step(delta: float, way: Vector2) -> void one frame. way: where the player runs, length 1, or zero. It may wait for frames (await)
##   func struck() -> Variant                      null until the blow falls, then where it fell (Vector2 or Vector3)
##   func hit() -> bool                            did it hit the player?
## Ends with 1 if somebody slow cannot get away. It knows only running: a roll, a jump or a shield helps more than this says.

const DT := 1.0 / 60.0
const EVERY := 2         # frames between two moments that are tried
var o := {"adapter": "res://botcrowd_dodge.gd", "reaction": "0.3", "longest": "6"}
var a: Object

func _initialize() -> void:
	var more := {}
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=", true, 1)
		if kv.size() == 2:
			(o if o.has(kv[0]) else more)[kv[0]] = kv[1]
	var script: Variant = load(o.adapter) if ResourceLoader.exists(o.adapter) else null
	if not script is GDScript or not script.can_instantiate():
		printerr("BOTCROWD no adapter at %s. The first lines of dodge.gd say what it needs" % o.adapter)
		quit(2)
		return
	a = script.new()
	for f: String in ["attacks", "begin", "step", "struck", "hit"]:
		if not a.has_method(f):
			printerr("BOTCROWD %s needs the function %s()" % [o.adapter, f])
			quit(2)
			return
	if "options" in a:
		a.options = more
	_go()

func _go() -> void:
	var need := float(o.reaction) + 0.1
	var bad := 0
	var nothing := 0
	for attack: Variant in a.attacks():
		for place: Variant in (a.places() if a.has_method("places") else [""]):
			var r: Dictionary = await _measure(attack, place)
			var name_ := "%s%s" % [attack, ", %s" % place if str(place) != "" else ""]
			if r.is_empty():
				nothing += 1
				print("BOTCROWD NOT MEASURED %s: it %s" % [name_, "does not hit a player who stands still, so there is nothing to run from"])
				continue
			var fixed: String = "it knows the place from the start" if r.lock <= 0.0 else "it follows the player until %.2f s" % r.lock
			var said := ""
			if r.last < 0.0:
				said = "nobody gets away, not even by running at once"
			elif r.last < need:
				said = "who starts to run later than %.2f s is hit. A slow player needs %.2f s. The warning is %.2f s too short, or the blow too wide" % [r.last, need, need - r.last]
			elif r.lock > 0.0 and r.last - r.lock < need:
				said = "who waits until it stops following has only %.2f s left to start. A slow player needs %.2f s: let it stop %.2f s earlier" % [maxf(0.0, r.last - r.lock), need, need - maxf(0.0, r.last - r.lock)]
			bad += int(said != "")
			print("BOTCROWD %s %s: hits after %.2f s, %s, the last moment to run is %s%s" % ["PROBLEM" if said != "" else "ok", name_, r.blow, fixed, "%.2f s" % r.last if r.last >= 0.0 else "never", ". " + said if said != "" else ""])
	print("BOTCROWD %d attack%s nobody slow gets away from%s. Measured with running only" % [bad, "" if bad == 1 else "s", ", %d not measured" % nothing if nothing else ""])
	quit(1 if bad else 2 if nothing else 0)

## {blow: when it lands, lock: when its place no longer changes, last: the last moment to run}, or {} if standing still is safe.
func _measure(attack: Variant, place: Variant) -> Dictionary:
	var still: Array = await _fight(attack, place, INF, Vector2.ZERO)
	if not still[0]:
		return {}
	var last := -1.0
	var lock := 0.0
	var frames := int(still[1] / DT)
	for wait in range(0, frames, EVERY):
		for k in 8:
			var ran: Array = await _fight(attack, place, wait * DT, Vector2.RIGHT.rotated(k * TAU / 8.0))
			if not ran[0]:
				last = wait * DT
			if ran[2] != null and still[2] != null and ran[2].distance_to(still[2]) > 0.001 * maxf(1.0, still[2].length()):
				lock = (wait + EVERY) * DT
	return {"blow": still[1], "lock": lock, "last": last}

## [hit, when, where]
func _fight(attack: Variant, place: Variant, wait: float, way: Vector2) -> Array:
	@warning_ignore("redundant_await")
	await a.begin(attack, place)
	var t := 0.0
	while t < float(o.longest):
		@warning_ignore("redundant_await")
		await a.step(DT, way if t >= wait - 0.0001 else Vector2.ZERO)
		t += DT
		if a.struck() != null:
			return [a.hit(), t, a.struck()]
	return [false, t, null]
