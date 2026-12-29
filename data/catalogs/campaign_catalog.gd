class_name CampaignCatalog
extends RefCounted

static var _stages: Array[CampaignStageDefinition] = []


static func _ensure_built() -> void:
	if not _stages.is_empty():
		return
	_stages = [
		_stage(0, "First Blood", "A solo duel in the mid lane. Learn movement, last-hitting, and turret safety.", 0, 1, [&"riftblade"], [&"duelist"], 0, &"support", "Unlocks Protective Support persona."),
		_stage(1, "Twin Blades", "Your first co-op skirmish. Hold two lanes against an aggressive duo.", 1, 2, [&"nightshade", &"embersage"], [&"duelist", &"hunter"], 0, &"hunter", "Unlocks Objective Hunter persona."),
		_stage(2, "Frozen Lane", "Control the river against a mage and marksman pairing.", 1, 2, [&"frostweaver", &"hawkeye"], [&"hunter", &"splitter"], 1, &"splitter", "Unlocks Split-Pusher persona."),
		_stage(3, "River Skirmish", "Three versus three. First major objective timing decides the match.", 2, 3, [&"ironhide", &"riftblade", &"embersage"], [&"balanced", &"duelist", &"hunter"], 1, &"", "Campaign reward cache."),
		_stage(4, "Jungle Pressure", "The enemy hunter will contest camps and bosses. Track the minimap.", 2, 3, [&"aegis", &"nightshade", &"stormshot"], [&"support", &"duelist", &"splitter"], 1, &"duelist", "Unlocks Aggressive Duelist persona."),
		_stage(5, "Outnumbered", "Three against four. Use the comeback economy and avoid isolated fights.", 2, 4, [&"ironhide", &"frostweaver", &"hawkeye", &"nightshade"], [&"balanced", &"hunter", &"splitter", &"duelist"], 1, &"", "Campaign reward cache."),
		_stage(6, "Siege Lines", "Four versus four. Coordinate lane pressure before the late boss spawns.", 3, 4, [&"aegis", &"dawnbreaker", &"embersage", &"stormshot"], [&"support", &"duelist", &"hunter", &"splitter"], 2, &"", "Campaign reward cache."),
		_stage(7, "Broken Vanguard", "Four against five. Defend base, trade side lanes, and punish overextension.", 3, 5, [&"ironhide", &"riftblade", &"nightshade", &"embersage", &"hawkeye"], [&"balanced", &"duelist", &"duelist", &"hunter", &"splitter"], 2, &"", "Campaign reward cache."),
		_stage(8, "Twin Bosses", "Four against five with faster objective timings. Smite and vision matter.", 3, 5, [&"aegis", &"dawnbreaker", &"frostweaver", &"stormshot", &"voidstep"], [&"support", &"duelist", &"hunter", &"splitter", &"duelist"], 2, &"", "Campaign reward cache."),
		_stage(9, "Championship Qualifier", "Full five versus five. Balanced teams, coordinated rotations, and boss control.", 4, 5, [&"ironhide", &"riftblade", &"voidstep", &"embersage", &"hawkeye"], [&"balanced", &"duelist", &"hunter", &"hunter", &"support"], 2, &"", "Campaign reward cache."),
		_stage(10, "Arena Elite", "Five versus five against a coordinated veteran squad. Every lane must be covered.", 4, 5, [&"aegis", &"dawnbreaker", &"nightshade", &"frostweaver", &"stormshot"], [&"support", &"duelist", &"duelist", &"hunter", &"splitter"], 2, &"", "Campaign reward cache."),
		_stage(11, "Arena Conquest Final", "The championship final. Full roster, maximum difficulty, and a late-game siege boss.", 4, 5, [&"aegis", &"dawnbreaker", &"voidstep", &"embersage", &"hawkeye"], [&"support", &"duelist", &"hunter", &"hunter", &"splitter"], 2, &"", "Arena Conquest completed."),
	]


static func _stage(
	index: int,
	title: String,
	description: String,
	ally_count: int,
	enemy_count: int,
	enemy_heroes: Array,
	enemy_personas: Array,
	difficulty: int,
	reward_persona: StringName,
	reward_text: String,
) -> CampaignStageDefinition:
	var stage := CampaignStageDefinition.new()
	stage.index = index
	stage.title = title
	stage.description = description
	stage.ally_count = clampi(ally_count, 0, 4)
	stage.enemy_count = clampi(enemy_count, 1, 5)
	for hero_id: Variant in enemy_heroes:
		stage.enemy_hero_ids.append(StringName(str(hero_id)))
	for persona_id: Variant in enemy_personas:
		stage.enemy_persona_ids.append(StringName(str(persona_id)))
	stage.enemy_difficulty = clampi(difficulty, 0, 2)
	stage.reward_persona_id = reward_persona
	stage.reward_text = reward_text
	stage.custom_override_allowed = true
	return stage


static func stage_count() -> int:
	_ensure_built()
	return _stages.size()


static func all() -> Array[CampaignStageDefinition]:
	_ensure_built()
	return _stages.duplicate()


static func get_stage(index: int) -> CampaignStageDefinition:
	_ensure_built()
	if index < 0 or index >= _stages.size():
		return null
	return _stages[index]


static func build_enemy_slots(stage: CampaignStageDefinition) -> Array[TeamSlotConfig]:
	var slots: Array[TeamSlotConfig] = []
	if stage == null:
		return slots
	for index in range(stage.enemy_count):
		var hero_id: StringName = &"riftblade"
		if index < stage.enemy_hero_ids.size():
			hero_id = stage.enemy_hero_ids[index]
		elif not stage.enemy_hero_ids.is_empty():
			hero_id = stage.enemy_hero_ids[index % stage.enemy_hero_ids.size()]
		var persona_id: StringName = &"balanced"
		if index < stage.enemy_persona_ids.size():
			persona_id = stage.enemy_persona_ids[index]
		elif not stage.enemy_persona_ids.is_empty():
			persona_id = stage.enemy_persona_ids[index % stage.enemy_persona_ids.size()]
		var slot := TeamSlotConfig.new()
		slot.slot_index = index
		slot.hero_id = hero_id
		slot.persona_id = persona_id
		slot.difficulty = stage.enemy_difficulty
		var hero := HeroCatalog.get_by_id(hero_id)
		slot.lane = hero.ai_lane_preference if hero != null else LaneTypes.Lane.MID
		slots.append(slot)
	return slots
