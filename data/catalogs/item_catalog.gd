class_name ItemCatalog
extends RefCounted

static var _cache: Dictionary = {}
static var _order: Array[StringName] = []


static func _ensure_built() -> void:
	if not _cache.is_empty():
		return
	_build()


static func all() -> Array[ItemDefinition]:
	_ensure_built()
	var result: Array[ItemDefinition] = []
	for item_id: StringName in _order:
		result.append(_cache[item_id] as ItemDefinition)
	return result


static func get_by_id(item_id: StringName) -> ItemDefinition:
	_ensure_built()
	return _cache.get(item_id) as ItemDefinition


static func get_by_category(category: int) -> Array[ItemDefinition]:
	_ensure_built()
	var result: Array[ItemDefinition] = []
	for item_id: StringName in _order:
		var item := _cache[item_id] as ItemDefinition
		if item.category == category:
			result.append(item)
	return result


static func get_quick_buy_ids(hero_id: StringName) -> Array[StringName]:
	var hero := HeroCatalog.get_by_id(hero_id)
	if hero != null and not hero.recommended_items.is_empty():
		return hero.recommended_items.duplicate()
	var result: Array[StringName] = []
	for item: ItemDefinition in get_by_category(ItemCategories.Category.PHYSICAL):
		if item.tier == 1:
			result.append(item.id)
			break
	return result


static func _item(
	id: StringName,
	display_name: String,
	description: String,
	category: int,
	tier: int,
	cost: int,
	bonuses: Dictionary,
	accent: Color,
	build_paths: Array = [],
) -> ItemDefinition:
	var item := ItemDefinition.new()
	item.id = id
	item.display_name = display_name
	item.description = description
	item.category = category
	item.tier = tier
	item.cost = cost
	item.bonuses = bonuses
	item.accent_color = accent
	for path: Variant in build_paths:
		item.build_paths.append(StringName(str(path)))
	return item


static func _register(item: ItemDefinition) -> void:
	_cache[item.id] = item
	_order.append(item.id)


