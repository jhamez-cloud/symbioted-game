class_name MatchController
extends Node3D

signal match_time_changed(seconds: float)
signal score_changed(blue_kills: int, red_kills: int)
signal team_gold_changed(blue_gold: int, red_gold: int)
signal structure_changed(structure: StructureUnit)
signal callout_posted(speaker: String, message: String)
signal team_order_issued(order: StringName, target_position: Vector3)
signal ping_emitted(ping_type: StringName, world_position: Vector3)
signal team_chat_emitted(speaker: String, message: String)
signal hero_respawn_changed(hero: HeroUnit, remaining: float)
signal match_ended(winner_team: int, reason: StringName, summary: Dictionary)
signal match_failed(errors: PackedStringArray)

var config: MatchConfig = null
var running: bool = false
var match_time: float = 0.0
var winner_team: int = TeamTypes.Team.NEUTRAL
var end_reason: StringName = &""

var combat_service: CombatService = null
var projectile_manager: ProjectileManager = null
var effect_pool: EffectPool = null
var arena_builder: ArenaBuilder = null
var structure_manager: StructureManager = null
var lane_manager: LaneManager = null
var jungle_manager: JungleManager = null
var economy_manager: EconomyManager = null
var respawn_manager: RespawnManager = null
var ai_director: AIDirector = null
var camera_rig: CameraRig = null
var player_controller: PlayerController = null
var player_hero: HeroUnit = null
var blue_heroes: Array[HeroUnit] = []
var red_heroes: Array[HeroUnit] = []

var _units_root: Node3D = null
var _heroes_root: Node3D = null
var _minions_root: Node3D = null
var _neutral_root: Node3D = null
var _structures_root: Node3D = null
var _last_second: int = -1


func start_match(new_config: MatchConfig) -> bool:
	if running:
		return false
	if new_config == null:
		match_failed.emit(PackedStringArray(["Match configuration is missing."]))
		return false
	var errors := new_config.validate()
	if not errors.is_empty():
		match_failed.emit(errors)
		return false
	_free_previous_match()
	config = new_config.clone()
	_clear_runtime_references()
	match_time = 0.0
	winner_team = TeamTypes.Team.NEUTRAL
	end_reason = &""
	_last_second = -1
	_create_world_roots()
	_create_services()
	_create_arena()
	_create_structures()
	_create_lane_and_jungle_systems()
	_create_economy_and_respawn_systems()
	_spawn_heroes()
	_create_ai_and_controls()
	running = true
	set_physics_process(true)
	GlobalEventBus.match_started.emit(config)
	return true


func forfeit_match() -> void:
	if not running:
		return
	_end_match(TeamTypes.enemy_of(TeamTypes.Team.BLUE), &"forfeit")


func trigger_team_command(order: StringName, target_position: Vector3 = Vector3.INF, target_unit: Node3D = null) -> void:
	if order == &"group":
		target_position = player_hero.global_position if player_hero != null and is_instance_valid(player_hero) else Vector3.INF
	elif order == &"retreat":
		target_position = ArenaLayout.get_spawn_position(TeamTypes.Team.BLUE)
	elif order == &"attack_target":
		if target_unit == null or not is_instance_valid(target_unit):
			return
		target_position = target_unit.global_position
	issue_team_order(order, target_position, target_unit)
	issue_ping(order, target_position if target_position.x < 1.0e6 else (player_hero.global_position if player_hero != null and is_instance_valid(player_hero) else Vector3.ZERO))


func shutdown() -> void:
	running = false
	set_physics_process(false)
	if lane_manager != null:
		lane_manager.set_running(false)
	if jungle_manager != null:
		jungle_manager.set_running(false)
	if ai_director != null:
		ai_director.set_running(false)
	if player_controller != null:
		player_controller.set_enabled(false)
	if camera_rig != null:
		camera_rig.set_process_unhandled_input(false)
	if respawn_manager != null:
		respawn_manager.clear()
	if projectile_manager != null:
		projectile_manager.clear_all()
	if combat_service != null:
		combat_service.clear()


func get_player_hero() -> HeroUnit:
	return player_hero


