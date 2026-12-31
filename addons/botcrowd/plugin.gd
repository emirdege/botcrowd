@tool
extends EditorPlugin
## A panel at the bottom of the Godot editor: choose a test, start it, stop it, open its report.
## Turn it on in Project > Project Settings > Plugins. Everything also works without it, from a terminal.

var panel: Control

func _enter_tree() -> void:
	panel = preload("panel.gd").new()
	add_control_to_bottom_panel(panel, "Botcrowd")

func _exit_tree() -> void:
	if panel:
		panel.stop()      # nothing goes on playing after the editor is closed
		remove_control_from_bottom_panel(panel)
		panel.queue_free()
