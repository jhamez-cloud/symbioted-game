class_name MatchMenuOverlay
extends Control

signal resume_requested
signal settings_requested
signal leave_requested


func setup() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UiFactory.panel(UiTheme.PANEL, UiTheme.BORDER, 22)
	panel.custom_minimum_size = Vector2(440.0, 0.0)
	center.add_child(panel)
	var box := UiFactory.vbox(12)
	panel.add_child(box)
	box.add_child(UiFactory.label("PAUSED", 28, UiTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(UiFactory.label("Tactical simulation is paused while this menu is open.", 13, UiTheme.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var resume := UiFactory.button("Resume Match", UiTheme.SUCCESS, 46.0)
	resume.pressed.connect(func() -> void: resume_requested.emit())
	box.add_child(resume)
	var settings := UiFactory.button("Settings", UiTheme.ACCENT, 44.0)
	settings.pressed.connect(_on_settings_pressed)
	box.add_child(settings)
	var leave := UiFactory.button("Forfeit & Return to Menu", UiTheme.DANGER, 44.0)
	leave.pressed.connect(func() -> void: leave_requested.emit())
	box.add_child(leave)


func _on_settings_pressed() -> void:
	settings_requested.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		resume_requested.emit()
		get_viewport().set_input_as_handled()
