class_name HeroUnit
extends UnitActor

signal gold_changed(amount: int)
signal level_changed(new_level: int, old_level: int)
signal inventory_changed
signal recall_started
signal recall_cancelled
signal recall_finished
signal ability_cast(index: int, ability_id: StringName)

const STARTING_GOLD := 500

var hero_definition: HeroDefinition = null
var level: int = 1
var progression: ProgressionModel = null
var inventory: InventoryModel = null
var slot_config: TeamSlotConfig = null
var is_player_controlled: bool = false
var battle_spell_id: StringName = &"heal"
var emblem_id: StringName = &"conquest"
var recalling: bool = false
var recall_timer: float = 0.0
var commanded_target: Node3D = null
var _chase_retarget_timer: float = 0.0
var _stats_initialized: bool = false
var _passive_trigger_cooldown: float = 0.0
var _passive_low_hp_cooldown: float = 0.0
var _combat_signals_connected: bool = false

@onready var ability_controller: AbilityController = %AbilityController
@onready var battle_spell_controller: BattleSpellController = %BattleSpellController


func _ready() -> void:
	super._ready()
	progression = ProgressionModel.new()
	inventory = InventoryModel.new()
	progression.level_changed.connect(_on_level_changed)
	inventory.item_added.connect(_on_inventory_changed)
	inventory.item_sold.connect(_on_inventory_changed)
	inventory.changed.connect(_on_gold_changed)


func setup_hero(
	definition: HeroDefinition,
	team_id: int,
	config: TeamSlotConfig,
	service: Node,
	player_controlled: bool,
	spell_id: StringName,
	selected_emblem_id: StringName,
) -> void:
	hero_definition = definition.duplicate_runtime()
	slot_config = config
	is_player_controlled = player_controlled
	battle_spell_id = spell_id
	emblem_id = selected_emblem_id
	team = team_id
	unit_kind = UnitKinds.Kind.HERO
	display_name = hero_definition.display_name
	combat_service = service
	stats = UnitStats.new()
	inventory.setup(STARTING_GOLD)
	_recalculate_stats(true)
	ability_controller.setup(self, hero_definition)
	battle_spell_controller.setup(self, battle_spell_id)
	UnitVisualFactory.populate_hero(visual_root, hero_definition, team, is_player_controlled)
	if combat_service != null:
		if not _combat_signals_connected:
			combat_service.damage_applied.connect(_on_damage_applied)
			combat_service.hero_damaged.connect(_on_hero_damaged)
			_combat_signals_connected = true
		if combat_service.has_method("register_unit"):
			combat_service.call("register_unit", self)
	health.damaged.connect(_on_health_damaged)


func _physics_process(delta: float) -> void:
	if not is_alive():
		return
	if ability_controller != null:
		ability_controller.tick(delta)
	if battle_spell_controller != null:
		battle_spell_controller.tick(delta)
	_passive_trigger_cooldown = maxf(0.0, _passive_trigger_cooldown - delta)
	_passive_low_hp_cooldown = maxf(0.0, _passive_low_hp_cooldown - delta)
	if recalling:
		recall_timer -= delta
		if recall_timer <= 0.0:
			_finish_recall()
		return
	_update_attack_chase(delta)


func get_level() -> int:
	return level


func get_combat_radius() -> float:
	return 0.55


func issue_move_command(world_position: Vector3) -> void:
	if not is_alive():
		return
	cancel_recall()
	_clear_command_target()
	movement.move_to(ArenaLayout.clamp_to_playable(world_position))


func issue_attack_command(target: Node3D) -> void:
	if not is_alive() or target == null or not is_instance_valid(target):
		return
	if target.has_method("is_alive") and not bool(target.call("is_alive")):
		return
	if not TeamTypes.is_hostile(team, int(target.get("team"))):
		return
	cancel_recall()
	commanded_target = target
	combat.set_target(target)
	_chase_retarget_timer = 0.0
	if not combat.is_in_range(target):
		movement.move_to(ArenaLayout.clamp_to_playable(target.global_position))


func set_direct_move(direction: Vector3) -> void:
	if not is_alive():
		return
	cancel_recall()
	_clear_command_target()
	movement.set_direct_direction(direction)


func cast_ability(index: int, aim_point: Vector3) -> bool:
	if not is_alive() or ability_controller == null:
		return false
	cancel_recall()
	_clear_command_target()
	movement.face_position(aim_point)
	movement.stop()
	var result := ability_controller.try_cast(index, aim_point)
	if result:
		ability_cast.emit(index, ability_controller.get_runtime(index).definition.id)
	return result


func use_battle_spell(aim_point: Vector3) -> bool:
	if not is_alive() or battle_spell_controller == null:
		return false
	cancel_recall()
	_clear_command_target()
	movement.face_position(aim_point)
	movement.stop()
	return battle_spell_controller.try_cast(aim_point)


func start_recall() -> void:
	if not is_alive() or recalling:
		return
	recalling = true
	recall_timer = 3.0
	_clear_command_target()
	movement.stop()
	recall_started.emit()


func cancel_recall() -> void:
	if not recalling:
		return
	recalling = false
	recall_timer = 0.0
	recall_cancelled.emit()


func add_gold(base_amount: int, apply_rate: bool = true) -> void:
	if base_amount <= 0:
		return
	var amount := base_amount
	if apply_rate:
		amount = roundi(float(base_amount) * (1.0 + stats.gold_rate))
	inventory.add_gold(amount)


func add_experience(amount: float) -> void:
	if amount <= 0.0:
		return
	progression.add_experience(amount)


func buy_item(item_id: StringName) -> bool:
	return inventory.buy_item(item_id)


func sell_item(slot: int) -> bool:
	return inventory.sell_item(slot)


