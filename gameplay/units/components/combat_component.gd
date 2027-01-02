class_name CombatComponent
extends Node

signal attack_started(target: Node3D)

var unit: Node3D = null
var combat_service: Node = null
var target: Node3D = null
var attack_range: float = 2.1
var attack_interval: float = 0.95
var attack_damage: float = 60.0
var attack_type: int = DamageData.DamageType.PHYSICAL
var ranged: bool = false
var projectile_speed: float = 20.0
var auto_attack_enabled: bool = true
var _cooldown: float = 0.0
var _scan_timer: float = 0.0


func setup(owner_unit: Node3D, service: Node) -> void:
	unit = owner_unit
	combat_service = service


func configure_from_stats(stats: UnitStats, is_ranged: bool, speed: float) -> void:
	if stats == null:
		return
	attack_range = stats.attack_range
	attack_interval = stats.get_attack_interval()
	attack_damage = stats.attack_damage
	ranged = is_ranged
	projectile_speed = speed


func set_target(new_target: Node3D) -> void:
	if new_target == unit:
		return
	target = new_target


func clear_target() -> void:
	target = null


func has_valid_target() -> bool:
	if target == null or not is_instance_valid(target):
		target = null
		return false
	if target.has_method("is_alive") and not bool(target.call("is_alive")):
		target = null
		return false
	if unit == null:
		return false
	var my_team := int(unit.get("team"))
	var target_team := int(target.get("team"))
	if not TeamTypes.is_hostile(my_team, target_team):
		target = null
		return false
	return true


func is_in_range(target_node: Node3D) -> bool:
	if unit == null or target_node == null:
		return false
	var distance := unit.global_position.distance_to(target_node.global_position)
	var target_radius := 0.5
	if target_node.has_method("get_combat_radius"):
		target_radius = float(target_node.call("get_combat_radius"))
	return distance <= attack_range + target_radius


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	if not auto_attack_enabled or unit == null:
		return
	if unit.has_method("is_alive") and not bool(unit.call("is_alive")):
		return
	if not has_valid_target():
		return
	if not is_in_range(target):
		return
	if _cooldown > 0.0:
		return
	_cooldown = maxf(0.2, attack_interval)
	attack_started.emit(target)
	if combat_service != null and combat_service.has_method("request_basic_attack"):
		combat_service.call("request_basic_attack", unit, target, attack_damage, attack_type, ranged, projectile_speed)