static func _build() -> void:
	_cache.clear()
	_order.clear()

	_register(_item(&"iron_sword", "Iron Sword", "A reliable opening weapon for physical damage dealers.", ItemCategories.Category.PHYSICAL, 1, 300, {"attack_damage": 12.0}, Color(1.0, 0.58, 0.32)))
	_register(_item(&"swift_dagger", "Swift Dagger", "Light blade that improves attack cadence and movement.", ItemCategories.Category.PHYSICAL, 1, 420, {"attack_damage": 8.0, "attack_speed": 0.12, "move_speed": 0.2}, Color(1.0, 0.7, 0.4)))
	_register(_item(&"steel_blade", "Steel Blade", "Tempered steel with a strong attack damage spike.", ItemCategories.Category.PHYSICAL, 2, 850, {"attack_damage": 28.0}, Color(1.0, 0.64, 0.36), [&"iron_sword"]))
	_register(_item(&"berserker_edge", "Berserker Edge", "Rewards sustained pressure with speed and damage.", ItemCategories.Category.PHYSICAL, 2, 1100, {"attack_damage": 32.0, "attack_speed": 0.15}, Color(1.0, 0.48, 0.28), [&"swift_dagger", &"iron_sword"]))
	_register(_item(&"titan_cleaver", "Titan Cleaver", "A heavy core item for late-game physical carries.", ItemCategories.Category.PHYSICAL, 3, 2100, {"attack_damage": 60.0, "max_health": 200.0, "attack_speed": 0.15}, Color(1.0, 0.42, 0.22), [&"steel_blade"]))

	_register(_item(&"apprentice_tome", "Apprentice Tome", "A first-step spellbook for mages.", ItemCategories.Category.MAGIC, 1, 300, {"ability_power": 20.0}, Color(0.66, 0.45, 1.0)))
	_register(_item(&"mana_crystal", "Mana Crystal", "Expands the mana pool and improves sustain.", ItemCategories.Category.MAGIC, 1, 380, {"max_mana": 180.0, "mana_regen": 1.5}, Color(0.48, 0.64, 1.0)))
	_register(_item(&"arcane_codex", "Arcane Codex", "A focused power spike with cooldown reduction.", ItemCategories.Category.MAGIC, 2, 900, {"ability_power": 55.0, "cooldown_reduction": 0.1}, Color(0.72, 0.48, 1.0), [&"apprentice_tome"]))
	_register(_item(&"sages_crown", "Sage's Crown", "A sustained-casting item with mana and power.", ItemCategories.Category.MAGIC, 2, 1350, {"ability_power": 65.0, "max_mana": 250.0, "mana_regen": 2.0}, Color(0.62, 0.54, 1.0), [&"mana_crystal", &"apprentice_tome"]))
	_register(_item(&"void_staff", "Void Staff", "The premier late-game magical damage item.", ItemCategories.Category.MAGIC, 3, 2200, {"ability_power": 110.0, "cooldown_reduction": 0.2}, Color(0.78, 0.32, 1.0), [&"arcane_codex"]))

	_register(_item(&"cloth_armor", "Cloth Armor", "Cheap physical defense for the laning phase.", ItemCategories.Category.DEFENSE, 1, 280, {"armor": 18.0}, Color(0.35, 0.76, 0.58)))
	_register(_item(&"null_mantle", "Null Mantle", "Cheap magic defense for the laning phase.", ItemCategories.Category.DEFENSE, 1, 300, {"magic_resist": 18.0}, Color(0.42, 0.82, 0.7)))
	_register(_item(&"chain_vest", "Chain Vest", "Durable armor that also adds a health cushion.", ItemCategories.Category.DEFENSE, 2, 850, {"armor": 40.0, "max_health": 80.0}, Color(0.32, 0.72, 0.52), [&"cloth_armor"]))
	_register(_item(&"aegis_cloak", "Aegis Cloak", "Layered magic defense with added health.", ItemCategories.Category.DEFENSE, 2, 1250, {"magic_resist": 42.0, "max_health": 100.0}, Color(0.38, 0.78, 0.66), [&"null_mantle"]))
	_register(_item(&"bastion_plate", "Bastion Plate", "Late-game frontline armor with damage reduction.", ItemCategories.Category.DEFENSE, 3, 2100, {"armor": 70.0, "max_health": 350.0, "damage_reduction": 0.1}, Color(0.28, 0.68, 0.48), [&"chain_vest"]))
	_register(_item(&"wardens_aegis", "Warden's Aegis", "Late-game magic defense with cooldown reduction.", ItemCategories.Category.DEFENSE, 3, 2050, {"magic_resist": 65.0, "max_health": 300.0, "cooldown_reduction": 0.1}, Color(0.34, 0.78, 0.72), [&"aegis_cloak"]))

	_register(_item(&"boots", "Travel Boots", "A basic movement upgrade for every role.", ItemCategories.Category.MOVEMENT, 1, 300, {"move_speed": 0.5}, Color(0.38, 0.78, 1.0)))
	_register(_item(&"swift_boots", "Swift Boots", "Movement speed and faster basic attacks.", ItemCategories.Category.MOVEMENT, 2, 850, {"move_speed": 0.8, "attack_speed": 0.1}, Color(0.34, 0.84, 1.0), [&"boots"]))
	_register(_item(&"arcane_boots", "Arcane Boots", "Movement speed and cooldown reduction.", ItemCategories.Category.MOVEMENT, 2, 800, {"move_speed": 0.6, "cooldown_reduction": 0.1}, Color(0.55, 0.65, 1.0), [&"boots"]))
	_register(_item(&"guard_boots", "Guard Boots", "Movement speed with a small armor bonus.", ItemCategories.Category.MOVEMENT, 2, 850, {"move_speed": 0.6, "armor": 15.0}, Color(0.38, 0.7, 0.72), [&"boots"]))
	_register(_item(&"wayfarer_boots", "Wayfarer Boots", "A late-game roaming upgrade with strong cooldown reduction.", ItemCategories.Category.MOVEMENT, 3, 1500, {"move_speed": 1.0, "cooldown_reduction": 0.2}, Color(0.42, 0.9, 1.0), [&"swift_boots", &"scout_charm"]))

	_register(_item(&"hunter_knife", "Hunter Knife", "A starter jungling blade that speeds camp clears.", ItemCategories.Category.JUNGLE, 1, 350, {"attack_damage": 10.0, "jungle_damage": 0.15}, Color(0.9, 0.72, 0.3)))
	_register(_item(&"scout_charm", "Scout Charm", "A roaming charm for vision and tempo.", ItemCategories.Category.JUNGLE, 1, 420, {"move_speed": 0.3, "cooldown_reduction": 0.1}, Color(0.72, 0.8, 0.36)))
	_register(_item(&"fang_dagger", "Fang Dagger", "A stronger jungle weapon with sustain.", ItemCategories.Category.JUNGLE, 2, 1100, {"attack_damage": 28.0, "jungle_damage": 0.15, "lifesteal": 0.05}, Color(0.95, 0.68, 0.25), [&"hunter_knife"]))
	_register(_item(&"wayfinder_compass", "Wayfinder Compass", "A roaming item that increases tempo and gold income.", ItemCategories.Category.JUNGLE, 2, 1200, {"move_speed": 0.5, "cooldown_reduction": 0.15, "gold_rate": 0.2}, Color(0.76, 0.86, 0.34), [&"scout_charm"]))
	_register(_item(&"hunters_fang", "Hunter's Fang", "A late-game jungle and skirmish power spike.", ItemCategories.Category.JUNGLE, 3, 1950, {"attack_damage": 45.0, "jungle_damage": 0.2, "lifesteal": 0.1}, Color(1.0, 0.62, 0.2), [&"fang_dagger"]))
