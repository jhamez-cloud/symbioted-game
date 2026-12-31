class_name TacticalBrain
extends Node

signal action_changed(action: int)
signal team_order_finished

const MINION_MASK := (
	(1 << UnitKinds.Kind.MELEE_MINION)
	| (1 << UnitKinds.Kind.RANGED_MINION)
	| (1 << UnitKinds.Kind.SUPER_MINION)
)
const HERO_MASK := 1 << UnitKinds.Kind.HERO
const MINION_HERO_MASK := MINION_MASK | HERO_MASK
const STRUCTURE_MASK := (1 << UnitKinds.Kind.TURRET) | (1 << UnitKinds.Kind.CORE)
const NEUTRAL_MASK := (1 << UnitKinds.Kind.JUNGLE) | (1 << UnitKinds.Kind.BOSS) | (1 << UnitKinds.Kind.SIEGE_BOSS)

var hero: HeroUnit = null
var match_controller: Node = null
var persona: AIPersonaDefinition = null
var difficulty: int = 1
var lane: int = LaneTypes.Lane.MID
var decision: Dictionary = {}
var scan_interval: float = 0.3
var scan_timer: float = 0.0
var ability_timer: float = 0.4
var current_target: Node3D = null
var forced_order: StringName = &""
var forced_order_position: Vector3 = Vector3.INF
var forced_target: Node3D = null
var forced_order_timer: float = 0.0
var _last_action: int = -1
var _last_move_target: Vector3 = Vector3.INF
var _dodge_timer: float = 0.0
var _dodge_direction: Vector3 = Vector3.ZERO
var _kite_timer: float = 0.0
var _kite_direction: Vector3 = Vector3.ZERO


func setup(
	hero_node: HeroUnit,
	controller: Node,
	persona_definition: AIPersonaDefinition,
	difficulty_value: int,
	initial_decision: Dictionary,
) -> void:
	hero = hero_node
	match_controller = controller
	persona = persona_definition
	difficulty = clampi(difficulty_value, 0, 2)
	match difficulty:
		0:
			scan_interval = 0.45
		1:
			scan_interval = 0.3
		_:
			scan_interval = 0.2
	scan_timer = randf_range(0.0, scan_interval)
	ability_timer = randf_range(0.2, 0.7)
	var slot := hero.slot_config
	lane = slot.lane if slot != null else ArenaLayout.nearest_lane_to_position(hero.global_position)
	forced_order = &""
	forced_order_position = Vector3.INF
	forced_target = null
	forced_order_timer = 0.0
	apply_decision(initial_decision, &"initial")


func apply_decision(new_decision: Dictionary, _source: StringName = &"") -> void:
	if new_decision.is_empty():
		return
	decision = new_decision
	var action := int(decision.get("action", AIActions.Action.PUSH_MID))
	if action in [AIActions.Action.PUSH_TOP, AIActions.Action.PUSH_MID, AIActions.Action.PUSH_BOT]:
		lane = AIActions.target_lane(action)
	if action != _last_action:
		_last_action = action
		action_changed.emit(action)


func apply_team_order(order: StringName, target_position: Vector3 = Vector3.INF, target_unit: Node3D = null) -> void:
	forced_order = order
	forced_order_position = target_position
	forced_target = target_unit
	forced_order_timer = 8.0
	_last_move_target = Vector3.INF
	if order == &"group" or order == &"retreat" or order == &"defend_base":
		forced_target = null


func _physics_process(delta: float) -> void:
	if hero == null or not is_instance_valid(hero) or not hero.is_alive():
		return
	ability_timer = maxf(0.0, ability_timer - delta)
	if _dodge_timer > 0.0:
		_dodge_timer = maxf(0.0, _dodge_timer - delta)
		hero.set_direct_move(_dodge_direction)
		return
	if _kite_timer > 0.0:
		_kite_timer = maxf(0.0, _kite_timer - delta)
		hero.set_direct_move(_kite_direction)
		return
	if forced_order != &"":
		forced_order_timer = maxf(0.0, forced_order_timer - delta)
		if forced_order_timer <= 0.0:
			_clear_forced_order()
	scan_timer -= delta
	if scan_timer <= 0.0:
		scan_timer = scan_interval
		_scan_targets()
	if forced_order != &"" and forced_order_timer > 0.0:
		_execute_team_order()
		return
	_execute_decision()


