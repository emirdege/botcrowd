class_name Interruptions
extends Node
## Phone calls, the home button, the screen going dark and Android's back button. Add it as an autoload.
## Set application/config/quit_on_go_back to false in the project settings, or Android closes the game by itself.
##
##   Interruptions.can_pause = func() -> bool: return current_state == PLAYING   # not in the menu
##   Interruptions.save_now.connect(save.write)
##   Interruptions.paused.connect(pause_menu.show)
##   Interruptions.back_steps.append(shop.close)   # when the shop opens. Take it out again when it closes

signal save_now            # write the save now, there may be no other chance
signal paused              # show the pause menu. The game waits for resume()
signal leave_asked         # back was pressed and nothing is open: ask, then call get_tree().quit()

var can_pause := func() -> bool: return false
var back_steps: Array[Callable] = []   # what back closes, the newest last
var away := false

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if away:   # phones send both
				return
			away = true
			save_now.emit()
			if can_pause.call():
				pause()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			away = false   # stays paused on purpose: nobody can play in the moment they come back
		NOTIFICATION_WM_CLOSE_REQUEST:
			save_now.emit()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			back.call_deferred()   # adding nodes is not allowed inside a notification

func pause() -> void:
	if is_inside_tree() and not get_tree().paused:
		get_tree().paused = true
		paused.emit.call_deferred()

func resume() -> void:
	get_tree().paused = false

func back() -> void:
	while not back_steps.is_empty():
		var step: Callable = back_steps.pop_back()
		if step.is_valid():
			step.call()
			return
	if get_tree().paused:
		resume()
	elif can_pause.call():
		pause()
	else:
		leave_asked.emit()
