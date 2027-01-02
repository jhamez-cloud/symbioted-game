class_name TurretCombatComponent
extends Node

const MINION_MASK := (
	(1 << UnitKinds.Kind.MELEE_MINION)
	| (1 << UnitKinds.Kind.RANGED_MINION)
	| (1 << UnitKinds.Kind.SUPER_MINION)
)
const HERO_MASK := 1 << UnitKinds.Kind.HERO

var structure: Node3D = null
var combat_service: Node = null
var attack_range: float = 11.0
var attack_damage: float = 150.0
var attack_interval: float = 1.05
var enabled: bool = true
var target: Node3D = null
var forced_target: Node3D = null
var forced_target_timer: float = 0.0
var _cooldown: float = 0.0
var _scan_timer: float = 0.0


func setup(structure_node: Node3D, service: Node, range_value: float, damage_value: float, interval_value: float, is_enabled: bool = true) -> void:
	structure = structure_node
	combat_service = service
	attack_range = range_value
	attack_damage = damage_value
	attack_interval = interval_value
	enabled = is_enabled
	target = null
	forced_target = null
	forced_target_timer = 0.0
	_cooldown = 0.0
	_scan_timer = 0.0
	if combat_service != null and not combat_service.hero_damaged.is_connected(_on_hero_damaged):
		combat_service.hero_damaged.connect(_on_hero_damaged)


func _on_hero_damaged(attacker: Node, victim: Node, _data: DamageData) -> void:
	if not enabled or structure == null or attacker == null or victim == null:
		return
	if structure.has_method("is_active") and not bool(structure.call("is_active")):
		return
	if not is_instance_valid(attacker) or not is_instance_valid(victim):
		return
	var structure_team := int(structure.get("team"))
	if int(victim.get("team")) != structure_team:
		return
	if int(attacker.get("team")) == structure_team:
		return
	if int(attacker.get("unit_kind")) != UnitKinds.Kind.HERO:
		return
	if structure.global_position.distance_to(attacker.global_position) > attack_range + 1.0:
		return
	forced_target = attacker as Node3D
	forced_target_timer = 3.0


func _physics_process(delta: float) -> void:
	if not enabled or structure == null or not is_instance_valid(structure):
		return
	if not bool(structure.call("is_alive")):
		return
	if structure.has_method("is_active") and not bool(structure.call("is_active")):
		return
	_cooldown = maxf(0.0, _cooldown - delta)
	forced_target_timer = maxf(0.0, forced_target_timer - delta)
	if forced_target_timer <= 0.0:
		forced_target = null
	_scan_timer -= delta
	if _scan_timer <= 0.0:
		_scan_timer = 0.2
		target = _pick_target()
	if target == null or not is_instance_valid(target):
		return
	if target.has_method("is_alive") and not bool(target.call("is_alive")):
		target = null
		return
	if structure.global_position.distance_to(target.global_position) > attack_range + float(target.call("get_combat_radius") if target.has_method("get_combat_radius") else 0.5):
		target = null
		return
	if _cooldown <= 0.0 and combat_service != null:
		_cooldown = attack_interval
		combat_service.call("request_basic_attack", structure, target, attack_damage, DamageData.DamageType.PHYSICAL, true, 26.0)


func _pick_target() -> Node3D:
	if combat_service == null:
		return null
	var structure_team := int(structure.get("team"))
	if forced_target != null and is_instance_valid(forced_target):
		if forced_target.has_method("is_alive") and bool(forced_target.call("is_alive")):
			if structure.global_position.distance_to(forced_target.global_position) <= attack_range + 1.0:
				return forced_target
	var minion: Node3D = combat_service.call("find_nearest_enemy", structure, attack_range, structure_team, false, MINION_MASK) as Node3D
	if minion != null:
		return minion
	return combat_service.call("find_nearest_enemy", structure, attack_range, structure_team, false, HERO_MASK) as Node3D