func _clear_forced_order() -> void:
	forced_order = &""
	forced_order_position = Vector3.INF
	forced_target = null
	forced_order_timer = 0.0
	_last_move_target = Vector3.INF
	team_order_finished.emit()


func _scan_targets() -> void:
	if hero.global_position.distance_to(ArenaLayout.get_spawn_position(hero.team)) <= 5.0 and hero.health.current_health < hero.health.max_health * 0.88:
		hero.health.heal(hero.health.max_health * 0.06)
		hero.health.restore_mana(hero.health.max_mana * 0.08)
	var dodge := _detect_projectile_threat()
	if dodge.length_squared() > 0.01 and difficulty >= 1:
		_dodge_direction = dodge
		_dodge_timer = 0.28 if difficulty == 2 else 0.2
	if forced_target != null and _target_is_valid(forced_target):
		current_target = forced_target
		return
	var action := int(decision.get("action", AIActions.Action.PUSH_MID))
	if action == AIActions.Action.FARM_JUNGLE or action == AIActions.Action.CONTEST_BOSS:
		var combat_service := _combat_service()
		if combat_service != null:
			if action == AIActions.Action.CONTEST_BOSS:
				current_target = combat_service.call("find_nearest_boss", hero.global_position, 34.0) as Node3D
				if current_target == null:
					current_target = combat_service.call("find_nearest_neutral", hero.global_position, 26.0) as Node3D
			else:
				current_target = combat_service.call("find_nearest_neutral", hero.global_position, 26.0) as Node3D
		return
	var priority := int(decision.get("target_priority", TargetPriorities.Priority.MINIONS))
	current_target = _select_target(priority)


func _select_target(priority: int) -> Node3D:
	var combat_service := _combat_service()
	if combat_service == null:
		return null
	if priority == TargetPriorities.Priority.TOWER:
		var structure: Node3D = combat_service.call("find_nearest_enemy", hero, 12.0, hero.team, false, STRUCTURE_MASK) as Node3D
		if structure != null and _is_safe_to_attack_structure(structure):
			return structure
	if priority == TargetPriorities.Priority.LOWEST_HP_HERO:
		var lowest_hero: Node3D = combat_service.call("find_nearest_enemy_hero", hero, 14.0, hero.team, true) as Node3D
		if lowest_hero != null:
			return lowest_hero
	if priority == TargetPriorities.Priority.MINIONS:
		var lowest_minion: Node3D = combat_service.call("find_lowest_health_enemy", hero, 8.5, hero.team, MINION_MASK, false) as Node3D
		if lowest_minion != null:
			return lowest_minion
	if priority == TargetPriorities.Priority.BOSS:
		var boss: Node3D = combat_service.call("find_nearest_boss", hero.global_position, 26.0) as Node3D
		if boss != null:
			return boss
	var nearest_unit: Node3D = combat_service.call("find_nearest_enemy", hero, 9.0, hero.team, false, MINION_HERO_MASK) as Node3D
	if nearest_unit != null:
		return nearest_unit
	return combat_service.call("find_nearest_enemy_hero", hero, 13.0, hero.team, false) as Node3D


func _execute_decision() -> void:
	var action := int(decision.get("action", AIActions.Action.PUSH_MID))
	if action == AIActions.Action.RECALL_HEAL:
		if hero.recalling:
			return
		if _is_safe_to_recall():
			hero.start_recall()
			return
		_move_toward(ArenaLayout.get_spawn_position(hero.team))
		return
	if hero.recalling:
		hero.cancel_recall()
	match action:
		AIActions.Action.DEFEND_BASE:
			_defend_base()
		AIActions.Action.FARM_JUNGLE:
			_farm_jungle()
		AIActions.Action.CONTEST_BOSS:
			_contest_boss()
		AIActions.Action.GANK_ENEMY:
			_gank_enemy()
		_:
			_push_lane()


