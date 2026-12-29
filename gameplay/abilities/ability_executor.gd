class_name AbilityExecutor
extends RefCounted


static func validate_cast(hero: Node3D, definition: AbilityDefinition, _aim_point: Vector3) -> StringName:
	if hero == null or definition == null:
		return &"invalid"
	if definition.effect_type == AbilityTypes.Effect.PASSIVE:
		return &"passive"
	if definition.effect_type == AbilityTypes.Effect.EXECUTE:
		if _find_execute_target(hero, definition) == null:
			return &"no_target"
	return &""


static func cast(hero: Node3D, definition: AbilityDefinition, aim_point: Vector3) -> bool:
	if hero == null or definition == null:
		return false
	var combat_service: Node = hero.get("combat_service") as Node
	if combat_service == null:
		return false
	var stats: UnitStats = hero.get("stats") as UnitStats
	if stats == null:
		return false
	var direction := _aim_direction(hero, aim_point)
	var origin := hero.global_position
	var raw_damage := _calculate_damage(hero, definition, stats)
	match definition.effect_type:
		AbilityTypes.Effect.PROJECTILE:
			var projectile_origin := origin + direction * 1.15 + Vector3.UP * 1.1
			var data := DamageData.create(hero, int(hero.get("team")), raw_damage, definition.damage_type, definition.id)
			combat_service.call(
				"spawn_skillshot",
				hero,
				projectile_origin,
				direction,
				data,
				definition.projectile_speed,
				definition.range,
				definition.radius,
				definition.color,
			)
		AbilityTypes.Effect.DASH:
			var destination := origin + direction * minf(definition.range, _distance_to_aim(hero, aim_point))
			destination = ArenaLayout.clamp_to_playable(destination, 3.0)
			hero.global_position = Vector3(destination.x, 0.0, destination.z)
			var movement: MovementComponent = hero.get("movement") as MovementComponent
			if movement != null:
				movement.stop()
			combat_service.call("spawn_effect_burst", destination, maxf(definition.radius, 1.6), definition.color)
			combat_service.call("apply_area_damage", hero, destination, maxf(definition.radius, 1.6), raw_damage, definition.damage_type, definition.id, false)
		AbilityTypes.Effect.AREA_BURST:
			var center := origin + direction * minf(definition.range, _distance_to_aim(hero, aim_point))
			if definition.range <= 0.1:
				center = origin
			center = ArenaLayout.clamp_to_playable(center, 1.0)
			combat_service.call("spawn_effect_burst", center, definition.radius, definition.color)
			combat_service.call("apply_area_damage", hero, center, definition.radius, raw_damage, definition.damage_type, definition.id, false)
		AbilityTypes.Effect.HEAL_SHIELD:
			var health: HealthComponent = hero.get("health") as HealthComponent
			if health != null:
				if definition.heal_amount > 0.0:
					health.heal(definition.heal_amount + stats.ability_power * 0.25)
				if definition.shield_amount > 0.0:
					health.add_shield(definition.shield_amount + stats.ability_power * 0.3, definition.duration)
			if definition.range > 0.5:
				for ally: Node3D in combat_service.call("find_allies_in_radius", origin, int(hero.get("team")), definition.range, true):
					if ally == hero:
						continue
					var ally_health: HealthComponent = ally.get("health") as HealthComponent
					if ally_health != null:
						if definition.heal_amount > 0.0:
							ally_health.heal(definition.heal_amount * 0.8 + stats.ability_power * 0.2)
						if definition.shield_amount > 0.0:
							ally_health.add_shield(definition.shield_amount * 0.8 + stats.ability_power * 0.25, definition.duration)
			combat_service.call("spawn_effect_burst", origin, maxf(1.6, definition.radius), definition.color)
		AbilityTypes.Effect.BUFF:
			var status: StatusComponent = hero.get("status") as StatusComponent
			if status != null:
				status.add_buff(definition.id, maxf(definition.duration, 1.0), definition.bonuses)
			combat_service.call("spawn_effect_burst", origin, 2.2, definition.color)
		AbilityTypes.Effect.LINE_SHOT:
			combat_service.call(
				"apply_line_damage",
				hero,
				origin,
				direction,
				definition.range,
				definition.radius,
				raw_damage,
				definition.damage_type,
				definition.id,
			)
			combat_service.call("spawn_effect_burst", origin + direction * definition.range * 0.55, maxf(1.2, definition.radius * 1.5), definition.color)
		AbilityTypes.Effect.EXECUTE:
			var target := _find_execute_target(hero, definition)
			if target == null:
				return false
			var target_health: HealthComponent = target.get("health") as HealthComponent
			var missing_ratio := 0.0
			if target_health != null and target_health.max_health > 0.0:
				missing_ratio = 1.0 - target_health.current_health / target_health.max_health
			var execute_damage := raw_damage * (1.0 + missing_ratio * 0.45)
			var data := DamageData.create(hero, int(hero.get("team")), execute_damage, definition.damage_type, definition.id)
			data.hit_position = target.global_position
			combat_service.call("deal_damage", hero, target, data)
			combat_service.call("spawn_effect_impact", target.global_position, definition.color)
		_:
			return false
	return true


static func _find_execute_target(hero: Node3D, definition: AbilityDefinition) -> Node3D:
	var combat_service: Node = hero.get("combat_service") as Node
	if combat_service == null:
		return null
	var range_limit := definition.range + 1.5
	var target: Node3D = combat_service.call("find_nearest_enemy_hero", hero, range_limit, int(hero.get("team")), true) as Node3D
	if target != null:
		return target
	return combat_service.call("find_nearest_enemy", hero, range_limit, int(hero.get("team")), false, 0) as Node3D


static func _calculate_damage(hero: Node3D, definition: AbilityDefinition, stats: UnitStats) -> float:
	var scaling_stat := stats.attack_damage if definition.damage_type == DamageData.DamageType.PHYSICAL else stats.ability_power
	var level := 1
	if hero.has_method("get_level"):
		level = int(hero.call("get_level"))
	var level_factor := 1.0 + float(maxi(0, level - 1)) * 0.06
	return (definition.damage + scaling_stat * definition.scaling_ratio) * level_factor


static func _aim_direction(hero: Node3D, aim_point: Vector3) -> Vector3:
	var offset := aim_point - hero.global_position
	offset.y = 0.0
	if offset.length_squared() > 0.001:
		return offset.normalized()
	var forward := -hero.global_transform.basis.z
	forward.y = 0.0
	return forward.normalized()


static func _distance_to_aim(hero: Node3D, aim_point: Vector3) -> float:
	var offset := aim_point - hero.global_position
	offset.y = 0.0
	return offset.length()
