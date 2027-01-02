class_name CombatService
extends Node

signal damage_applied(source: Node, target: Node, data: DamageData)
signal hero_damaged(attacker: Node, victim: Node, data: DamageData)
signal unit_killed(victim: Node, killer: Node, data: DamageData)
signal unit_registered(unit: Node3D)
signal unit_unregistered(unit: Node3D)

var projectile_manager: Node = null
var effect_pool: Node = null
var _units: Array[Node3D] = []


func setup(projectiles: Node, effects: Node = null) -> void:
	projectile_manager = projectiles
	effect_pool = effects


func register_unit(unit: Node3D) -> void:
	if unit == null or _units.has(unit):
		return
	_units.append(unit)
	unit_registered.emit(unit)


func unregister_unit(unit: Node3D) -> void:
	if unit == null:
		return
	var index := _units.find(unit)
	if index < 0:
		return
	_units.remove_at(index)
	unit_unregistered.emit(unit)


func get_units() -> Array[Node3D]:
	return _units


func get_team_heroes(team: int) -> Array[Node3D]:
	var result: Array[Node3D] = []
	for unit: Node3D in _units:
		if _is_alive(unit) and int(unit.get("team")) == team and int(unit.get("unit_kind")) == UnitKinds.Kind.HERO:
			result.append(unit)
	return result


func find_nearest_enemy(
	from_node: Node3D,
	max_range: float,
	team: int,
	include_neutral: bool = false,
	kind_mask: int = 0,
) -> Node3D:
	if from_node == null:
		return null
	var best: Node3D = null
	var best_distance := max_range if max_range > 0.0 else INF
	for candidate: Node3D in _units:
		if candidate == from_node or not _is_alive(candidate):
			continue
		if not _can_target(candidate, team, include_neutral):
			continue
		if kind_mask != 0 and (kind_mask & (1 << int(candidate.get("unit_kind")))) == 0:
			continue
		var distance := from_node.global_position.distance_to(candidate.global_position)
		if distance < best_distance:
			best_distance = distance
			best = candidate
	return best


func find_nearest_enemy_hero(from_node: Node3D, max_range: float, team: int, lowest_hp: bool = false) -> Node3D:
	var best: Node3D = null
	var best_score := INF
	for candidate: Node3D in _units:
		if candidate == from_node or not _is_alive(candidate):
			continue
		if int(candidate.get("unit_kind")) != UnitKinds.Kind.HERO:
			continue
		if not _can_target(candidate, team, false):
			continue
		var distance := from_node.global_position.distance_to(candidate.global_position)
		if max_range > 0.0 and distance > max_range:
			continue
		var score := distance
		if lowest_hp:
			var health: HealthComponent = candidate.get("health") as HealthComponent
			if health != null:
				score = health.current_health + distance * 8.0
		if score < best_score:
			best_score = score
			best = candidate
	return best


func find_lowest_health_enemy(from_node: Node3D, max_range: float, team: int, kind_mask: int, include_neutral: bool = false) -> Node3D:
	var best: Node3D = null
	var best_health := INF
	for candidate: Node3D in _units:
		if candidate == from_node or not _is_alive(candidate):
			continue
		if not _can_target(candidate, team, include_neutral):
			continue
		if kind_mask != 0 and (kind_mask & (1 << int(candidate.get("unit_kind")))) == 0:
			continue
		var distance := from_node.global_position.distance_to(candidate.global_position)
		if max_range > 0.0 and distance > max_range:
			continue
		var health: HealthComponent = candidate.get("health") as HealthComponent
		var score := health.current_health if health != null else INF
		if score < best_health:
			best_health = score
			best = candidate
	return best


func find_nearest_ally(from_node: Node3D, max_range: float, team: int, kind_mask: int = 0) -> Node3D:
	var best: Node3D = null
	var best_distance := max_range if max_range > 0.0 else INF
	for candidate: Node3D in _units:
		if candidate == from_node or not _is_alive(candidate):
			continue
		if int(candidate.get("team")) != team:
			continue
		if kind_mask != 0 and (kind_mask & (1 << int(candidate.get("unit_kind")))) == 0:
			continue
		var distance := from_node.global_position.distance_to(candidate.global_position)
		if distance < best_distance:
			best_distance = distance
			best = candidate
	return best


func find_units_in_radius(
	center: Vector3,
	team: int,
	radius: float,
	include_neutral: bool = false,
	exclude: Node = null,
) -> Array[Node3D]:
	var result: Array[Node3D] = []
	for candidate: Node3D in _units:
		if candidate == exclude or not _is_alive(candidate):
			continue
		if not _can_target(candidate, team, include_neutral):
			continue
		if candidate.global_position.distance_to(center) <= radius + _combat_radius(candidate):
			result.append(candidate)
	return result


