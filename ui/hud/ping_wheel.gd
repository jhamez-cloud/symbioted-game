class_name PingWheel
extends Control

signal ping_chosen(ping_type: StringName, world_position: Vector3)
signal dismissed

var _options: Array[Dictionary] = [
	{"type": &"attack", "label": "ATTACK", "color": UiTheme.DANGER},
	{"type": &"group", "label": "GROUP", "color": UiTheme.ACCENT},
	{"type": &"retreat", "label": "RETREAT", "color": UiTheme.GOLD},
	{"type": &"boss", "label": "BOSS", "color": UiTheme.SUCCESS},
]
var _buttons: Array[Button] = []
var _world_position: Vector3 = Vector3.ZERO
var _dismissed: bool = false


func setup() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.38)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UiFactory.panel(UiTheme.PANEL, UiTheme.BORDER, 18)
	panel.custom_minimum_size = Vector2(430.0, 0.0)
	center.add_child(panel)
	var box := UiFactory.vbox(10)
	panel.add_child(box)
	box.add_child(UiFactory.label("QUICK PING WHEEL", 20, UiTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(UiFactory.label("Choose a team order. Co-op counterparts receive it immediately at high priority.", 13, UiTheme.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	box.add_child(grid)
	for option: Dictionary in _options:
		var button := UiFactory.button(str(option["label"]), option["color"] as Color, 58.0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_option_pressed.bind(StringName(str(option["type"]))))
		grid.add_child(button)
		_buttons.append(button)
	var close_button := UiFactory.button("Cancel (C / Esc)", UiTheme.MUTED, 38.0)
	close_button.pressed.connect(_dismiss)
	box.add_child(close_button)
	_world_position = ArenaLayout.get_base_position(TeamTypes.Team.BLUE)


func open_at(world_position: Vector3) -> void:
	_world_position = world_position
	visible = true


func _on_option_pressed(ping_type: StringName) -> void:
	ping_chosen.emit(ping_type, _world_position)
	_dismiss()


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_dismiss()


func _dismiss() -> void:
	if _dismissed:
		return
	_dismissed = true
	visible = false
	dismissed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ping_wheel"):
		_dismiss()
		get_viewport().set_input_as_handled()
