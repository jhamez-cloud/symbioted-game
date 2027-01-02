class_name UnitStats
extends RefCounted

var max_health: float = 1000.0
var max_mana: float = 300.0
var hp_regen: float = 5.0
var mana_regen: float = 3.0
var attack_damage: float = 60.0
var ability_power: float = 0.0
var armor: float = 20.0
var magic_resist: float = 20.0
var move_speed: float = 5.5
var attack_range: float = 2.1
var attack_interval: float = 0.95
var attack_speed: float = 0.0
var cooldown_reduction: float = 0.0
var crit_chance: float = 0.0
var lifesteal: float = 0.0
var damage_reduction: float = 0.0
var jungle_damage: float = 0.0
var gold_rate: float = 0.0


func setup_from_hero(definition: HeroDefinition, level: int) -> void:
	var steps := float(maxi(0, level - 1))
	max_health = definition.base_health + definition.health_per_level * steps
	max_mana = definition.base_mana + definition.mana_per_level * steps
	hp_regen = definition.base_hp_regen + 0.45 * steps
	mana_regen = definition.base_mana_regen + 0.3 * steps
	attack_damage = definition.base_attack_damage + definition.attack_damage_per_level * steps
	ability_power = definition.base_ability_power + definition.ability_power_per_level * steps
	armor = definition.base_armor + definition.armor_per_level * steps
	magic_resist = definition.base_magic_resist + definition.magic_resist_per_level * steps
	move_speed = definition.base_move_speed
	attack_range = definition.base_attack_range
	attack_interval = definition.base_attack_interval
	attack_speed = 0.0
	cooldown_reduction = 0.0
	crit_chance = 0.0
	lifesteal = 0.0
	damage_reduction = 0.0
	jungle_damage = 0.0
	gold_rate = 0.0


func apply_bonuses(bonuses: Dictionary) -> void:
	for key: Variant in bonuses:
		var value := float(bonuses[key])
		match StringName(str(key)):
			&"max_health", &"health":
				max_health += value
			&"max_mana", &"mana":
				max_mana += value
			&"hp_regen":
				hp_regen += value
			&"mana_regen":
				mana_regen += value
			&"attack_damage":
				attack_damage += value
			&"ability_power":
				ability_power += value
			&"armor":
				armor += value
			&"magic_resist":
				magic_resist += value
			&"move_speed":
				move_speed += value
			&"attack_range":
				attack_range += value
			&"attack_speed":
				attack_speed += value
			&"cooldown_reduction":
				cooldown_reduction += value
			&"crit_chance":
				crit_chance += value
			&"lifesteal":
				lifesteal += value
			&"damage_reduction":
				damage_reduction += value
			&"jungle_damage":
				jungle_damage += value
			&"gold_rate":
				gold_rate += value
	cooldown_reduction = clampf(cooldown_reduction, 0.0, 0.4)
	crit_chance = clampf(crit_chance, 0.0, 1.0)
	lifesteal = clampf(lifesteal, 0.0, 0.5)
	damage_reduction = clampf(damage_reduction, 0.0, 0.6)


func get_attack_interval() -> float:
	return maxf(0.25, attack_interval / (1.0 + maxf(0.0, attack_speed)))