func get_camera_rig() -> CameraRig:
	return camera_rig


func get_player_controller() -> PlayerController:
	return player_controller


func get_jungle_manager() -> JungleManager:
	return jungle_manager


func get_structure_manager() -> StructureManager:
	return structure_manager


func get_economy_manager() -> EconomyManager:
	return economy_manager


func get_boss_status() -> Dictionary:
	if jungle_manager == null:
		return {}
	return jungle_manager.get_boss_status()


func get_match_time() -> float:
	return match_time


func get_score() -> Dictionary:
	var score := {
		"blue_kills": 0,
		"red_kills": 0,
		"blue_deaths": 0,
		"red_deaths": 0,
		"blue_gold": 0,
		"red_gold": 0,
		"blue_towers": [3, 3, 3],
		"red_towers": [3, 3, 3],
		"blue_core": 1.0,
		"red_core": 1.0,
		"duration": match_time,
	}
	if economy_manager != null:
		var economy_score := economy_manager.get_score()
		for key: Variant in economy_score:
			score[key] = economy_score[key]
	if structure_manager != null:
		score["blue_towers"] = structure_manager.get_alive_turret_counts(TeamTypes.Team.BLUE)
		score["red_towers"] = structure_manager.get_alive_turret_counts(TeamTypes.Team.RED)
		var blue_core := structure_manager.get_core(TeamTypes.Team.BLUE)
		var red_core := structure_manager.get_core(TeamTypes.Team.RED)
		score["blue_core"] = _health_ratio(blue_core)
		score["red_core"] = _health_ratio(red_core)
	return score


func get_summary() -> Dictionary:
	var player_stats: Dictionary = {}
	if economy_manager != null and player_hero != null:
		player_stats = economy_manager.get_hero_stats(player_hero)
	return {
		"winner": winner_team,
		"reason": end_reason,
		"duration": match_time,
		"score": get_score(),
		"player_stats": player_stats,
		"mode": config.mode if config != null else MatchConfig.Mode.SKIRMISH,
		"campaign_stage_index": config.campaign_stage_index if config != null else -1,
	}


func build_ai_context(hero: HeroUnit) -> Dictionary:
	var team := hero.team if hero != null else TeamTypes.Team.BLUE
	var enemy_team := TeamTypes.enemy_of(team)
	var ally_gold := economy_manager.get_team_gold(team) if economy_manager != null else 0
	var enemy_gold := economy_manager.get_team_gold(enemy_team) if economy_manager != null else 0
	var boss := get_boss_status()
	var ally_towers: Array[int] = [3, 3, 3]
	var enemy_towers: Array[int] = [3, 3, 3]
	if structure_manager != null:
		ally_towers = structure_manager.get_alive_turret_counts(team)
		enemy_towers = structure_manager.get_alive_turret_counts(enemy_team)
	return {
		"gold_diff": ally_gold - enemy_gold,
		"ally_towers": ally_towers,
		"enemy_towers": enemy_towers,
		"mid_boss_in": int(boss.get("mid_spawn_in", 0.0)),
		"late_boss_in": int(boss.get("late_spawn_in", 0.0)),
		"mid_boss_alive": bool(boss.get("mid_alive", false)),
		"late_boss_alive": bool(boss.get("late_alive", false)),
		"late_boss_resolved": bool(boss.get("late_resolved", false)),
		"match_time": int(match_time),
	}


func get_hero_snapshots() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for hero: HeroUnit in blue_heroes:
		_append_hero_snapshot(result, hero)
	for hero: HeroUnit in red_heroes:
		_append_hero_snapshot(result, hero)
	return result


func quick_buy_for_player() -> bool:
	if player_hero == null or not is_instance_valid(player_hero):
		return false
	return player_hero.quick_buy()


func issue_team_order(order: StringName, target_position: Vector3 = Vector3.INF, target_unit: Node3D = null) -> void:
	if not running:
		return
	if ai_director != null:
		ai_director.apply_team_order(order, target_position, target_unit)
	team_order_issued.emit(order, target_position)
	GlobalEventBus.team_order_issued.emit(order, target_position)


