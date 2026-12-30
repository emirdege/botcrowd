class_name SafeArea
extends MarginContainer
## Keeps everything inside away from the camera cut-out, round corners and system bars. Backgrounds stay outside of it.
## Put it over the whole screen (full rect) and put the buttons and texts into it. `extra` is the distance you want anyway.
## It has to lie directly on the screen, not inside something that is scaled.
## botcrowd's screens.gd pretends a cut-out through the meta value below, so it can be tried without a phone.

@export var extra := 16

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(fit)
	fit()
	if OS.has_feature("mobile"):   # some phones know the area only after a moment, and bars can appear later
		var again := Timer.new()
		again.process_mode = PROCESS_MODE_ALWAYS
		again.timeout.connect(fit)
		add_child(again)
		again.start(0.5)

func _notification(what: int) -> void:
	# After a call or a turn, some phones report the new area only when the game is back.
	if what == NOTIFICATION_APPLICATION_RESUMED and is_inside_tree():
		fit.call_deferred()

func fit() -> void:
	var window := Rect2(Vector2.ZERO, get_window().size)
	var safe := window
	if get_window().has_meta("pretend_safe_area"):
		safe = Rect2(get_window().get_meta("pretend_safe_area"))
	elif OS.has_feature("mobile"):   # elsewhere this answers with the usable part of the whole screen, not of the window
		safe = Rect2(DisplayServer.get_display_safe_area()).intersection(window)
	if not safe.has_area():
		safe = window
	# From pixels of the window to the units the interface is laid out in.
	var to_view := get_viewport().get_screen_transform().affine_inverse()
	var a := to_view * safe
	var all := get_viewport().get_visible_rect()
	var need := [a.position.x - all.position.x, a.position.y - all.position.y, all.end.x - a.end.x, all.end.y - a.end.y]
	var sides := ["margin_left", "margin_top", "margin_right", "margin_bottom"]
	for i in 4:
		var wide := extra + ceili(maxf(0.0, need[i] - 0.01))
		if not has_theme_constant_override(sides[i]) or get_theme_constant(sides[i]) != wide:
			add_theme_constant_override(sides[i], wide)