func _execute_team_order() -> void:
	if hero.recalling and forced_order != &"retreat":
		hero.cancel_recall()
	match forced_order:
		&"group":
			var player := _player_hero()
			if player != null and player.is_alive():
				var enemy := _nearest_enemy_hero(7.0)
				if enemy != null:
					_engage(enemy)
				elif hero.global_position.distance_to(player.global_position) > 4.5:
					_move_toward(player.global_position)
				else:
					hero.movement.stop()
			else:
				_move_toward(ArenaLayout.get_spawn_position(hero.team))
		&"retreat":
			var spawn := ArenaLayout.get_spawn_position(hero.team)
			if hero.global_position.distance_to(spawn) <= 3.0:
				hero.movement.stop()
				return
			if hero.health.current_health < hero.health.max_health * 0.4 and _is_safe_to_recall():
				if not hero.recalling:
					hero.start_recall()
				return
			_move_toward(spawn)
		&"attack_target":
			if forced_target != null and _target_is_valid(forced_target):
				_engage(forced_target)
			elif forced_order_position.x < 1.0e6:
				_move_toward(forced_order_position)
		&"defend_base":
			_defend_base()
		&"attack":
			var enemy := _nearest_enemy_hero(8.0)
			if enemy != null:
				_engage(enemy)
			elif forced_order_position.x < 1.0e6:
				_move_toward(forced_order_position)
		_:
			if forced_order_position.x < 1.0e6:
				_move_toward(forced_order_position)


func _defend_base() -> void:
	var base_position := ArenaLayout.get_base_position(hero.team)
	var threat := _nearest_enemy_unit(17.0)
	if threat != null and threat.global_position.distance_to(base_position) <= 24.0:
		_engage(threat)
		return
	if hero.global_position.distance_to(base_position) > 6.0:
		_move_toward(base_position)
	else:
		hero.movement.stop()


func _farm_jungle() -> void:
	var combat_service := _combat_service()
	if combat_service == null:
		return
	var target: Node3D = combat_service.call("find_nearest_boss", hero.global_position, 38.0) as Node3D
	if target == null:
		target = combat_service.call("find_nearest_neutral", hero.global_position, 30.0) as Node3D
	if target != null:
		_engage(target)
		return
	var jungle_manager: Node = match_controller.call("get_jungle_manager") if match_controller.has_method("get_jungle_manager") else null
	if jungle_manager != null and jungle_manager.has_method("get_nearest_camp_position"):
		var camp_position: Vector3 = jungle_manager.call("get_nearest_camp_position", hero.global_position, false) as Vector3
		_move_toward(camp_position)
		return
	_push_lane()


func _contest_boss() -> void:
	var combat_service := _combat_service()
	if combat_service == null:
		return
	var target: Node3D = combat_service.call("find_nearest_boss", hero.global_position, 38.0) as Node3D
	if target == null:
		target = combat_service.call("find_nearest_neutral", hero.global_position, 30.0) as Node3D
	if target != null:
		_engage(target)
		return
	var boss_status: Dictionary = {}
	if match_controller.has_method("get_boss_status"):
		boss_status = match_controller.call("get_boss_status") as Dictionary
	var destination := ArenaLayout.get_mid_boss_position()
	var late_resolved := bool(boss_status.get("late_resolved", false))
	if bool(boss_status.get("late_alive", false)) or (not late_resolved and float(boss_status.get("late_spawn_in", 999.0)) <= 0.0):
		destination = boss_status.get("late_position", ArenaLayout.get_late_boss_position()) as Vector3
	elif bool(boss_status.get("mid_alive", false)):
		destination = boss_status.get("mid_position", ArenaLayout.get_mid_boss_position()) as Vector3
	_move_toward(destination)


func _gank_enemy() -> void:
	var target := _nearest_enemy_hero(0.0)
	if target != null:
		_engage(target)
		return
	_push_lane()


