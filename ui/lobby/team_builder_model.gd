class_name TeamBuilderModel
extends RefCounted

const MAX_ALLY_SLOTS := 4
const MAX_ENEMY_SLOTS := 5

var player_hero_id: StringName = &"riftblade"
var player_battle_spell_id: StringName = &"heal"
var player_emblem_id: StringName = &"conquest"
var ally_count: int = 2
var enemy_count: int = 2
var ally_slots: Array[TeamSlotConfig] = []
var enemy_slots: Array[TeamSlotConfig] = []
var campaign_mode: bool = false
var campaign_stage_index: int = -1
var custom_override: bool = false


func _init() -> void:
	_ensure_slots()
	auto_fill_balanced()


func set_counts(new_ally_count: int, new_enemy_count: int) -> void:
	ally_count = clampi(new_ally_count, 0, MAX_ALLY_SLOTS)
	enemy_count = clampi(new_enemy_count, 1, MAX_ENEMY_SLOTS)
	_ensure_slots()


func set_player_hero(hero_id: StringName) -> void:
	if HeroCatalog.get_by_id(hero_id) != null:
		player_hero_id = hero_id


func set_player_loadout(spell_id: StringName, emblem_id: StringName) -> void:
	if BattleSpellCatalog.get_by_id(spell_id) != null:
		player_battle_spell_id = spell_id
	if EmblemCatalog.get_by_id(emblem_id) != null:
		player_emblem_id = emblem_id


func reset_slots(ally_slot_count: int, enemy_slot_count: int) -> void:
	_ensure_slots()
	for index in range(ally_slot_count):
		ally_slots[index] = TeamSlotConfig.new()
		ally_slots[index].slot_index = index
		ally_slots[index].hero_id = &"riftblade"
		ally_slots[index].lane = LaneTypes.Lane.MID
		ally_slots[index].persona_id = &"balanced"
		ally_slots[index].difficulty = 1
	for index in range(enemy_slot_count):
		enemy_slots[index] = TeamSlotConfig.new()
		enemy_slots[index].slot_index = index
		enemy_slots[index].hero_id = &"ironhide"
		enemy_slots[index].lane = LaneTypes.Lane.MID
		enemy_slots[index].persona_id = &"balanced"
		enemy_slots[index].difficulty = 1


func get_active_ally_slots() -> Array[TeamSlotConfig]:
	var result: Array[TeamSlotConfig] = []
	for index in range(ally_count):
		result.append(ally_slots[index])
	return result


func get_active_enemy_slots() -> Array[TeamSlotConfig]:
	var result: Array[TeamSlotConfig] = []
	for index in range(enemy_count):
		result.append(enemy_slots[index])
	return result


func auto_fill_balanced() -> void:
	_ensure_slots()
	var ally_ids := _balanced_ids(ally_count, 0, [player_hero_id])
	for index in range(ally_count):
		var hero_id: StringName = ally_ids[index] if index < ally_ids.size() else &"riftblade"
		_apply_slot_defaults(ally_slots[index], index, hero_id, 1)
	var enemy_ids := _balanced_ids(enemy_count, 1, [])
	for index in range(enemy_count):
		var hero_id: StringName = enemy_ids[index] if index < enemy_ids.size() else &"ironhide"
		_apply_slot_defaults(enemy_slots[index], index, hero_id, 1)


func apply_campaign_stage(
	stage: CampaignStageDefinition,
	override_enabled: bool,
	ally_override: int,
	enemy_override: int,
) -> void:
	if stage == null:
		return
	campaign_mode = true
	campaign_stage_index = stage.index
	custom_override = override_enabled
	ally_count = clampi(ally_override if override_enabled else stage.ally_count, 0, MAX_ALLY_SLOTS)
	enemy_count = clampi(enemy_override if override_enabled else stage.enemy_count, 1, MAX_ENEMY_SLOTS)
	_ensure_slots()
	var ally_ids := _balanced_ids(ally_count, 0, [player_hero_id])
	for index in range(ally_count):
		var hero_id: StringName = ally_ids[index] if index < ally_ids.size() else &"riftblade"
		_apply_slot_defaults(ally_slots[index], index, hero_id, 1)
	for index in range(enemy_count):
		var fallback_ids := _balanced_ids(enemy_count, 1, [])
		var hero_id: StringName = fallback_ids[index] if index < fallback_ids.size() else &"ironhide"
		if index < stage.enemy_hero_ids.size():
			hero_id = stage.enemy_hero_ids[index]
		var persona_id: StringName = &"balanced"
		if index < stage.enemy_persona_ids.size():
			persona_id = stage.enemy_persona_ids[index]
		else:
			persona_id = AIPersonaCatalog.default_persona_for_lane(HeroCatalog.get_by_id(hero_id).ai_lane_preference if HeroCatalog.get_by_id(hero_id) != null else LaneTypes.Lane.MID)
		_apply_slot_defaults(enemy_slots[index], index, hero_id, stage.enemy_difficulty)
		enemy_slots[index].persona_id = persona_id