func find_allies_in_radius(center: Vector3, team: int, radius: float, heroes_only: bool = true) -> Array[Node3D]:
	var result: Array[Node3D] = []
	for candidate: Node3D in _units:
		if not _is_alive(candidate):
			continue
		if int(candidate.get("team")) != team:
			continue
		if heroes_only and int(candidate.get("unit_kind")) != UnitKinds.Kind.HERO:
			continue
		if candidate.global_position.distance_to(center) <= radius + _combat_radius(candidate):
			result.append(candidate)
	return result


func find_first_hostile_near(
	center: Vector3,
	team: int,
	radius: float,
	include_neutral: bool,
	exclude: Node = null,
) -> Node3D:
	var best: Node3D = null
	var best_distance := radius
	for candidate: Node3D in _units:
		if candidate == exclude or not _is_alive(candidate):
			continue
		if not _can_target(candidate, team, include_neutral):
			continue
		var distance := candidate.global_position.distance_to(center) - _combat_radius(candidate)
		if distance <= best_distance:
			best_distance = distance
			best = candidate
	return best


func find_nearest_neutral(center: Vector3, radius: float) -> Node3D:
	var best: Node3D = null
	var best_distance := radius
	for candidate: Node3D in _units:
		if not _is_alive(candidate):
			continue
		var kind := int(candidate.get("unit_kind"))
		if kind != UnitKinds.Kind.JUNGLE and kind != UnitKinds.Kind.BOSS:
			continue
		var distance := center.distance_to(candidate.global_position)
		if distance <= best_distance:
			best_distance = distance
			best = candidate
	return best


func find_nearest_boss(center: Vector3, radius: float) -> Node3D:
	var best: Node3D = null
	var best_distance := radius
	for candidate: Node3D in _units:
		if not _is_alive(candidate):
			continue
		var kind := int(candidate.get("unit_kind"))
		if kind != UnitKinds.Kind.BOSS and kind != UnitKinds.Kind.SIEGE_BOSS:
			continue
		var distance := center.distance_to(candidate.global_position)
		if distance <= best_distance:
			best_distance = distance
			best = candidate
	return best


func request_basic_attack(
	attacker: Node3D,
	target: Node3D,
	base_damage: float,
	damage_type: int,
	ranged: bool,
	projectile_speed: float,
) -> void:
	if not _is_alive(attacker) or not _is_alive(target):
		return
	var stats: UnitStats = attacker.get("stats") as UnitStats
	var damage := base_damage
	var crit := false
	if stats != null and stats.crit_chance > 0.0:
		crit = randf() < stats.crit_chance
		if crit:
			damage *= 1.65
	var data := DamageData.create(attacker, int(attacker.get("team")), damage, damage_type, &"basic_attack", true, crit)
	data.hit_position = target.global_position
	if ranged and projectile_manager != null:
		var color := TeamTypes.color(int(attacker.get("team")))
		var visual_color: Color = color
		if attacker.has_method("get_projectile_color"):
			visual_color = attacker.call("get_projectile_color")
		projectile_manager.call("spawn_homing", attacker, target, data, projectile_speed, visual_color)
	else:
		deal_damage(attacker, target, data)


func deal_damage(source: Node, target: Node, data: DamageData) -> float:
	if data == null or not _is_alive(target):
		return 0.0
	if target.has_method("can_receive_damage") and not bool(target.call("can_receive_damage")):
		return 0.0
	if source != null and is_instance_valid(source):
		var source_team := int(source.get("team"))
		if source_team == int(target.get("team")):
			return 0.0
		data.source = source
		data.source_team = source_team
	var target_stats: UnitStats = target.get("stats") as UnitStats
	var armor := target_stats.armor if target_stats != null else 20.0
	var magic_resist := target_stats.magic_resist if target_stats != null else 20.0
	var damage_reduction := target_stats.damage_reduction if target_stats != null else 0.0
	var amount := CombatMath.mitigate(data.raw_amount, data.damage_type, armor, magic_resist, damage_reduction)
	var source_stats: UnitStats = source.get("stats") as UnitStats if source != null and is_instance_valid(source) else null
	if source_stats != null and UnitKinds.is_neutral(int(target.get("unit_kind"))):
		amount *= 1.0 + source_stats.jungle_damage
	if source != null and is_instance_valid(source):
		var source_status: StatusComponent = source.get("status") as StatusComponent
		if source_status != null and source_status.has_buff(&"red_buff") and data.is_basic_attack:
			amount *= 1.12
	data.amount = amount
	var health: HealthComponent = target.get("health") as HealthComponent
	if health == null:
		return 0.0
	var applied := health.take_damage(data)
	if applied > 0.0 and source_stats != null and data.is_basic_attack and source_stats.lifesteal > 0.0:
		var source_health: HealthComponent = source.get("health") as HealthComponent
		if source_health != null:
			source_health.heal(applied * source_stats.lifesteal)
	damage_applied.emit(source, target, data)
	if _is_hero(target) and _is_hero(source) and data.can_trigger_tower_aggro:
		hero_damaged.emit(source, target, data)
	return applied


