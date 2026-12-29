class_name BattleSpellCatalog
extends RefCounted

static var _cache: Dictionary = {}
static var _order: Array[StringName] = []


static func _ensure_built() -> void:
	if not _cache.is_empty():
		return
	_register(_spell(&"blink", "Blink", "Teleport a short distance toward the cursor.", BattleSpellTypes.Effect.BLINK, 75.0, 7.0, 0.0, Color(0.55, 0.72, 1.0)))
	_register(_spell(&"execute", "Execute", "Strike a nearby enemy hero for true damage, increased by missing health.", BattleSpellTypes.Effect.EXECUTE, 60.0, 5.0, 180.0, Color(1.0, 0.36, 0.32)))
	_register(_spell(&"heal", "Heal", "Restore health to yourself and nearby allied heroes.", BattleSpellTypes.Effect.HEAL, 60.0, 5.0, 180.0, Color(0.45, 0.95, 0.65)))
	_register(_spell(&"smite", "Monster Smite", "Deal heavy true damage to a nearby jungle monster or boss.", BattleSpellTypes.Effect.SMITE, 35.0, 6.0, 450.0, Color(0.95, 0.82, 0.3)))


static func _spell(
	id: StringName,
	display_name: String,
	description: String,
	effect: int,
	cooldown: float,
	spell_range: float,
	power: float,
	color: Color,
) -> BattleSpellDefinition:
	var spell := BattleSpellDefinition.new()
	spell.id = id
	spell.display_name = display_name
	spell.description = description
	spell.effect_type = effect
	spell.cooldown = cooldown
	spell.range = spell_range
	spell.power = power
	spell.color = color
	return spell


static func _register(spell: BattleSpellDefinition) -> void:
	_cache[spell.id] = spell
	_order.append(spell.id)


static func all() -> Array[BattleSpellDefinition]:
	_ensure_built()
	var result: Array[BattleSpellDefinition] = []
	for spell_id: StringName in _order:
		result.append(_cache[spell_id] as BattleSpellDefinition)
	return result


static func get_by_id(spell_id: StringName) -> BattleSpellDefinition:
	_ensure_built()
	return _cache.get(spell_id) as BattleSpellDefinition
