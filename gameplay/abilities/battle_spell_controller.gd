class_name BattleSpellController
extends Node

signal cooldown_changed

var hero: Node3D = null
var definition: BattleSpellDefinition = null
var cooldown_remaining: float = 0.0
var _cooldown_duration: float = 1.0


func setup(hero_node: Node3D, spell_id: StringName) -> void:
	hero = hero_node
	definition = BattleSpellCatalog.get_by_id(spell_id)
	cooldown_remaining = 0.0
	_cooldown_duration = definition.cooldown if definition != null else 1.0
	cooldown_changed.emit()


func tick(delta: float) -> void:
	if cooldown_remaining <= 0.0:
		return
	cooldown_remaining = maxf(0.0, cooldown_remaining - delta)
	if cooldown_remaining <= 0.0:
		cooldown_changed.emit()


func is_ready() -> bool:
	return definition != null and cooldown_remaining <= 0.0


func get_cooldown_ratio() -> float:
	if _cooldown_duration <= 0.0:
		return 0.0
	return clampf(cooldown_remaining / _cooldown_duration, 0.0, 1.0)


func try_cast(aim_point: Vector3) -> bool:
	if hero == null or definition == null or not is_ready():
		return false
	if hero.has_method("is_alive") and not bool(hero.call("is_alive")):
		return false
	var combat_service: Node = hero.get("combat_service") as Node
	if combat_service == null:
		return false
	var origin := hero.global_position
	var direction := _aim_direction(aim_point)
	var level := 1
	if hero.has_method("get_level"):
		level = int(hero.call("get_level"))
	match definition.effect_type:
		BattleSpellTypes.Effect.BLINK:
			var destination := ArenaLayout.clamp_to_playable(origin + direction * definition.range, 2.0)
			hero.global_position = Vector3(destination.x, 0.0, destination.z)
			var movement: MovementComponent = hero.get("movement") as MovementComponent
			if movement != null:
				movement.stop()
			combat_service.call("spawn_effect_burst", destination, 1.4, definition.color)
		BattleSpellTypes.Effect.EXECUTE:
			var target: Node3D = combat_service.call("find_nearest_enemy_hero", hero, definition.range + 1.0, int(hero.get("team")), true) as Node3D
			if target == null:
				return false
			var target_health: HealthComponent = target.get("health") as HealthComponent
			var missing_ratio := 0.0
			if target_health != null and target_health.max_health > 0.0:
				missing_ratio = 1.0 - target_health.current_health / target_health.max_health
			var damage := definition.power + float(level - 1) * 14.0 + definition.power * missing_ratio * 1.2
			var data := DamageData.create(hero, int(hero.get("team")), damage, DamageData.DamageType.TRUE, &"battle_spell_execute")
			data.hit_position = target.global_position
			combat_service.call("deal_damage", hero, target, data)
			combat_service.call("spawn_effect_impact", target.global_position, definition.color)
		BattleSpellTypes.Effect.HEAL:
			var amount := definition.power + float(level - 1) * 18.0
			var own_health: HealthComponent = hero.get("health") as HealthComponent
			if own_health != null:
				own_health.heal(amount)
			combat_service.call("heal_allies", hero, origin, definition.range, amount * 0.7)
			combat_service.call("spawn_effect_burst", origin, definition.range, definition.color)
		BattleSpellTypes.Effect.SMITE:
			var target: Node3D = combat_service.call("find_nearest_neutral", origin, definition.range) as Node3D
			if target == null:
				return false
			var damage := definition.power + float(level - 1) * 30.0
			var data := DamageData.create(hero, int(hero.get("team")), damage, DamageData.DamageType.TRUE, &"battle_spell_smite")
			data.hit_position = target.global_position
			combat_service.call("deal_damage", hero, target, data)
			combat_service.call("spawn_effect_impact", target.global_position, definition.color)
	var stats: UnitStats = hero.get("stats") as UnitStats
	var cdr := stats.cooldown_reduction if stats != null else 0.0
	_cooldown_duration = maxf(1.0, definition.cooldown * (1.0 - clampf(cdr, 0.0, 0.4)))
	cooldown_remaining = _cooldown_duration
	cooldown_changed.emit()
	return true


func _aim_direction(aim_point: Vector3) -> Vector3:
	var offset := aim_point - hero.global_position
	offset.y = 0.0
	if offset.length_squared() > 0.001:
		return offset.normalized()
	var forward := -hero.global_transform.basis.z
	forward.y = 0.0
	return forward.normalized()
