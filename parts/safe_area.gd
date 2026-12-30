class_name SafeArea
extends MarginContainer
## Keeps everything inside away from the camera cut-out, round corners and system bars. Backgrounds stay outside of it.
## Put it over the whole screen (full rect) and put the buttons and texts into it. `extra` is the distance you want anyway.
## botcrowd's screens.gd pretends a cut-out through the meta value below, so it can be tried without a phone.

@export var extra := 16

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(fit)
	fit()

func _notification(what: int) -> void:
	# After a call or a turn, some phones report the new area only when the game is back.
	if what == NOTIFICATION_APPLICATION_RESUMED and is_inside_tree():
		fit.call_deferred()

func fit() -> void:
	var window := Rect2(Vector2.ZERO, get_window().size)
	var safe := window
	if get_window().has_meta("pretend_safe_area"):
		safe = Rect2(get_window().get_meta("pretend_safe_area"))
	elif OS.has_feature("mobile"):   # elsewhere this answers with the desktop, which has nothing to do with the window
		safe = Rect2(DisplayServer.get_display_safe_area()).intersection(window)
	if not safe.has_area():
		safe = window
	# From pixels of the window to the units the interface is laid out in.
	var to_view := get_viewport().get_screen_transform().affine_inverse()
	var a := to_view * safe
	var all := get_viewport().get_visible_rect()
	add_theme_constant_override("margin_left", extra + roundi(maxf(0.0, a.position.x - all.position.x)))
	add_theme_constant_override("margin_top", extra + roundi(maxf(0.0, a.position.y - all.position.y)))
	add_theme_constant_override("margin_right", extra + roundi(maxf(0.0, all.end.x - a.end.x)))
	add_theme_constant_override("margin_bottom", extra + roundi(maxf(0.0, all.end.y - a.end.y)))