func _push_lane() -> void:
	var combat_service := _combat_service()
	if combat_service == null:
		return
	var target := current_target
	if target != null and not _target_is_valid(target):
		target = null
	if target != null and int(target.get("unit_kind")) == UnitKinds.Kind.TURRET and not _is_safe_to_attack_structure(target):
		target = combat_service.call("find_nearest_enemy", hero, 9.0, hero.team, false, MINION_HERO_MASK) as Node3D
	if target != null:
		_engage(target)
		return
	var progress := ArenaLayout.nearest_progress_on_lane(hero.team, lane, hero.global_position)
	var target_progress := minf(0.96, progress + 0.14)
	var destination := ArenaLayout.sample_lane(hero.team, lane, target_progress)
	if hero.global_position.distance_to(destination) > 2.2:
		_move_toward(destination)
	else:
		hero.movement.stop()


func _engage(target: Node3D) -> void:
	if target == null or not _target_is_valid(target):
		current_target = null
		hero.combat.clear_target()
		return
	if int(target.get("unit_kind")) == UnitKinds.Kind.TURRET and not _is_safe_to_attack_structure(target):
		return
	if hero.combat.is_in_range(target):
		hero.movement.stop()
		_last_move_target = Vector3.INF
		hero.combat.set_target(target)
		_try_use_abilities(target)
		_try_use_battle_spell(target)
		if hero.hero_definition.ranged and difficulty >= 1 and hero.health.current_health < hero.health.max_health * 0.48:
			var offset := hero.global_position - target.global_position
			offset.y = 0.0
			if offset.length() < 2.8 and offset.length_squared() > 0.01:
				_kite_direction = offset.normalized()
				_kite_timer = 0.55
	else:
		hero.combat.clear_target()
		_move_toward(target.global_position)


func _try_use_abilities(target: Node3D) -> void:
	if hero.ability_controller == null or ability_timer > 0.0:
		return
	var health := hero.health
	var distance := hero.global_position.distance_to(target.global_position)
	for index in range(hero.ability_controller.runtimes.size() - 1, -1, -1):
		var runtime := hero.ability_controller.get_runtime(index)
		if runtime == null or not runtime.is_ready():
			continue
		var definition := runtime.definition
		if definition.mana_cost > health.current_mana:
			continue
		if definition.effect_type == AbilityTypes.Effect.PASSIVE:
			continue
		if definition.effect_type == AbilityTypes.Effect.EXECUTE and distance > definition.range + 1.5:
			continue
		if definition.effect_type in [AbilityTypes.Effect.PROJECTILE, AbilityTypes.Effect.AREA_BURST, AbilityTypes.Effect.LINE_SHOT, AbilityTypes.Effect.DASH] and distance > definition.range + 3.0:
			continue
		if definition.effect_type in [AbilityTypes.Effect.HEAL_SHIELD, AbilityTypes.Effect.BUFF] and health.current_health > health.max_health * 0.72:
			continue
		if difficulty == 0 and randf() > 0.55:
			continue
		if difficulty == 1 and randf() > 0.86:
			continue
		if hero.cast_ability(index, target.global_position):
			ability_timer = 0.9 + randf() * 0.55
			return
	ability_timer = 0.25


func _try_use_battle_spell(target: Node3D) -> void:
	if hero.battle_spell_controller == null or not hero.battle_spell_controller.is_ready():
		return
	var definition := hero.battle_spell_controller.definition
	if definition == null:
		return
	var distance := hero.global_position.distance_to(target.global_position)
	var used := false
	match definition.effect_type:
		BattleSpellTypes.Effect.HEAL:
			if hero.health.current_health < hero.health.max_health * 0.45:
				used = hero.use_battle_spell(hero.global_position)
		BattleSpellTypes.Effect.EXECUTE:
			if int(target.get("unit_kind")) == UnitKinds.Kind.HERO and distance <= definition.range + 1.5:
				var target_health: HealthComponent = target.get("health") as HealthComponent
				if target_health != null and target_health.current_health < target_health.max_health * 0.35:
					used = hero.use_battle_spell(target.global_position)
		BattleSpellTypes.Effect.SMITE:
			if UnitKinds.is_neutral(int(target.get("unit_kind"))) and distance <= definition.range + 1.0:
				used = hero.use_battle_spell(target.global_position)
		BattleSpellTypes.Effect.BLINK:
			if forced_order == &"retreat" and hero.health.current_health < hero.health.max_health * 0.3:
				used = hero.use_battle_spell(ArenaLayout.get_spawn_position(hero.team))
	if used:
		ability_timer = 0.45


