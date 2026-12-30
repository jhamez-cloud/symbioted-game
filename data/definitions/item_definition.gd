class_name ItemDefinition
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var category: int = ItemCategories.Category.PHYSICAL
@export var tier: int = 1
@export var cost: int = 300
@export var build_paths: Array[StringName] = []
@export var bonuses: Dictionary = {}
@export var accent_color: Color = Color.WHITE


func get_bonus_summary() -> String:
	var parts: PackedStringArray = []
	for key: Variant in bonuses:
		var value: Variant = bonuses[key]
		var label := String(key).replace("_", " ").capitalize()
		if String(key) in ["attack_speed", "cooldown_reduction", "crit_chance", "lifesteal", "damage_reduction", "jungle_damage", "gold_rate"]:
			parts.append("%s +%d%%" % [label, roundi(float(value) * 100.0)])
		else:
			parts.append("%s +%s" % [label, str(snappedf(float(value), 0.1))])
	return ", ".join(parts)
