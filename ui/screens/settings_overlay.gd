class_name SettingsOverlay
extends Control

signal closed

var _mode_option: OptionButton = null
var _edge_check: CheckBox = null
var _ollama_check: CheckBox = null
var _url_edit: LineEdit = null
var _model_edit: LineEdit = null
var _poll_min: SpinBox = null
var _poll_max: SpinBox = null
var _volume_slider: HSlider = null
var _status_label: Label = null


func setup() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := UiFactory.panel(UiTheme.PANEL, UiTheme.BORDER, 20)
	panel.custom_minimum_size = Vector2(620.0, 0.0)
	center.add_child(panel)
	var box := UiFactory.vbox(12)
	panel.add_child(box)
	var header := UiFactory.hbox(10)
	header.add_child(UiFactory.label("SETTINGS", 24, UiTheme.TEXT))
	header.add_child(UiFactory.spacer(true))
	var close_button := UiFactory.button("Close", UiTheme.MUTED, 36.0)
	close_button.pressed.connect(_close)
	header.add_child(close_button)
	box.add_child(header)

	box.add_child(UiFactory.label("CONTROLS", 15, UiTheme.ACCENT))
	var mode_row := UiFactory.hbox(12)
	var mode_label := UiFactory.label("Control Scheme", 14, UiTheme.TEXT)
	mode_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_row.add_child(mode_label)
	var modes: Array[Dictionary] = [
		{"id": ControlModes.Mode.CLASSIC_MOBA, "label": ControlModes.display_name(ControlModes.Mode.CLASSIC_MOBA)},
		{"id": ControlModes.Mode.WASD_ACTION, "label": ControlModes.display_name(ControlModes.Mode.WASD_ACTION)},
	]
	_mode_option = UiFactory.option_button(modes, GameSettings.control_mode)
	_mode_option.custom_minimum_size = Vector2(240.0, 36.0)
	_mode_option.item_selected.connect(_on_mode_selected)
	mode_row.add_child(_mode_option)
	box.add_child(mode_row)
	_edge_check = CheckBox.new()
	_edge_check.text = "Enable edge-panning camera"
	_edge_check.button_pressed = GameSettings.edge_pan_enabled
	_edge_check.toggled.connect(func(value: bool) -> void: GameSettings.set_edge_pan_enabled(value))
	box.add_child(_edge_check)

	box.add_child(UiFactory.separator())
	box.add_child(UiFactory.label("LOCAL AI BACKEND (OLLAMA)", 15, UiTheme.ACCENT))
	_ollama_check = CheckBox.new()
	_ollama_check.text = "Enable Ollama strategic brains (automatic deterministic fallback if offline)"
	_ollama_check.button_pressed = GameSettings.ollama_enabled
	_ollama_check.toggled.connect(_on_ollama_toggled)
	box.add_child(_ollama_check)
	var url_row := UiFactory.hbox(10)
	var url_label := UiFactory.label("Endpoint URL", 14, UiTheme.TEXT)
	url_label.custom_minimum_size = Vector2(120.0, 0.0)
	url_row.add_child(url_label)
	_url_edit = LineEdit.new()
	_url_edit.text = GameSettings.ollama_url
	_url_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_url_edit.placeholder_text = "http://localhost:11434"
	url_row.add_child(_url_edit)
	box.add_child(url_row)
	var model_row := UiFactory.hbox(10)
	var model_label := UiFactory.label("Model", 14, UiTheme.TEXT)
	model_label.custom_minimum_size = Vector2(120.0, 0.0)
	model_row.add_child(model_label)
	_model_edit = LineEdit.new()
	_model_edit.text = GameSettings.ollama_model
	_model_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_model_edit.placeholder_text = "qwen3:1.7b"
	model_row.add_child(_model_edit)
	box.add_child(model_row)
	var poll_row := UiFactory.hbox(10)
	var poll_label := UiFactory.label("Poll Interval", 14, UiTheme.TEXT)
	poll_label.custom_minimum_size = Vector2(120.0, 0.0)
	poll_row.add_child(poll_label)
	_poll_min = SpinBox.new()
	_poll_min.min_value = 1.5
	_poll_min.max_value = 8.0
	_poll_min.step = 0.1
	_poll_min.value = GameSettings.ai_poll_min_seconds
	_poll_min.suffix = "s"
	poll_row.add_child(_poll_min)
	poll_row.add_child(UiFactory.label("to", 13, UiTheme.MUTED))
	_poll_max = SpinBox.new()
	_poll_max.min_value = 1.5
	_poll_max.max_value = 10.0
	_poll_max.step = 0.1
	_poll_max.value = GameSettings.ai_poll_max_seconds
	_poll_max.suffix = "s"
	poll_row.add_child(_poll_max)
	poll_row.add_child(UiFactory.spacer(true))
	box.add_child(poll_row)
	var ai_note := UiFactory.label(
		"Requests use /api/chat with format JSON schema, think=false, streaming off, and two pooled HTTPRequest workers. " +
		"Tactical micro always runs at 60Hz even when Ollama is unavailable.",
		12,
		UiTheme.MUTED,
	)
	ai_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(ai_note)

	box.add_child(UiFactory.separator())
	var volume_row := UiFactory.hbox(10)
	var volume_label := UiFactory.label("Master Volume", 14, UiTheme.TEXT)
	volume_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volume_row.add_child(volume_label)
	_volume_slider = HSlider.new()
	_volume_slider.min_value = 0.0
	_volume_slider.max_value = 1.0
	_volume_slider.step = 0.05
	_volume_slider.value = GameSettings.master_volume
	_volume_slider.custom_minimum_size = Vector2(240.0, 24.0)
	_volume_slider.value_changed.connect(func(value: float) -> void: GameSettings.set_master_volume(value))
	volume_row.add_child(_volume_slider)
	box.add_child(volume_row)

	var footer := UiFactory.hbox(10)
	_status_label = UiFactory.label("Changes save automatically to user://settings.cfg", 12, UiTheme.MUTED)
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(_status_label)
	var apply_button := UiFactory.button("Save AI Settings", UiTheme.SUCCESS, 40.0)
	apply_button.pressed.connect(_on_apply_ai)
	footer.add_child(apply_button)
	box.add_child(footer)


func _on_mode_selected(index: int) -> void:
	var mode := int(_mode_option.get_item_metadata(index))
	GameSettings.set_control_mode(mode)
	_status_label.text = "Control scheme set to %s." % ControlModes.display_name(mode)


func _on_ollama_toggled(enabled: bool) -> void:
	GameSettings.set_ollama_enabled(enabled)
	_status_label.text = "Ollama strategic layer %s." % ("enabled" if enabled else "disabled (heuristic fallback)")


func _on_apply_ai() -> void:
	var url := _url_edit.text.strip_edges()
	var model := _model_edit.text.strip_edges()
	if model.is_empty():
		model = "qwen3:1.7b"
	if url.is_empty():
		url = "http://localhost:11434"
	if not url.begins_with("http://") and not url.begins_with("https://"):
		_status_label.text = "Endpoint must start with http:// or https://."
		return
	GameSettings.set_ollama_endpoint(url, model)
	GameSettings.set_ai_poll_range(_poll_min.value, _poll_max.value)
	_status_label.text = "Saved Ollama endpoint and polling settings."


func _close() -> void:
	GameSettings.save_settings()
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
