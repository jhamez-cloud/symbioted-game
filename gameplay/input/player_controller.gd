class_name PlayerController
extends Node

signal ping_wheel_requested(screen_position: Vector2)

const UNIT_AND_STRUCTURE_MASK := 1 | 2 | 4
const TARGETABLE_MASK := (
	(1 << UnitKinds.Kind.HERO)
	| (1 << UnitKinds.Kind.MELEE_MINION)
	| (1 << UnitKinds.Kind.RANGED_MINION)
	| (1 << UnitKinds.Kind.SUPER_MINION)
	| (1 << UnitKinds.Kind.TURRET)
	| (1 << UnitKinds.Kind.CORE)
)

var hero: HeroUnit = null
var camera_rig: CameraRig = null
var match_controller: Node = null
var enabled: bool = true
var _wasd_active: bool = false
var _hold_attack_timer: float = 0.0
var _input_blocked: bool = false


func setup(hero_node: HeroUnit, camera: CameraRig, controller: Node) -> void:
	hero = hero_node
	camera_rig = camera
	match_controller = controller
	enabled = true


func set_enabled(value: bool) -> void:
	enabled = value
	if not enabled and hero != null:
		_wasd_active = false
		hero.movement.set_direct_direction(Vector3.ZERO)


func set_input_blocked(blocked: bool) -> void:
	_input_blocked = blocked
	if blocked and hero != null and is_instance_valid(hero):
		_wasd_active = false
		hero.movement.set_direct_direction(Vector3.ZERO)


func _unhandled_input(event: InputEvent) -> void:
	if not enabled or _input_blocked or hero == null or not is_instance_valid(hero) or not hero.is_alive():
		return
	if event.is_action_pressed("toggle_control_mode"):
		GameSettings.toggle_control_mode()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.pressed and mouse_button.alt_pressed and (mouse_button.button_index == MOUSE_BUTTON_LEFT or mouse_button.button_index == MOUSE_BUTTON_RIGHT):
			_handle_alt_click()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("move_command"):
		_handle_move_or_attack_click()
		get_viewport().set_input_as_handled()
		return
	if GameSettings.control_mode == ControlModes.Mode.WASD_ACTION and event.is_action_pressed("basic_attack"):
		_handle_basic_attack_click()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("skill_1"):
		_cast_skill(0)
	elif event.is_action_pressed("skill_2"):
		_cast_skill(1)
	elif event.is_action_pressed("skill_3"):
		_cast_skill(2)
	elif event.is_action_pressed("skill_4"):
		_cast_skill(3)
	elif event.is_action_pressed("battle_spell"):
		_use_battle_spell()
	elif event.is_action_pressed("recall"):
		hero.start_recall()
	elif event.is_action_pressed("quick_buy"):
		if match_controller != null:
			match_controller.call("quick_buy_for_player")
	elif event.is_action_pressed("ping_group"):
		_issue_quick_order(&"group", hero.global_position)
	elif event.is_action_pressed("ping_retreat"):
		_issue_quick_order(&"retreat", ArenaLayout.get_spawn_position(hero.team))
	elif event.is_action_pressed("ping_attack"):
		_issue_ping_at_cursor(&"attack")
	elif event.is_action_pressed("ping_wheel"):
		ping_wheel_requested.emit(get_viewport().get_mouse_position())
		get_viewport().set_input_as_handled()


func cast_skill_at_cursor(index: int) -> void:
	if _input_blocked or hero == null or camera_rig == null:
		return
	_cast_skill(index)


func use_battle_spell_at_cursor() -> void:
	if _input_blocked or hero == null or camera_rig == null:
		return
	_use_battle_spell()


func recall() -> void:
	if _input_blocked or hero == null or not is_instance_valid(hero):
		return
	hero.start_recall()


func issue_order(order: StringName, target_position: Vector3 = Vector3.INF) -> void:
	if match_controller == null:
		return
	match_controller.call("issue_team_order", order, target_position, null)
	match_controller.call("issue_ping", order, target_position if target_position.x < 1.0e6 else hero.global_position)


