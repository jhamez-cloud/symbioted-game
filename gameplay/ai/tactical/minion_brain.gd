class_name MinionBrain
extends Node

const MINION_HERO_MASK := (
	(1 << UnitKinds.Kind.HERO)
	| (1 << UnitKinds.Kind.MELEE_MINION)
	| (1 << UnitKinds.Kind.RANGED_MINION)
	| (1 << UnitKinds.Kind.SUPER_MINION)
)
const STRUCTURE_MASK := (1 << UnitKinds.Kind.TURRET) | (1 << UnitKinds.Kind.CORE)

var unit: Node3D = null
var combat_service: Node = null
var team: int = TeamTypes.Team.NEUTRAL
var lane: int = LaneTypes.Lane.MID
var is_super: bool = false
var is_siege: bool = false
var waypoints: Array[Vector3] = []
var waypoint_index: int = 1
var scan_timer: float = 0.0
var current_target: Node3D = null
var _last_move_target: Vector3 = Vector3.INF


func setup(unit_node: Node3D, team_id: int, lane_id: int, super_unit: bool = false, siege_unit: bool = false) -> void:
	unit = unit_node
	combat_service = unit.get("combat_service") as Node
	team = team_id
	lane = lane_id
	is_super = super_unit
	is_siege = siege_unit
	waypoints = ArenaLayout.get_lane_path(team, lane)
	waypoint_index = 1 if waypoints.size() > 1 else 0
	scan_timer = randf_range(0.02, 0.2)
	current_target = null
	_last_move_target = Vector3.INF


func _physics_process(delta: float) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	if not bool(unit.call("is_alive")):
		return
	scan_timer -= delta
	if scan_timer <= 0.0:
		scan_timer = 0.25 + randf() * 0.05
		_scan_targets()
	var combat: CombatComponent = unit.get("combat") as CombatComponent
	var movement: MovementComponent = unit.get("movement") as MovementComponent
	if combat == null or movement == null:
		return
	if _target_is_valid(current_target):
		if combat.is_in_range(current_target):
			movement.stop()
			_last_move_target = Vector3.INF
			combat.set_target(current_target)
		else:
			combat.clear_target()
			_move_toward(current_target.global_position, movement)
		return
	current_target = null
	combat.clear_target()
	_march(movement)


func _scan_targets() -> void:
	if combat_service == null:
		return
	var scan_range := 9.0 if is_siege else (8.0 if is_super else 6.5)
	if is_siege:
		var structure: Node3D = combat_service.call("find_nearest_enemy", unit, scan_range + 2.0, team, false, STRUCTURE_MASK) as Node3D
		if structure != null:
			current_target = structure
			return
	var unit_target: Node3D = combat_service.call("find_nearest_enemy", unit, scan_range, team, false, MINION_HERO_MASK) as Node3D
	if unit_target != null:
		if unit_target != current_target:
			_last_move_target = Vector3.INF
		current_target = unit_target
		return
	var structure_target: Node3D = combat_service.call("find_nearest_enemy", unit, scan_range, team, false, STRUCTURE_MASK) as Node3D
	if structure_target != null:
		if structure_target != current_target:
			_last_move_target = Vector3.INF
		current_target = structure_target
	else:
		current_target = null


func _march(movement: MovementComponent) -> void:
	if waypoints.is_empty():
		return
	if waypoint_index >= waypoints.size():
		if combat_service != null:
			var core_target: Node3D = combat_service.call("find_nearest_enemy", unit, 0.0, team, false, STRUCTURE_MASK) as Node3D
			if core_target != null:
				_move_toward(core_target.global_position, movement)
		return
	var waypoint := waypoints[waypoint_index]
	var offset := waypoint - unit.global_position
	offset.y = 0.0
	if offset.length() <= 2.3:
		waypoint_index += 1
		_last_move_target = Vector3.INF
		if waypoint_index < waypoints.size():
			_move_toward(waypoints[waypoint_index], movement)
		return
	_move_toward(waypoint, movement)


func _move_toward(target_position: Vector3, movement: MovementComponent) -> void:
	if _last_move_target == Vector3.INF or _last_move_target.distance_to(target_position) > 1.2 or not movement.has_move_target:
		_last_move_target = target_position
		movement.move_to(ArenaLayout.clamp_to_playable(target_position))


func _target_is_valid(target: Node3D) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	if target.has_method("is_alive") and not bool(target.call("is_alive")):
		return false
	return TeamTypes.is_hostile(team, int(target.get("team")))