func quick_buy() -> bool:
	for item_id: StringName in ItemCatalog.get_quick_buy_ids(hero_definition.id):
		if inventory.can_buy(item_id) and inventory.buy_item(item_id):
			return true
	var category := _quick_buy_category()
	for item: ItemDefinition in ItemCatalog.get_by_category(category):
		if item.tier == 1 and inventory.can_buy(item.id) and inventory.buy_item(item.id):
			return true
	return false


func get_respawn_time() -> float:
	return 8.0 + float(level) * 1.15


func respawn_at(world_position: Vector3) -> void:
	recalling = false
	recall_timer = 0.0
	_clear_command_target()
	revive_at(world_position)


func get_ability_cooldown_ratio(index: int) -> float:
	if ability_controller == null:
		return 0.0
	return ability_controller.get_cooldown_ratio(index)


func get_battle_spell_cooldown_ratio() -> float:
	if battle_spell_controller == null:
		return 0.0
	return battle_spell_controller.get_cooldown_ratio()


func _recalculate_stats(is_initial: bool = false) -> void:
	if hero_definition == null:
		return
	stats.setup_from_hero(hero_definition, level)
	if hero_definition.passive != null:
		stats.apply_bonuses(hero_definition.passive.bonuses)
	var emblem := EmblemCatalog.get_by_id(emblem_id)
	if emblem != null:
		stats.apply_bonuses(emblem.bonuses)
	if inventory != null:
		stats.apply_bonuses(inventory.get_bonuses())
	if status != null:
		stats.apply_bonuses(status.get_active_bonuses())
	if not _stats_initialized or is_initial:
		health.configure(stats.max_health, stats.max_mana, stats.hp_regen, stats.mana_regen, true, true)
		_stats_initialized = true
	else:
		health.update_limits(stats.max_health, stats.max_mana, stats.hp_regen, stats.mana_regen)
	if movement != null:
		movement.set_speed(stats.move_speed)
	if combat != null:
		combat.configure_from_stats(stats, hero_definition.ranged, hero_definition.projectile_speed)
	stats_changed.emit()


func _update_attack_chase(delta: float) -> void:
	if commanded_target == null:
		return
	if not is_instance_valid(commanded_target):
		_clear_command_target()
		return
	if commanded_target.has_method("is_alive") and not bool(commanded_target.call("is_alive")):
		_clear_command_target()
		return
	if combat.is_in_range(commanded_target):
		movement.stop()
		return
	_chase_retarget_timer -= delta
	if _chase_retarget_timer <= 0.0:
		_chase_retarget_timer = 0.22
		movement.move_to(ArenaLayout.clamp_to_playable(commanded_target.global_position))


func _clear_command_target() -> void:
	commanded_target = null
	if combat != null:
		combat.clear_target()


func _finish_recall() -> void:
	recalling = false
	recall_timer = 0.0
	global_position = ArenaLayout.get_spawn_position(team)
	health.heal(health.max_health * 0.65)
	health.restore_mana(health.max_mana)
	movement.stop()
	recall_finished.emit()


func _on_health_damaged(_data: DamageData, applied: float) -> void:
	if applied > 0.0:
		cancel_recall()


func _on_health_died(data: DamageData) -> void:
	cancel_recall()
	_clear_command_target()
	super._on_health_died(data)


func _on_level_changed(new_level: int, old_level: int) -> void:
	level = new_level
	_recalculate_stats(false)
	health.restore_mana(health.max_mana * 0.25)
	level_changed.emit(new_level, old_level)


func _on_inventory_changed(_item_id: StringName, _slot: int) -> void:
	_recalculate_stats(false)
	inventory_changed.emit()


func _on_gold_changed() -> void:
	gold_changed.emit(inventory.gold)


func _on_damage_applied(source: Node, target: Node, data: DamageData) -> void:
	if source != self or hero_definition == null or hero_definition.passive == null:
		return
	var trigger := hero_definition.passive.passive_trigger
	if trigger == AbilityTypes.PassiveTrigger.MOVE_SPEED_ON_HIT and data.is_basic_attack and _passive_trigger_cooldown <= 0.0:
		status.add_buff(&"passive_speed", 2.0, {"move_speed": hero_definition.passive.trigger_value})
		_passive_trigger_cooldown = 4.0
	elif trigger == AbilityTypes.PassiveTrigger.SPELL_VAMP and not data.is_basic_attack and _passive_trigger_cooldown <= 0.0:
		health.heal(data.amount * hero_definition.passive.trigger_value)
		_passive_trigger_cooldown = 1.5
	if target == null:
		return


func _on_hero_damaged(_attacker: Node, victim: Node, _data: DamageData) -> void:
	if victim != self or hero_definition == null or hero_definition.passive == null:
		return
	if hero_definition.passive.passive_trigger != AbilityTypes.PassiveTrigger.LOW_HP_SHIELD:
		return
	if _passive_low_hp_cooldown > 0.0:
		return
	if health.current_health > health.max_health * 0.35:
		return
	var shield_value := hero_definition.passive.trigger_value if hero_definition.passive.trigger_value > 0.0 else 150.0
	health.add_shield(shield_value, 3.0)
	_passive_low_hp_cooldown = 25.0


func _quick_buy_category() -> int:
	match hero_definition.role:
		HeroRoles.Role.MAGE:
			return ItemCategories.Category.MAGIC
		HeroRoles.Role.TANK:
			return ItemCategories.Category.DEFENSE
		HeroRoles.Role.MARKSMAN, HeroRoles.Role.ASSASSIN, HeroRoles.Role.FIGHTER:
			return ItemCategories.Category.PHYSICAL
	return ItemCategories.Category.PHYSICAL
