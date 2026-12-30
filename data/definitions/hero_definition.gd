class_name HeroDefinition
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var lore: String = ""
@export var role: int = HeroRoles.Role.FIGHTER
@export var difficulty: int = 1

@export_group("Base Stats")
@export var base_health: float = 1000.0
@export var health_per_level: float = 110.0
@export var base_mana: float = 300.0
@export var mana_per_level: float = 35.0
@export var base_hp_regen: float = 6.0
@export var base_mana_regen: float = 4.0
@export var base_attack_damage: float = 65.0
@export var attack_damage_per_level: float = 6.0
@export var base_ability_power: float = 0.0
@export var ability_power_per_level: float = 0.0
@export var base_armor: float = 25.0
@export var armor_per_level: float = 3.0
@export var base_magic_resist: float = 25.0
@export var magic_resist_per_level: float = 2.5
@export var base_move_speed: float = 5.6
@export var base_attack_range: float = 2.1
@export var base_attack_interval: float = 0.95
@export var ranged: bool = false
@export var projectile_speed: float = 20.0

@export_group("Kit")
@export var passive: AbilityDefinition
@export var abilities: Array[AbilityDefinition] = []
@export var recommended_items: Array[StringName] = []
@export var ai_lane_preference: int = LaneTypes.Lane.MID

@export_group("Presentation")
@export var model_scene_path: String = ""
@export var accent_color: Color = Color(0.45, 0.8, 1.0)


func duplicate_runtime() -> HeroDefinition:
	return duplicate(true) as HeroDefinition
