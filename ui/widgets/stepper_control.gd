class_name StepperControl
extends HBoxContainer

signal value_changed(value: int)

var value: int = 0
var minimum: int = 0
var maximum: int = 10
var _value_label: Label = null
var _minus: Button = null
var _plus: Button = null


func setup(initial: int, min_value: int, max_value: int, label_prefix: String = "") -> void:
	minimum = min_value
	maximum = max_value
	value = clampi(initial, minimum, maximum)
	if _minus != null:
		_refresh()
		return
	add_theme_constant_override("separation", 6)
	_minus = UiFactory.button("−", UiTheme.DANGER, 34.0)
	_minus.custom_minimum_size = Vector2(38.0, 34.0)
	_minus.pressed.connect(_on_minus_pressed)
	add_child(_minus)
	_value_label = UiFactory.label(_format(label_prefix), 16, UiTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_value_label.custom_minimum_size = Vector2(58.0, 34.0)
	_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_value_label)
	_plus = UiFactory.button("+", UiTheme.ACCENT, 34.0)
	_plus.custom_minimum_size = Vector2(38.0, 34.0)
	_plus.pressed.connect(_on_plus_pressed)
	add_child(_plus)
	_refresh()


func set_value(new_value: int, emit_signal: bool = false) -> void:
	var clamped := clampi(new_value, minimum, maximum)
	if clamped == value:
		return
	value = clamped
	_refresh()
	if emit_signal:
		value_changed.emit(value)


func set_interactive(interactive: bool) -> void:
	modulate = Color.WHITE if interactive else Color(1.0, 1.0, 1.0, 0.45)
	mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	if _minus != null:
		_minus.disabled = not interactive or value <= minimum
		_minus.mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	if _plus != null:
		_plus.disabled = not interactive or value >= maximum
		_plus.mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE
	if _value_label != null:
		_value_label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _on_minus_pressed() -> void:
	set_value(value - 1, true)


func _on_plus_pressed() -> void:
	set_value(value + 1, true)


func _refresh() -> void:
	if _value_label != null:
		_value_label.text = str(value)
	if _minus != null:
		_minus.disabled = value <= minimum
	if _plus != null:
		_plus.disabled = value >= maximum


func _format(_prefix: String) -> String:
	return str(value)