func build_match_config() -> MatchConfig:
	_ensure_slots()
	var config := MatchConfig.new()
	config.mode = MatchConfig.Mode.CAMPAIGN if campaign_mode else MatchConfig.Mode.SKIRMISH
	config.campaign_stage_index = campaign_stage_index
	config.player_hero_id = player_hero_id
	config.player_battle_spell_id = player_battle_spell_id
	config.player_emblem_id = player_emblem_id
	config.custom_campaign_override = custom_override
	for index in range(ally_count):
		var slot := ally_slots[index].clone()
		slot.slot_index = index
		config.ally_slots.append(slot)
	for index in range(enemy_count):
		var slot := enemy_slots[index].clone()
		slot.slot_index = index
		config.enemy_slots.append(slot)
	return config


func get_hero_options() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for hero: HeroDefinition in HeroCatalog.all():
		result.append({
			"id": hero.id,
			"label": "%s — %s" % [hero.display_name, HeroRoles.display_name(hero.role)],
		})
	return result


func get_lane_options() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for lane: int in LaneTypes.all():
		result.append({"id": lane, "label": LaneTypes.display_name(lane)})
	return result


func get_persona_options(for_ally: bool) -> Array[Dictionary]:
	var allowed: Array[StringName] = []
	if for_ally and campaign_mode:
		allowed = CampaignStore.get_unlocked_personas()
	if not allowed.has(&"balanced"):
		allowed.append(&"balanced")
	var result: Array[Dictionary] = []
	for persona: AIPersonaDefinition in AIPersonaCatalog.all():
		if for_ally and campaign_mode and not allowed.has(persona.id):
			continue
		result.append({"id": persona.id, "label": persona.display_name})
	return result


func get_difficulty_options() -> Array[Dictionary]:
	return [
		{"id": 0, "label": "Rookie"},
		{"id": 1, "label": "Veteran"},
		{"id": 2, "label": "Master"},
	]


func get_spell_options() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for spell: BattleSpellDefinition in BattleSpellCatalog.all():
		result.append({"id": spell.id, "label": spell.display_name})
	return result


func get_emblem_options() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for emblem: EmblemDefinition in EmblemCatalog.all():
		result.append({"id": emblem.id, "label": emblem.display_name})
	return result


func _ensure_slots() -> void:
	while ally_slots.size() < MAX_ALLY_SLOTS:
		var slot := TeamSlotConfig.new()
		slot.slot_index = ally_slots.size()
		ally_slots.append(slot)
	while enemy_slots.size() < MAX_ENEMY_SLOTS:
		var slot := TeamSlotConfig.new()
		slot.slot_index = enemy_slots.size()
		enemy_slots.append(slot)
	for index in range(MAX_ALLY_SLOTS):
		ally_slots[index].slot_index = index
		if HeroCatalog.get_by_id(ally_slots[index].hero_id) == null:
			ally_slots[index].hero_id = &"riftblade"
		ally_slots[index].lane = clampi(ally_slots[index].lane, 0, 2)
		ally_slots[index].difficulty = clampi(ally_slots[index].difficulty, 0, 2)
	for index in range(MAX_ENEMY_SLOTS):
		enemy_slots[index].slot_index = index
		if HeroCatalog.get_by_id(enemy_slots[index].hero_id) == null:
			enemy_slots[index].hero_id = &"ironhide"
		enemy_slots[index].lane = clampi(enemy_slots[index].lane, 0, 2)
		enemy_slots[index].difficulty = clampi(enemy_slots[index].difficulty, 0, 2)


func _balanced_ids(count: int, variant: int, excluded: Array) -> Array[StringName]:
	var result: Array[StringName] = []
	var pool := HeroCatalog.auto_balanced_team(10, variant)
	for hero_id: StringName in pool:
		if excluded.has(hero_id):
			continue
		result.append(hero_id)
		if result.size() >= count:
			return result
	if result.size() < count:
		for hero_id: StringName in HeroCatalog.ids():
			if excluded.has(hero_id) or result.has(hero_id):
				continue
			result.append(hero_id)
			if result.size() >= count:
				break
	return result


func _apply_slot_defaults(slot: TeamSlotConfig, index: int, hero_id: StringName, difficulty: int) -> void:
	var definition := HeroCatalog.get_by_id(hero_id)
	slot.slot_index = index
	slot.hero_id = hero_id
	slot.lane = definition.ai_lane_preference if definition != null else LaneTypes.Lane.MID
	slot.persona_id = AIPersonaCatalog.default_persona_for_lane(slot.lane)
	slot.difficulty = clampi(difficulty, 0, 2)
