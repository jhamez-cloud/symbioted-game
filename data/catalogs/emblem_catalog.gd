class_name EmblemCatalog
extends RefCounted

static var _cache: Dictionary = {}
static var _order: Array[StringName] = []


static func _ensure_built() -> void:
	if _cache.is_empty():
		_register(_emblem(&"conquest", "Conquest", "Balanced offensive emblem for physical and hybrid heroes.", "Gold Hunter", "Sharp Edge", {"attack_damage": 12.0, "ability_power": 8.0}, Color(1.0, 0.62, 0.32)))
		_register(_emblem(&"fortitude", "Fortitude", "Frontline emblem that rewards surviving the first engage.", "Tenacity", "Aegis", {"max_health": 180.0, "armor": 15.0}, Color(0.35, 0.8, 0.58)))
		_register(_emblem(&"arcana", "Arcana", "Spell-focused emblem with faster rotations.", "Mystic Flow", "Focus", {"ability_power": 18.0, "cooldown_reduction": 0.08}, Color(0.7, 0.48, 1.0)))
		_register(_emblem(&"alacrity", "Alacrity", "Marksman emblem for attack cadence and footspeed.", "Rapid Fire", "Fleet Foot", {"attack_speed": 0.12, "move_speed": 0.4}, Color(0.45, 0.86, 1.0)))
		_register(_emblem(&"wildheart", "Wildheart", "Jungle emblem for faster clears and objective pressure.", "Beast Slayer", "Trailblazer", {"jungle_damage": 0.15, "max_health": 100.0}, Color(0.9, 0.74, 0.3)))
		_register(_emblem(&"tempo", "Tempo", "Roaming emblem that keeps cooldowns and movement high.", "Quick Step", "Flow State", {"cooldown_reduction": 0.1, "move_speed": 0.5}, Color(0.42, 0.78, 1.0)))


static func _emblem(
	id: StringName,
	display_name: String,
	description: String,
	primary_talent: String,
	secondary_talent: String,
	bonuses: Dictionary,
	color: Color,
) -> EmblemDefinition:
	var emblem := EmblemDefinition.new()
	emblem.id = id
	emblem.display_name = display_name
	emblem.description = description
	emblem.primary_talent = primary_talent
	emblem.secondary_talent = secondary_talent
	emblem.bonuses = bonuses
	emblem.color = color
	return emblem


static func _register(emblem: EmblemDefinition) -> void:
	_cache[emblem.id] = emblem
	_order.append(emblem.id)


static func all() -> Array[EmblemDefinition]:
	_ensure_built()
	var result: Array[EmblemDefinition] = []
	for emblem_id: StringName in _order:
		result.append(_cache[emblem_id] as EmblemDefinition)
	return result


static func get_by_id(emblem_id: StringName) -> EmblemDefinition:
	_ensure_built()
	return _cache.get(emblem_id) as EmblemDefinition
