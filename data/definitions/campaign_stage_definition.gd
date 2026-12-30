class_name CampaignStageDefinition
extends Resource

@export var index: int = 0
@export var title: String = ""
@export_multiline var description: String = ""
@export var ally_count: int = 0
@export var enemy_count: int = 1
@export var enemy_hero_ids: Array[StringName] = []
@export var enemy_persona_ids: Array[StringName] = []
@export var enemy_difficulty: int = 0
@export var reward_gold: int = 300
@export var reward_persona_id: StringName = &""
@export var reward_text: String = ""
@export var custom_override_allowed: bool = true