func issue_ping(ping_type: StringName, world_position: Vector3) -> void:
	if not running:
		return
	ping_emitted.emit(ping_type, world_position)
	GlobalEventBus.ping_issued.emit(ping_type, world_position)


func issue_chat_command(message: String) -> void:
	if not running:
		return
	var cleaned := message.strip_edges()
	if cleaned.is_empty():
		return
	cleaned = cleaned.substr(0, 160)
	if ai_director != null and ai_director.has_method("apply_chat_command"):
		ai_director.call("apply_chat_command", cleaned)
	team_chat_emitted.emit("You", cleaned)
	callout_posted.emit("You", cleaned)


func _physics_process(delta: float) -> void:
	if not running:
		return
	match_time += delta
	var second := int(match_time)
	if second != _last_second:
		_last_second = second
		match_time_changed.emit(match_time)


func _create_world_roots() -> void:
	_units_root = Node3D.new()
	_units_root.name = "Units"
	add_child(_units_root)
	_heroes_root = Node3D.new()
	_heroes_root.name = "Heroes"
	_units_root.add_child(_heroes_root)
	_minions_root = Node3D.new()
	_minions_root.name = "Minions"
	_units_root.add_child(_minions_root)
	_neutral_root = Node3D.new()
	_neutral_root.name = "Neutral"
	_units_root.add_child(_neutral_root)
	_structures_root = Node3D.new()
	_structures_root.name = "Structures"
	_units_root.add_child(_structures_root)


func _create_services() -> void:
	effect_pool = EffectPool.new()
	effect_pool.name = "EffectPool"
	add_child(effect_pool)
	combat_service = CombatService.new()
	combat_service.name = "CombatService"
	add_child(combat_service)
	projectile_manager = ProjectileManager.new()
	projectile_manager.name = "ProjectileManager"
	add_child(projectile_manager)
	combat_service.setup(projectile_manager, effect_pool)
	projectile_manager.setup(combat_service)


func _create_arena() -> void:
	arena_builder = ArenaBuilder.new()
	arena_builder.name = "Arena"
	add_child(arena_builder)
	arena_builder.build()


func _create_structures() -> void:
	structure_manager = StructureManager.new()
	structure_manager.name = "StructureManager"
	add_child(structure_manager)
	structure_manager.setup(self, combat_service, _structures_root)
	structure_manager.structure_destroyed.connect(_on_structure_destroyed)


func _create_lane_and_jungle_systems() -> void:
	lane_manager = LaneManager.new()
	lane_manager.name = "LaneManager"
	add_child(lane_manager)
	lane_manager.setup(
		self,
		combat_service,
		_minions_root,
		[config.get_ally_team_size(), config.get_enemy_team_size()],
	)
	jungle_manager = JungleManager.new()
	jungle_manager.name = "JungleManager"
	add_child(jungle_manager)
	jungle_manager.setup(self, combat_service, _neutral_root)


func _create_economy_and_respawn_systems() -> void:
	economy_manager = EconomyManager.new()
	economy_manager.name = "EconomyManager"
	add_child(economy_manager)
	economy_manager.setup(self, combat_service, lane_manager, structure_manager, jungle_manager)
	economy_manager.score_changed.connect(_on_economy_score_changed)
	economy_manager.team_gold_changed.connect(_on_team_gold_changed)
	economy_manager.boss_reward.connect(_on_boss_reward)
	respawn_manager = RespawnManager.new()
	respawn_manager.name = "RespawnManager"
	add_child(respawn_manager)
	respawn_manager.setup(self)
	respawn_manager.hero_respawn_changed.connect(_on_hero_respawn_changed)