func _physics_process(delta: float) -> void:
	if not enabled or _input_blocked or hero == null or not is_instance_valid(hero) or not hero.is_alive():
		_wasd_active = false
		return
	if GameSettings.control_mode != ControlModes.Mode.WASD_ACTION:
		if _wasd_active:
			hero.movement.set_direct_direction(Vector3.ZERO)
			_wasd_active = false
		return
	var input_vector := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_vector.length() > 0.15 and camera_rig != null:
		var direction := camera_rig.get_ground_right() * input_vector.x + camera_rig.get_ground_forward() * (-input_vector.y)
		hero.set_direct_move(direction)
		_wasd_active = true
	elif _wasd_active:
		hero.movement.set_direct_direction(Vector3.ZERO)
		_wasd_active = false
	if Input.is_action_pressed("basic_attack"):
		_hold_attack_timer -= delta
		if _hold_attack_timer <= 0.0:
			_hold_attack_timer = 0.2
			_handle_basic_attack_hold()


func _handle_move_or_attack_click() -> void:
	var mouse_position := get_viewport().get_mouse_position()
	var hit := camera_rig.raycast_screen(mouse_position, UNIT_AND_STRUCTURE_MASK)
	if not hit.is_empty():
		var collider := hit.get("collider") as Node3D
		if _is_hostile_target(collider):
			hero.issue_attack_command(collider)
			return
	var ground := camera_rig.screen_to_ground(mouse_position)
	hero.issue_move_command(ground)


func _handle_basic_attack_click() -> void:
	var mouse_position := get_viewport().get_mouse_position()
	var hit := camera_rig.raycast_screen(mouse_position, UNIT_AND_STRUCTURE_MASK)
	if not hit.is_empty():
		var collider := hit.get("collider") as Node3D
		if _is_hostile_target(collider):
			hero.issue_attack_command(collider)
			return
	var target := _find_attack_target()
	if target != null:
		hero.issue_attack_command(target)


func _handle_basic_attack_hold() -> void:
	if hero.combat.has_valid_target() and hero.combat.is_in_range(hero.combat.target):
		return
	_handle_basic_attack_click()


func _handle_alt_click() -> void:
	var mouse_position := get_viewport().get_mouse_position()
	var hit := camera_rig.raycast_screen(mouse_position, UNIT_AND_STRUCTURE_MASK)
	if not hit.is_empty():
		var collider := hit.get("collider") as Node3D
		if _is_hostile_target(collider):
			match_controller.call("issue_team_order", &"attack_target", collider.global_position, collider)
			match_controller.call("issue_ping", &"attack", collider.global_position)
			return
	var ground := camera_rig.screen_to_ground(mouse_position)
	match_controller.call("issue_team_order", &"attack", ground, null)
	match_controller.call("issue_ping", &"attack", ground)


func _issue_quick_order(order: StringName, world_position: Vector3) -> void:
	if match_controller == null:
		return
	match_controller.call("issue_team_order", order, world_position, null)
	match_controller.call("issue_ping", order, world_position)


func _issue_ping_at_cursor(ping_type: StringName) -> void:
	if match_controller == null or camera_rig == null:
		return
	var world_position := camera_rig.screen_to_ground(get_viewport().get_mouse_position())
	match_controller.call("issue_ping", ping_type, world_position)


func _cast_skill(index: int) -> void:
	var aim_point := camera_rig.screen_to_ground(get_viewport().get_mouse_position())
	hero.cast_ability(index, aim_point)


func _use_battle_spell() -> void:
	var aim_point := camera_rig.screen_to_ground(get_viewport().get_mouse_position())
	hero.use_battle_spell(aim_point)


func _find_attack_target() -> Node3D:
	if hero.combat_service == null:
		return null
	var search_range := maxf(5.0, hero.combat.attack_range + 4.0)
	return hero.combat_service.call("find_nearest_enemy", hero, search_range, hero.team, false, TARGETABLE_MASK) as Node3D


func _is_hostile_target(candidate: Node3D) -> bool:
	if candidate == null or not is_instance_valid(candidate):
		return false
	if candidate.has_method("can_receive_damage") and not bool(candidate.call("can_receive_damage")):
		return false
	if candidate.has_method("is_alive") and not bool(candidate.call("is_alive")):
		return false
	if not candidate.has_method("get_combat_radius"):
		return false
	return TeamTypes.is_hostile(hero.team, int(candidate.get("team")))