func _is_safe_to_attack_structure(structure: Node3D) -> bool:
	if structure == null:
		return false
	if structure.has_method("can_receive_damage") and not bool(structure.call("can_receive_damage")):
		return false
	if int(structure.get("unit_kind")) == UnitKinds.Kind.CORE:
		return true
	return _has_allied_minion_near(structure, 11.8)


func _has_allied_minion_near(structure: Node3D, radius: float) -> bool:
	var combat_service := _combat_service()
	if combat_service == null:
		return false
	for unit: Node3D in combat_service.call("get_units"):
		if int(unit.get("team")) != hero.team:
			continue
		if not UnitKinds.is_minion(int(unit.get("unit_kind"))):
			continue
		if unit.global_position.distance_to(structure.global_position) <= radius:
			return true
	return false


func _is_safe_to_recall() -> bool:
	var combat_service := _combat_service()
	if combat_service == null:
		return false
	var threat: Node3D = combat_service.call("find_nearest_enemy", hero, 9.0, hero.team, false, MINION_HERO_MASK) as Node3D
	return threat == null


func _nearest_enemy_hero(max_range: float) -> Node3D:
	var combat_service := _combat_service()
	if combat_service == null:
		return null
	return combat_service.call("find_nearest_enemy_hero", hero, max_range, hero.team, true) as Node3D


func _nearest_enemy_unit(max_range: float) -> Node3D:
	var combat_service := _combat_service()
	if combat_service == null:
		return null
	return combat_service.call("find_nearest_enemy", hero, max_range, hero.team, false, MINION_HERO_MASK) as Node3D


func _detect_projectile_threat() -> Vector3:
	var combat_service := _combat_service()
	if combat_service == null:
		return Vector3.ZERO
	var projectile_manager: Node = combat_service.get("projectile_manager") as Node
	if projectile_manager == null or not projectile_manager.has_method("get_active_projectiles"):
		return Vector3.ZERO
	for projectile: Projectile in projectile_manager.call("get_active_projectiles"):
		if projectile == null or projectile.homing or projectile.data == null:
			continue
		if projectile.data.source_team == hero.team:
			continue
		var offset := hero.global_position - projectile.global_position
		offset.y = 0.0
		var direction := Vector3(projectile.direction.x, 0.0, projectile.direction.z).normalized()
		var along := offset.dot(direction)
		if along < 0.0 or along > 8.5:
			continue
		var perpendicular := Vector3(-direction.z, 0.0, direction.x)
		var lateral := offset.dot(perpendicular)
		if absf(lateral) > 2.3:
			continue
		var side := -signf(lateral) if absf(lateral) > 0.05 else 1.0
		return perpendicular * side
	return Vector3.ZERO


func _move_toward(target_position: Vector3) -> void:
	if _last_move_target == Vector3.INF or _last_move_target.distance_to(target_position) > 1.2 or not hero.movement.has_move_target:
		_last_move_target = target_position
		hero.movement.move_to(ArenaLayout.clamp_to_playable(target_position))


func _target_is_valid(target: Node3D) -> bool:
	if target == null or not is_instance_valid(target):
		return false
	if target.has_method("is_alive") and not bool(target.call("is_alive")):
		return false
	return TeamTypes.is_hostile(hero.team, int(target.get("team")))


func _combat_service() -> Node:
	return hero.combat_service if hero != null else null


func _player_hero() -> HeroUnit:
	if match_controller != null and match_controller.has_method("get_player_hero"):
		return match_controller.call("get_player_hero") as HeroUnit
	return null
