extends Node
## Phone calls, the home button, the screen going dark and Android's back button. Add it as an autoload called Interruptions.
## Set application/config/quit_on_go_back to false in the project settings, or Android closes the game by itself.
##
##   Interruptions.can_pause = func() -> bool: return current_state == PLAYING   # not in the menu
##   Interruptions.save_now.connect(save.write)
##   Interruptions.paused.connect(pause_menu.show)      # the menu needs process_mode = PROCESS_MODE_ALWAYS
##   Interruptions.resumed.connect(pause_menu.hide)     # its button calls Interruptions.resume()
##   Interruptions.back_steps.append(shop.close)        # when the shop opens. Take it out again when it closes

signal save_now            # write the save now, there may be no other chance. Can come twice in a row
signal paused              # show the pause menu. The game waits for resume()
signal resumed
signal leave_asked         # back was pressed and nothing is open: ask, then call leave()

var can_pause := Callable()            # empty: never pause
var back_steps: Array[Callable] = []   # what back closes, the newest last
var holding := false                   # the pause is ours, not one of the game's own

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS

func _notification(what: int) -> void:
	match what:
		# A call can take the focus without sending the game away, and the home button does both, in this order.
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			save_now.emit()
			if _may_pause():
				pause()
		NOTIFICATION_WM_CLOSE_REQUEST:
			save_now.emit()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			back.call_deferred()   # so that it may change scenes and add nodes

## Coming back does not start the game again. Nobody can play in the moment they return.
func pause() -> void:
	if is_inside_tree() and not get_tree().paused:
		get_tree().paused = true
		holding = true
		_tell.call_deferred()

func _tell() -> void:
	if holding:
		paused.emit()

func resume() -> void:
	if holding:
		holding = false
		get_tree().paused = false
		resumed.emit()

func leave() -> void:
	save_now.emit()            # quit() alone does not tell the game that it closes
	get_tree().quit()

func back() -> void:
	while not back_steps.is_empty():
		var step: Callable = back_steps.pop_back()
		if step.is_valid():
			step.call()
			return
	if holding:
		resume()
	elif get_tree().paused:    # the game paused itself, for a dialog or an ad, and has to end that itself
		return
	elif _may_pause():
		pause()
	else:
		leave_asked.emit()

func _may_pause() -> bool:
	return can_pause.is_valid() and can_pause.call()