func _spawn_heroes() -> void:
	var player_definition := HeroCatalog.get_by_id(config.player_hero_id)
	var player_slot := TeamSlotConfig.new()
	player_slot.slot_index = 0
	player_slot.hero_id = config.player_hero_id
	player_slot.lane = player_definition.ai_lane_preference if player_definition != null else LaneTypes.Lane.MID
	player_slot.persona_id = &"balanced"
	player_slot.difficulty = 0
	var blue_total := 1 + config.ally_slots.size()
	player_hero = UnitFactory.create_hero(
		_heroes_root,
		player_definition,
		TeamTypes.Team.BLUE,
		player_slot,
		combat_service,
		true,
		config.player_battle_spell_id,
		config.player_emblem_id,
		_spawn_position(TeamTypes.Team.BLUE, 0, blue_total),
	)
	blue_heroes.append(player_hero)
	player_hero.died.connect(_on_hero_died)
	for index in range(config.ally_slots.size()):
		var slot := config.ally_slots[index].clone()
		slot.slot_index = index + 1
		var definition := HeroCatalog.get_by_id(slot.hero_id)
		if definition == null:
			definition = HeroCatalog.get_by_id(&"riftblade")
		var ally := UnitFactory.create_hero(
			_heroes_root,
			definition,
			TeamTypes.Team.BLUE,
			slot,
			combat_service,
			false,
			_default_spell_for_hero(definition),
			_default_emblem_for_hero(definition),
			_spawn_position(TeamTypes.Team.BLUE, index + 1, blue_total),
		)
		blue_heroes.append(ally)
		ally.died.connect(_on_hero_died)
	var red_total := config.enemy_slots.size()
	for index in range(config.enemy_slots.size()):
		var slot := config.enemy_slots[index].clone()
		slot.slot_index = index
		var definition := HeroCatalog.get_by_id(slot.hero_id)
		if definition == null:
			definition = HeroCatalog.get_by_id(&"riftblade")
		var enemy := UnitFactory.create_hero(
			_heroes_root,
			definition,
			TeamTypes.Team.RED,
			slot,
			combat_service,
			false,
			_default_spell_for_hero(definition),
			_default_emblem_for_hero(definition),
			_spawn_position(TeamTypes.Team.RED, index, red_total),
		)
		red_heroes.append(enemy)
		enemy.died.connect(_on_hero_died)
	economy_manager.set_heroes(blue_heroes, red_heroes)


func _create_ai_and_controls() -> void:
	var blue_ai: Array[HeroUnit] = []
	for hero: HeroUnit in blue_heroes:
		if hero != player_hero:
			blue_ai.append(hero)
	ai_director = AIDirector.new()
	ai_director.name = "AIDirector"
	add_child(ai_director)
	ai_director.setup(self, blue_ai, red_heroes, player_hero)
	ai_director.callout_posted.connect(_on_ai_callout)
	camera_rig = CameraRig.new()
	camera_rig.name = "CameraRig"
	add_child(camera_rig)
	camera_rig.setup(player_hero)
	player_controller = PlayerController.new()
	player_controller.name = "PlayerController"
	add_child(player_controller)
	player_controller.setup(player_hero, camera_rig, self)


func _spawn_position(team: int, index: int, total: int) -> Vector3:
	var base := ArenaLayout.get_spawn_position(team)
	var enemy_base := ArenaLayout.get_base_position(TeamTypes.enemy_of(team))
	var toward := enemy_base - base
	toward.y = 0.0
	toward = toward.normalized()
	var lateral := Vector3(-toward.z, 0.0, toward.x)
	var lateral_offset := (float(index) - float(total - 1) * 0.5) * 2.1
	var forward_offset := 1.8 + float(index) * 0.35
	return ArenaLayout.clamp_to_playable(base + lateral * lateral_offset + toward * forward_offset, 3.0)


func _default_spell_for_hero(definition: HeroDefinition) -> StringName:
	if definition == null:
		return &"heal"
	match definition.role:
		HeroRoles.Role.TANK:
			return &"heal"
		HeroRoles.Role.ASSASSIN:
			return &"smite"
		HeroRoles.Role.MAGE:
			return &"blink"
		HeroRoles.Role.MARKSMAN, HeroRoles.Role.FIGHTER:
			return &"execute"
	return &"heal"


func _default_emblem_for_hero(definition: HeroDefinition) -> StringName:
	if definition == null:
		return &"conquest"
	match definition.role:
		HeroRoles.Role.TANK:
			return &"fortitude"
		HeroRoles.Role.ASSASSIN:
			return &"wildheart"
		HeroRoles.Role.MAGE:
			return &"arcana"
		HeroRoles.Role.MARKSMAN:
			return &"alacrity"
		HeroRoles.Role.FIGHTER:
			return &"conquest"
	return &"conquest"