func apply_area_damage(
	source: Node3D,
	center: Vector3,
	radius: float,
	raw_damage: float,
	damage_type: int,
	ability_id: StringName,
	include_neutral: bool = false,
) -> int:
	if source == null:
		return 0
	var source_team := int(source.get("team"))
	var targets := find_units_in_radius(center, source_team, radius, include_neutral, source)
	var hit_count := 0
	for target: Node3D in targets:
		if UnitKinds.is_structure(int(target.get("unit_kind"))):
			continue
		var data := DamageData.create(source, source_team, raw_damage, damage_type, ability_id)
		data.hit_position = target.global_position
		deal_damage(source, target, data)
		hit_count += 1
	return hit_count


func apply_line_damage(
	source: Node3D,
	origin: Vector3,
	direction: Vector3,
	length: float,
	radius: float,
	raw_damage: float,
	damage_type: int,
	ability_id: StringName,
) -> int:
	if source == null:
		return 0
	var source_team := int(source.get("team"))
	var flat_direction := Vector3(direction.x, 0.0, direction.z).normalized()
	var targets := find_units_in_radius(origin + flat_direction * (length * 0.5), source_team, length * 0.5 + radius, false, source)
	var hit_count := 0
	for target: Node3D in targets:
		if UnitKinds.is_structure(int(target.get("unit_kind"))):
			continue
		var offset := target.global_position - origin
		offset.y = 0.0
		var along := clampf(offset.dot(flat_direction), 0.0, length)
		var closest := origin + flat_direction * along
		if target.global_position.distance_to(closest) > radius + _combat_radius(target):
			continue
		var data := DamageData.create(source, source_team, raw_damage, damage_type, ability_id)
		data.hit_position = target.global_position
		deal_damage(source, target, data)
		hit_count += 1
	return hit_count


func heal_allies(source: Node3D, center: Vector3, radius: float, amount: float) -> void:
	if source == null:
		return
	var team := int(source.get("team"))
	for ally: Node3D in find_allies_in_radius(center, team, radius, true):
		var health: HealthComponent = ally.get("health") as HealthComponent
		if health != null:
			health.heal(amount)


func spawn_skillshot(
	source: Node3D,
	origin: Vector3,
	direction: Vector3,
	data: DamageData,
	speed: float,
	max_distance: float,
	radius: float,
	color: Color,
) -> void:
	if projectile_manager != null:
		projectile_manager.call("spawn_linear", source, origin, direction, data, speed, max_distance, radius, color)


func spawn_effect_burst(center: Vector3, radius: float, color: Color) -> void:
	if effect_pool != null and effect_pool.has_method("spawn_burst"):
		effect_pool.call("spawn_burst", center, radius, color)


func spawn_effect_impact(position: Vector3, color: Color) -> void:
	if effect_pool != null and effect_pool.has_method("spawn_impact"):
		effect_pool.call("spawn_impact", position, color)


func notify_unit_killed(victim: Node3D, data: DamageData) -> void:
	unregister_unit(victim)
	var killer: Node = data.source if data != null else null
	unit_killed.emit(victim, killer, data)


func clear() -> void:
	_units.clear()


func _can_target(candidate: Node3D, team: int, include_neutral: bool) -> bool:
	var candidate_team := int(candidate.get("team"))
	if candidate_team == team:
		return false
	if candidate_team == TeamTypes.Team.NEUTRAL:
		return include_neutral
	return true


func _is_alive(node: Node) -> bool:
	if node == null or not is_instance_valid(node):
		return false
	if node.has_method("is_alive"):
		return bool(node.call("is_alive"))
	return true


func _is_hero(node: Node) -> bool:
	return node != null and is_instance_valid(node) and int(node.get("unit_kind")) == UnitKinds.Kind.HERO


func _combat_radius(node: Node3D) -> float:
	if node != null and node.has_method("get_combat_radius"):
		return float(node.call("get_combat_radius"))
	return 0.5
