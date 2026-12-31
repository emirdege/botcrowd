extends "res://example/botcrowd_adapter.gd"
## The example game with 16 levels from easy to hard, made from a seed. For calibration_check.gd. ladder=8 makes others.

func start_game() -> Node:
	super()
	var seed_ := 7
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("ladder="):
			seed_ = int(arg.trim_prefix("ladder="))
	game.levels = ladder(seed_, 16)
	return game

static func ladder(seed_: int, count: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var out := []
	for l in count:
		var walls := []
		var middle := 270.0
		for w in 4:
			middle = clampf(middle + rng.randf_range(-120.0, 120.0), 130.0, 410.0)
			walls.append([480.0 + w * 310.0, middle, lerpf(140.0, 70.0, float(l) / (count - 1)) + rng.randf_range(-10.0, 10.0)])
		out.append(["Step %d" % (l + 1), walls])
	return out