func _on_hero_died(unit: UnitActor, killer: Node, _data: DamageData) -> void:
	var hero := unit as HeroUnit
	if hero == null:
		return
	if respawn_manager != null:
		respawn_manager.schedule(hero)
	var killer_hero := killer as HeroUnit
	if killer_hero != null and killer_hero != hero:
		callout_posted.emit(killer_hero.display_name, "Eliminated %s." % hero.display_name)
	else:
		callout_posted.emit("Arena", "%s has fallen." % hero.display_name)


func _on_structure_destroyed(structure: StructureUnit) -> void:
	if not running or structure == null:
		return
	if structure.unit_kind == UnitKinds.Kind.CORE:
		_end_match(TeamTypes.enemy_of(structure.team), &"core_destroyed")
		return
	if structure.unit_kind == UnitKinds.Kind.TURRET and structure.tier == ArenaLayout.TURRET_TIER_BASE:
		var attacker_team := TeamTypes.enemy_of(structure.team)
		if lane_manager != null:
			lane_manager.unlock_super_minions(attacker_team, structure.lane)
			lane_manager.spawn_super_minion(attacker_team, structure.lane)
		callout_posted.emit(
			"Arena",
			"%s base turret destroyed — super minions deployed in %s." % [
				TeamTypes.display_name(attacker_team),
				LaneTypes.short_name(structure.lane),
			],
		)
	structure_changed.emit(structure)


func _on_economy_score_changed(blue_kills: int, red_kills: int) -> void:
	score_changed.emit(blue_kills, red_kills)


func _on_team_gold_changed(blue_gold: int, red_gold: int) -> void:
	team_gold_changed.emit(blue_gold, red_gold)


func _on_boss_reward(kind: int, team: int, lane: int) -> void:
	if kind == 1:
		callout_posted.emit("Arena", "%s claimed the mid boss — team shield active." % TeamTypes.display_name(team))
	elif kind == 2:
		callout_posted.emit(
			"Arena",
			"%s claimed the Siege Titan — super siege marching in %s." % [
				TeamTypes.display_name(team),
				LaneTypes.short_name(lane),
			],
		)


func _on_hero_respawn_changed(hero: HeroUnit, remaining: float) -> void:
	hero_respawn_changed.emit(hero, remaining)


func _on_ai_callout(speaker: String, message: String) -> void:
	callout_posted.emit(speaker, message)


func _end_match(winner: int, reason: StringName) -> void:
	if not running:
		return
	running = false
	winner_team = winner
	end_reason = reason
	set_physics_process(false)
	if lane_manager != null:
		lane_manager.set_running(false)
	if jungle_manager != null:
		jungle_manager.set_running(false)
	if ai_director != null:
		ai_director.set_running(false)
	if player_controller != null:
		player_controller.set_enabled(false)
	var summary := get_summary()
	match_ended.emit(winner, reason, summary)
	GlobalEventBus.match_ended.emit(winner, reason)


func _append_hero_snapshot(result: Array[Dictionary], hero: HeroUnit) -> void:
	if hero == null or not is_instance_valid(hero):
		return
	result.append({
		"position": hero.global_position,
		"team": hero.team,
		"alive": hero.is_alive(),
		"is_player": hero == player_hero,
		"display_name": hero.display_name,
		"health_ratio": _health_ratio(hero),
	})


func _health_ratio(unit: Node) -> float:
	if unit == null or not is_instance_valid(unit):
		return 0.0
	var health := unit.get("health") as HealthComponent
	if health == null or health.max_health <= 0.0:
		return 0.0
	return clampf(health.current_health / health.max_health, 0.0, 1.0)


func _clear_runtime_references() -> void:
	blue_heroes.clear()
	red_heroes.clear()
	player_hero = null
	combat_service = null
	projectile_manager = null
	effect_pool = null
	arena_builder = null
	structure_manager = null
	lane_manager = null
	jungle_manager = null
	economy_manager = null
	respawn_manager = null
	ai_director = null
	camera_rig = null
	player_controller = null


func _free_previous_match() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
