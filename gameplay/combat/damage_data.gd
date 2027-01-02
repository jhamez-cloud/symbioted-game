class_name DamageData
extends RefCounted

enum DamageType { PHYSICAL = 0, MAGIC = 1, TRUE = 2 }

var source: Node = null
var source_team: int = TeamTypes.Team.NEUTRAL
var amount: float = 0.0
var raw_amount: float = 0.0
var damage_type: int = DamageType.PHYSICAL
var ability_id: StringName = &""
var is_basic_attack: bool = false
var is_crit: bool = false
var can_trigger_tower_aggro: bool = true
var hit_position: Vector3 = Vector3.ZERO


static func create(
	source_node: Node,
	source_team_id: int,
	raw_damage: float,
	type: int = DamageType.PHYSICAL,
	ability: StringName = &"",
	basic_attack: bool = false,
	crit: bool = false,
) -> DamageData:
	var data := DamageData.new()
	data.source = source_node
	data.source_team = source_team_id
	data.raw_amount = maxf(0.0, raw_damage)
	data.amount = data.raw_amount
	data.damage_type = type
	data.ability_id = ability
	data.is_basic_attack = basic_attack
	data.is_crit = crit
	return data
