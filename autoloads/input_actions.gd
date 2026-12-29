extends Node

## Runtime InputMap registration keeps bindings explicit and avoids raw key checks
## throughout gameplay code. InputMap actions remain rebindable at runtime.

const COMMON_ACTIONS: Dictionary = {
	&"toggle_shop": KEY_B,
	&"center_camera": KEY_SPACE,
	&"ping_group": KEY_G,
	&"ping_retreat": KEY_V,
	&"ping_attack": KEY_X,
	&"ping_wheel": KEY_C,
	&"quick_buy": KEY_Z,
	&"toggle_control_mode": KEY_F1,
	&"scoreboard": KEY_TAB,
}

const CLASSIC_ACTIONS: Dictionary = {
	&"skill_1": KEY_Q,
	&"skill_2": KEY_W,
	&"skill_3": KEY_E,
	&"skill_4": KEY_R,
	&"battle_spell": KEY_D,
	&"recall": KEY_F,
}

## WASD mode moves skills to number keys so movement never shares a key.
const WASD_ACTIONS: Dictionary = {
	&"move_up": KEY_W,
	&"move_down": KEY_S,
	&"move_left": KEY_A,
	&"move_right": KEY_D,
	&"skill_1": KEY_1,
	&"skill_2": KEY_2,
	&"skill_3": KEY_3,
	&"skill_4": KEY_4,
	&"battle_spell": KEY_Q,
	&"recall": KEY_E,
}

const MODE_ACTIONS: Array[StringName] = [
	&"move_up", &"move_down", &"move_left", &"move_right",
	&"skill_1", &"skill_2", &"skill_3", &"skill_4",
	&"battle_spell", &"recall",
]


func _enter_tree() -> void:
	_register_actions()


func _ready() -> void:
	apply_control_mode(GameSettings.control_mode)
	if not GlobalEventBus.settings_changed.is_connected(_on_settings_changed):
		GlobalEventBus.settings_changed.connect(_on_settings_changed)


func _register_actions() -> void:
	for action: StringName in COMMON_ACTIONS:
		_ensure_action(action)
		var key_event := InputEventKey.new()
		key_event.physical_keycode = COMMON_ACTIONS[action]
		_add_event_once(action, key_event)
	for action: StringName in MODE_ACTIONS:
		_ensure_action(action)
	_ensure_action(&"move_command")
	var move_event := InputEventMouseButton.new()
	move_event.button_index = MOUSE_BUTTON_RIGHT
	_add_event_once(&"move_command", move_event)
	_ensure_action(&"basic_attack")
	var attack_event := InputEventMouseButton.new()
	attack_event.button_index = MOUSE_BUTTON_LEFT
	_add_event_once(&"basic_attack", attack_event)
	_ensure_action(&"camera_drag")
	var drag_event := InputEventMouseButton.new()
	drag_event.button_index = MOUSE_BUTTON_MIDDLE
	_add_event_once(&"camera_drag", drag_event)


func apply_control_mode(mode: int) -> void:
	for action: StringName in MODE_ACTIONS:
		InputMap.action_erase_events(action)
	var bindings: Dictionary = WASD_ACTIONS if mode == ControlModes.Mode.WASD_ACTION else CLASSIC_ACTIONS
	for action: StringName in bindings:
		var key_event := InputEventKey.new()
		key_event.physical_keycode = bindings[action]
		InputMap.action_add_event(action, key_event)


func _on_settings_changed() -> void:
	apply_control_mode(GameSettings.control_mode)


func _ensure_action(action: StringName) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)


func _add_event_once(action: StringName, event: InputEvent) -> void:
	if not InputMap.action_has_event(action, event):
		InputMap.action_add_event(action, event)
