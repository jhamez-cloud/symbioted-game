class_name BattleSpellDefinition
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var effect_type: int = BattleSpellTypes.Effect.HEAL
@export var cooldown: float = 60.0
@export var range: float = 5.0
@export var power: float = 160.0
@export var color: Color = Color(0.5, 0.9, 0.65)
