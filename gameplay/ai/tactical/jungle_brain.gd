class_name JungleBrain
extends Node

var unit: Node3D = null
var combat_service: Node = null
var home_position: Vector3 = Vector3.ZERO
var leash_radius: float = 12.0
var aggro_radius: float = 8.0
var current_target: Node3D = null
var leashing: bool = false
var scan_timer: float = 0.0
var _last_move_target: Vector3 = Vector3.INF


func setup(unit_node: Node3D, home: Vector3, leash: float, aggro: float) -> void:
	unit = unit_node
	combat_service = unit.get("combat_service") as Node
	home_position = home
	leash_radius = leash
	aggro_radius = aggro
	current_target = null
	leashing = false
	scan_timer = 0.0
	var health: HealthComponent = unit.get("health") as HealthComponent
	if health != null:
		health.damaged.connect(_on_damaged)


func _on_damaged(data: DamageData, _applied: float) -> void:
	if data == null or data.source == null or not is_instance_valid(data.source):
		return
	if int(data.source.get("unit_kind")) != UnitKinds.Kind.HERO:
		return
	if not leashing:
		current_target = data.source as Node3D
		_last_move_target = Vector3.INF


func _physics_process(delta: float) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	if not bool(unit.call("is_alive")):
		return
	var combat: CombatComponent = unit.get("combat") as CombatComponent
	var movement: MovementComponent = unit.get("movement") as MovementComponent
	var health: HealthComponent = unit.get("health") as HealthComponent
	if combat == null or movement == null or health == null:
		return
	if leashing:
		health.set_invulnerable(0.25)
		if unit.global_position.distance_to(home_position) <= 1.8:
			leashing = false
			current_target = null
			combat.clear_target()
			movement.stop()
			health.heal(health.max_health)
			_last_move_target = Vector3.INF
		else:
			_move_toward(home_position, movement)
		return
	if current_target != null and _target_is_valid(current_target):
		var distance_from_home := unit.global_position.distance_to(home_position)
		if distance_from_home > leash_radius or current_target.global_position.distance_to(home_position) > leash_radius + 2.0:
			leashing = true
			current_target = null
			combat.clear_target()
			_last_move_target = Vector3.INF
			return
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
	if unit.global_position.distance_to(home_position) > 1.6:
		_move_toward(home_position, movement)
	else:
		movement.stop()
		_last_move_target = Vector3.INF


func _move_toward(target_position: Vector3, movement: MovementComponent) -> void:
	if _last_move_target == Vector3.INF or _last_move_target.distance_to(target_position) > 1.0 or not movement.has_move_target:
		_last_move_target = target_position
		movement.move_to(ArenaLayout.clamp_to_playable(target_position))


func _target_is_valid(target: Node3D) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	if target.has_method("is_alive") and not bool(target.call("is_alive")):
		return false
	return true
