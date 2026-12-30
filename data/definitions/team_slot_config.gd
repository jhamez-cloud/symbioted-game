class_name TeamSlotConfig
extends Resource

@export var slot_index: int = 0
@export var hero_id: StringName = &"riftblade"
@export var lane: int = LaneTypes.Lane.MID
@export var persona_id: StringName = &"balanced"
@export var difficulty: int = 1


func clone() -> TeamSlotConfig:
	return duplicate(true) as TeamSlotConfig
