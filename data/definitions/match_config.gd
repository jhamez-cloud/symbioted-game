class_name MatchConfig
extends Resource

enum Mode { SKIRMISH = 0, CAMPAIGN = 1 }

@export var mode: int = Mode.SKIRMISH
@export var campaign_stage_index: int = -1
@export var player_hero_id: StringName = &"riftblade"
@export var player_battle_spell_id: StringName = &"heal"
@export var player_emblem_id: StringName = &"conquest"
@export var ally_slots: Array[TeamSlotConfig] = []
@export var enemy_slots: Array[TeamSlotConfig] = []
@export var custom_campaign_override: bool = false


func get_ally_team_size() -> int:
	return 1 + ally_slots.size()


func get_enemy_team_size() -> int:
	return enemy_slots.size()


func validate() -> PackedStringArray:
	var errors: PackedStringArray = []
	if HeroCatalog.get_by_id(player_hero_id) == null:
		errors.append("Player hero is invalid.")
	if BattleSpellCatalog.get_by_id(player_battle_spell_id) == null:
		errors.append("Player battle spell is invalid.")
	if EmblemCatalog.get_by_id(player_emblem_id) == null:
		errors.append("Player emblem is invalid.")
	if ally_slots.size() > 4:
		errors.append("Co-op teammate count must be between 0 and 4.")
	if enemy_slots.size() < 1 or enemy_slots.size() > 5:
		errors.append("Opponent count must be between 1 and 5.")
	for slot: TeamSlotConfig in ally_slots:
		_validate_slot(slot, "An allied slot", errors)
	for slot: TeamSlotConfig in enemy_slots:
		_validate_slot(slot, "An enemy slot", errors)
	if mode == Mode.CAMPAIGN and CampaignCatalog.get_stage(campaign_stage_index) == null:
		errors.append("Campaign stage index is invalid.")
	return errors


func _validate_slot(slot: TeamSlotConfig, label: String, errors: PackedStringArray) -> void:
	if slot == null:
		errors.append("%s is missing." % label)
		return
	if HeroCatalog.get_by_id(slot.hero_id) == null:
		errors.append("%s has an invalid hero." % label)
	if not LaneTypes.all().has(slot.lane):
		errors.append("%s has an invalid lane." % label)
	if AIPersonaCatalog.get_by_id(slot.persona_id) == null:
		errors.append("%s has an invalid AI persona." % label)
	if slot.difficulty < 0 or slot.difficulty > 2:
		errors.append("%s has an invalid difficulty." % label)


func clone() -> MatchConfig:
	return duplicate(true) as MatchConfig
