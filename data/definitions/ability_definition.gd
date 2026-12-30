class_name AbilityDefinition
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var effect_type: int = AbilityTypes.Effect.PROJECTILE
@export var is_ultimate: bool = false
@export var cooldown: float = 6.0
@export var mana_cost: float = 40.0
@export var range: float = 8.0
@export var radius: float = 2.0
@export var damage: float = 80.0
@export var scaling_ratio: float = 0.6
@export var damage_type: int = DamageData.DamageType.MAGIC
@export var projectile_speed: float = 18.0
@export var duration: float = 0.0
@export var heal_amount: float = 0.0
@export var shield_amount: float = 0.0
@export var bonuses: Dictionary = {}
@export var passive_trigger: int = AbilityTypes.PassiveTrigger.NONE
@export var trigger_value: float = 0.0
@export var color: Color = Color(0.4, 0.8, 1.0)


func duplicate_runtime() -> AbilityDefinition:
	return duplicate(true) as AbilityDefinition
