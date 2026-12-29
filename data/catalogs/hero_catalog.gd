class_name HeroCatalog
extends RefCounted

static var _cache: Dictionary = {}
static var _order: Array[StringName] = []


static func _ensure_built() -> void:
	if not _cache.is_empty():
		return
	_build()


static func all() -> Array[HeroDefinition]:
	_ensure_built()
	var result: Array[HeroDefinition] = []
	for hero_id: StringName in _order:
		result.append(_cache[hero_id] as HeroDefinition)
	return result


static func ids() -> Array[StringName]:
	_ensure_built()
	return _order.duplicate()


static func get_by_id(hero_id: StringName) -> HeroDefinition:
	_ensure_built()
	return _cache.get(hero_id) as HeroDefinition


static func get_by_role(role: int) -> Array[HeroDefinition]:
	var result: Array[HeroDefinition] = []
	for hero: HeroDefinition in all():
		if hero.role == role:
			result.append(hero)
	return result


static func auto_balanced_team(size: int, variant: int = 0) -> Array[StringName]:
	_ensure_built()
	var role_order: Array[int] = [
		HeroRoles.Role.TANK,
		HeroRoles.Role.MARKSMAN,
		HeroRoles.Role.MAGE,
		HeroRoles.Role.FIGHTER,
		HeroRoles.Role.ASSASSIN,
	]
	var result: Array[StringName] = []
	for role: int in role_order:
		if result.size() >= size:
			break
		var candidates := get_by_role(role)
		if candidates.is_empty():
			continue
		result.append(candidates[variant % candidates.size()].id)
	if result.size() < size:
		for hero_id: StringName in _order:
			if result.size() >= size:
				break
			if not result.has(hero_id):
				result.append(hero_id)
	return result


static func _ability(
	id: StringName,
	display_name: String,
	description: String,
	effect: int,
	cooldown: float,
	mana: float,
	ability_range: float,
	color: Color,
) -> AbilityDefinition:
	var ability := AbilityDefinition.new()
	ability.id = id
	ability.display_name = display_name
	ability.description = description
	ability.effect_type = effect
	ability.cooldown = cooldown
	ability.mana_cost = mana
	ability.range = ability_range
	ability.color = color
	return ability


static func _configure(
	ability: AbilityDefinition,
	radius: float,
	damage_value: float,
	ratio: float,
	damage_type: int,
	projectile_speed: float = 18.0,
	duration: float = 0.0,
	heal: float = 0.0,
	shield: float = 0.0,
	bonuses: Dictionary = {},
) -> AbilityDefinition:
	ability.radius = radius
	ability.damage = damage_value
	ability.scaling_ratio = ratio
	ability.damage_type = damage_type
	ability.projectile_speed = projectile_speed
	ability.duration = duration
	ability.heal_amount = heal
	ability.shield_amount = shield
	ability.bonuses = bonuses
	return ability


static func _passive(
	id: StringName,
	display_name: String,
	description: String,
	bonuses: Dictionary,
	trigger: int = AbilityTypes.PassiveTrigger.NONE,
	trigger_value: float = 0.0,
) -> AbilityDefinition:
	var passive := _ability(id, display_name, description, AbilityTypes.Effect.PASSIVE, 0.0, 0.0, 0.0, Color(0.8, 0.8, 1.0))
	passive.bonuses = bonuses
	passive.passive_trigger = trigger
	passive.trigger_value = trigger_value
	return passive


static func _hero(
	id: StringName,
	display_name: String,
	lore: String,
	role: int,
	difficulty: int,
	stats: Dictionary,
	passive: AbilityDefinition,
	abilities: Array[AbilityDefinition],
	accent: Color,
	recommended: Array[StringName],
) -> HeroDefinition:
	var hero := HeroDefinition.new()
	hero.id = id
	hero.display_name = display_name
	hero.lore = lore
	hero.role = role
	hero.difficulty = difficulty
	hero.base_health = float(stats.get("hp", 1000.0))
	hero.health_per_level = float(stats.get("hp_growth", 110.0))
	hero.base_mana = float(stats.get("mana", 320.0))
	hero.mana_per_level = float(stats.get("mana_growth", 35.0))
	hero.base_hp_regen = float(stats.get("hp_regen", 6.0))
	hero.base_mana_regen = float(stats.get("mana_regen", 4.5))
	hero.base_attack_damage = float(stats.get("ad", 65.0))
	hero.attack_damage_per_level = float(stats.get("ad_growth", 6.0))
	hero.base_ability_power = float(stats.get("ap", 0.0))
	hero.ability_power_per_level = float(stats.get("ap_growth", 0.0))
	hero.base_armor = float(stats.get("armor", 28.0))
	hero.armor_per_level = float(stats.get("armor_growth", 3.0))
	hero.base_magic_resist = float(stats.get("mr", 28.0))
	hero.magic_resist_per_level = float(stats.get("mr_growth", 2.5))
	hero.base_move_speed = float(stats.get("speed", 5.5))
	hero.base_attack_range = float(stats.get("range", 2.1))
	hero.base_attack_interval = float(stats.get("interval", 0.95))
	hero.ranged = bool(stats.get("ranged", false))
	hero.projectile_speed = float(stats.get("projectile_speed", 20.0))
	hero.passive = passive
	hero.abilities = abilities
	hero.accent_color = accent
	hero.recommended_items = recommended
	hero.ai_lane_preference = HeroRoles.primary_lane(role)
	return hero


static func _build() -> void:
	_cache.clear()
	_order.clear()
	_register(_build_ironhide())
	_register(_build_aegis())
	_register(_build_riftblade())
	_register(_build_dawnbreaker())
	_register(_build_nightshade())
	_register(_build_voidstep())
	_register(_build_embersage())
	_register(_build_frostweaver())
	_register(_build_hawkeye())
	_register(_build_stormshot())


static func _register(hero: HeroDefinition) -> void:
	_cache[hero.id] = hero
	_order.append(hero.id)


static func _build_ironhide() -> HeroDefinition:
	var q := _ability(&"ironhide_q", "Shield Slam", "Slam the ground at a target point, damaging nearby enemies.", AbilityTypes.Effect.AREA_BURST, 7.0, 50.0, 6.0, Color(0.38, 0.68, 0.95))
	_configure(q, 3.0, 90.0, 0.7, DamageData.DamageType.PHYSICAL)
	var w := _ability(&"ironhide_w", "Fortify", "Gain a temporary shield and restore health.", AbilityTypes.Effect.HEAL_SHIELD, 12.0, 60.0, 0.0, Color(0.45, 0.9, 0.72))
	_configure(w, 0.0, 0.0, 0.0, DamageData.DamageType.MAGIC, 18.0, 4.0, 60.0, 150.0)
	var r := _ability(&"ironhide_r", "Earthbreaker", "Crush a wide area and send enemies reeling.", AbilityTypes.Effect.AREA_BURST, 50.0, 100.0, 7.0, Color(0.95, 0.72, 0.35))
	_configure(r, 5.0, 260.0, 1.0, DamageData.DamageType.PHYSICAL)
	r.is_ultimate = true
	var passive := _passive(&"ironhide_passive", "Bulwark", "Permanent bonus health and armor.", {"max_health": 140.0, "armor": 12.0})
	return _hero(
		&"ironhide", "Ironhide", "A living rampart who anchors the front line and punishes overextension.", HeroRoles.Role.TANK, 1,
		{"hp": 1280.0, "hp_growth": 135.0, "mana": 320.0, "mana_growth": 35.0, "hp_regen": 10.0, "mana_regen": 4.5, "ad": 62.0, "ad_growth": 5.5, "armor": 46.0, "armor_growth": 4.0, "mr": 34.0, "mr_growth": 3.0, "speed": 5.25, "range": 2.2, "interval": 1.05},
		passive, [q, w, r], Color(0.38, 0.68, 0.95), [&"bastion_plate", &"guard_boots", &"wardens_aegis"]
	)


static func _build_aegis() -> HeroDefinition:
	var q := _ability(&"aegis_q", "Aegis Line", "Project a crushing wave along a line.", AbilityTypes.Effect.LINE_SHOT, 8.0, 55.0, 7.5, Color(0.72, 0.85, 0.98))
	_configure(q, 1.3, 85.0, 0.6, DamageData.DamageType.PHYSICAL)
	var w := _ability(&"aegis_w", "Guardian's Oath", "Shield yourself and the nearest wounded ally.", AbilityTypes.Effect.HEAL_SHIELD, 14.0, 70.0, 7.0, Color(0.55, 0.95, 0.75))
	_configure(w, 5.0, 0.0, 0.0, DamageData.DamageType.MAGIC, 18.0, 4.0, 80.0, 190.0)
	var r := _ability(&"aegis_r", "Cataclysm Gate", "Call down a massive shockwave around the target area.", AbilityTypes.Effect.AREA_BURST, 55.0, 110.0, 7.0, Color(0.98, 0.82, 0.42))
	_configure(r, 5.5, 240.0, 0.9, DamageData.DamageType.MAGIC)
	r.is_ultimate = true
	var passive := _passive(&"aegis_passive", "Colossus Frame", "Permanent bonus health and magic resistance.", {"max_health": 160.0, "magic_resist": 10.0})
	return _hero(
		&"aegis", "Aegis Colossus", "An ancient shield engine that controls space with slow, decisive area denial.", HeroRoles.Role.TANK, 2,
		{"hp": 1350.0, "hp_growth": 145.0, "mana": 300.0, "mana_growth": 30.0, "hp_regen": 11.0, "mana_regen": 4.0, "ad": 58.0, "ad_growth": 5.0, "armor": 50.0, "armor_growth": 4.5, "mr": 36.0, "mr_growth": 3.0, "speed": 5.15, "range": 2.2, "interval": 1.1},
		passive, [q, w, r], Color(0.72, 0.85, 0.98), [&"bastion_plate", &"wardens_aegis", &"guard_boots"]
	)


static func _build_riftblade() -> HeroDefinition:
	var q := _ability(&"riftblade_q", "Rift Step", "Dash forward and cleave the first enemy in reach.", AbilityTypes.Effect.DASH, 7.0, 45.0, 6.0, Color(1.0, 0.46, 0.36))
	_configure(q, 1.6, 95.0, 0.75, DamageData.DamageType.PHYSICAL)
	var w := _ability(&"riftblade_w", "Whirl Cleave", "Strike all enemies around a chosen point.", AbilityTypes.Effect.AREA_BURST, 9.0, 55.0, 4.5, Color(1.0, 0.58, 0.42))
	_configure(w, 3.2, 120.0, 0.8, DamageData.DamageType.PHYSICAL)
	var r := _ability(&"riftblade_r", "Sunder", "A brutal finishing strike that scales with missing health.", AbilityTypes.Effect.EXECUTE, 48.0, 100.0, 6.5, Color(1.0, 0.32, 0.28))
	_configure(r, 1.8, 250.0, 1.1, DamageData.DamageType.PHYSICAL)
	r.is_ultimate = true
	var passive := _passive(&"riftblade_passive", "Blood Tempo", "Basic attacks restore health and hit harder.", {"attack_damage": 8.0, "lifesteal": 0.05}, AbilityTypes.PassiveTrigger.LIFESTEAL, 0.05)
	return _hero(
		&"riftblade", "Riftblade", "A duelist who turns short trades into lethal dives.", HeroRoles.Role.FIGHTER, 1,
		{"hp": 1080.0, "hp_growth": 115.0, "mana": 330.0, "mana_growth": 35.0, "hp_regen": 8.0, "mana_regen": 5.0, "ad": 72.0, "ad_growth": 7.0, "armor": 32.0, "armor_growth": 3.2, "mr": 30.0, "mr_growth": 2.8, "speed": 5.65, "range": 2.0, "interval": 0.9},
		passive, [q, w, r], Color(1.0, 0.46, 0.36), [&"titan_cleaver", &"berserker_edge", &"swift_boots"]
	)


static func _build_dawnbreaker() -> HeroDefinition:
	var q := _ability(&"dawnbreaker_q", "Solar Lash", "Project a searing line of light.", AbilityTypes.Effect.LINE_SHOT, 6.5, 45.0, 7.0, Color(1.0, 0.8, 0.35))
	_configure(q, 1.2, 90.0, 0.7, DamageData.DamageType.PHYSICAL)
	var w := _ability(&"dawnbreaker_w", "Radiant Surge", "Temporarily boost attack damage and movement speed.", AbilityTypes.Effect.BUFF, 12.0, 50.0, 0.0, Color(1.0, 0.9, 0.48))
	_configure(w, 0.0, 0.0, 0.0, DamageData.DamageType.MAGIC, 18.0, 4.0, 0.0, 0.0, {"attack_damage": 25.0, "move_speed": 0.8})
	var r := _ability(&"dawnbreaker_r", "Daybreak", "Detonate a brilliant field at the target point.", AbilityTypes.Effect.AREA_BURST, 50.0, 100.0, 6.0, Color(1.0, 0.72, 0.22))
	_configure(r, 4.5, 235.0, 1.0, DamageData.DamageType.PHYSICAL)
	r.is_ultimate = true
	var passive := _passive(&"dawnbreaker_passive", "Dawn Guard", "Permanent bonus health and armor.", {"max_health": 110.0, "armor": 8.0})
	return _hero(
		&"dawnbreaker", "Dawnbreaker", "A disciplined frontline fighter who creates windows for the team to engage.", HeroRoles.Role.FIGHTER, 2,
		{"hp": 1140.0, "hp_growth": 120.0, "mana": 340.0, "mana_growth": 38.0, "hp_regen": 8.5, "mana_regen": 5.5, "ad": 68.0, "ad_growth": 6.5, "ap": 10.0, "ap_growth": 1.0, "armor": 35.0, "armor_growth": 3.4, "mr": 32.0, "mr_growth": 3.0, "speed": 5.6, "range": 2.1, "interval": 0.92},
		passive, [q, w, r], Color(1.0, 0.8, 0.35), [&"titan_cleaver", &"berserker_edge", &"bastion_plate"]
	)


static func _build_nightshade() -> HeroDefinition:
	var q := _ability(&"nightshade_q", "Umbral Lunge", "Dash through the shadows and strike.", AbilityTypes.Effect.DASH, 6.0, 40.0, 6.5, Color(0.66, 0.38, 1.0))
	_configure(q, 1.5, 105.0, 0.85, DamageData.DamageType.PHYSICAL)
	var w := _ability(&"nightshade_w", "Venom Knife", "Throw a fast blade that damages the first target hit.", AbilityTypes.Effect.PROJECTILE, 5.5, 45.0, 8.0, Color(0.78, 0.42, 1.0))
	_configure(w, 0.9, 115.0, 0.75, DamageData.DamageType.PHYSICAL, 22.0)
	var r := _ability(&"nightshade_r", "Death Mark", "Strike a marked target, dealing more damage to wounded enemies.", AbilityTypes.Effect.EXECUTE, 45.0, 90.0, 5.5, Color(0.9, 0.2, 0.65))
	_configure(r, 1.6, 300.0, 1.2, DamageData.DamageType.PHYSICAL)
	r.is_ultimate = true
	var passive := _passive(&"nightshade_passive", "Predator", "Higher critical strike chance and bonus attack damage.", {"crit_chance": 0.1, "attack_damage": 6.0}, AbilityTypes.PassiveTrigger.CRIT_CHANCE, 0.1)
	return _hero(
		&"nightshade", "Nightshade", "A high-mobility assassin built to punish isolated targets.", HeroRoles.Role.ASSASSIN, 2,
		{"hp": 930.0, "hp_growth": 98.0, "mana": 300.0, "mana_growth": 30.0, "hp_regen": 6.5, "mana_regen": 4.5, "ad": 78.0, "ad_growth": 8.0, "armor": 24.0, "armor_growth": 2.6, "mr": 26.0, "mr_growth": 2.4, "speed": 6.0, "range": 1.9, "interval": 0.82},
		passive, [q, w, r], Color(0.66, 0.38, 1.0), [&"hunters_fang", &"titan_cleaver", &"swift_boots"]
	)


static func _build_voidstep() -> HeroDefinition:
	var q := _ability(&"voidstep_q", "Phase Cut", "Blink a short distance and damage nearby enemies on arrival.", AbilityTypes.Effect.DASH, 5.5, 40.0, 7.0, Color(0.35, 0.92, 0.95))
	_configure(q, 2.2, 90.0, 0.8, DamageData.DamageType.PHYSICAL)
	var w := _ability(&"voidstep_w", "Entropy Pulse", "Release a compact burst of unstable energy.", AbilityTypes.Effect.AREA_BURST, 8.0, 50.0, 5.0, Color(0.3, 0.7, 0.95))
	_configure(w, 2.8, 110.0, 0.7, DamageData.DamageType.MAGIC)
	var r := _ability(&"voidstep_r", "Collapse", "Fire a long-range singularity projectile.", AbilityTypes.Effect.PROJECTILE, 46.0, 100.0, 11.0, Color(0.45, 0.9, 1.0))
	_configure(r, 1.1, 285.0, 1.0, DamageData.DamageType.MAGIC, 24.0)
	r.is_ultimate = true
	var passive := _passive(&"voidstep_passive", "Phase Shift", "Bonus movement speed and cooldown reduction.", {"move_speed": 0.6, "cooldown_reduction": 0.08}, AbilityTypes.PassiveTrigger.MOVE_SPEED_ON_HIT, 0.6)
	return _hero(
		&"voidstep", "Voidstep", "A slippery hybrid assassin who bends space to finish fleeing targets.", HeroRoles.Role.ASSASSIN, 3,
		{"hp": 900.0, "hp_growth": 95.0, "mana": 330.0, "mana_growth": 35.0, "hp_regen": 6.0, "mana_regen": 5.5, "ad": 72.0, "ad_growth": 7.5, "ap": 20.0, "ap_growth": 2.0, "armor": 22.0, "armor_growth": 2.5, "mr": 28.0, "mr_growth": 2.6, "speed": 6.1, "range": 1.9, "interval": 0.84},
		passive, [q, w, r], Color(0.35, 0.92, 0.95), [&"void_staff", &"hunters_fang", &"swift_boots"]
	)


static func _build_embersage() -> HeroDefinition:
	var q := _ability(&"embersage_q", "Cinder Bolt", "Launch a compact bolt of fire.", AbilityTypes.Effect.PROJECTILE, 5.0, 45.0, 9.0, Color(1.0, 0.48, 0.2))
	_configure(q, 1.2, 105.0, 0.7, DamageData.DamageType.MAGIC, 18.0)
	var w := _ability(&"embersage_w", "Flame Nova", "Erupt a fiery area at the target location.", AbilityTypes.Effect.AREA_BURST, 9.0, 65.0, 8.0, Color(1.0, 0.35, 0.16))
	_configure(w, 3.2, 135.0, 0.65, DamageData.DamageType.MAGIC)
	var r := _ability(&"embersage_r", "Inferno Crown", "Call down a huge inferno that devastates grouped enemies.", AbilityTypes.Effect.AREA_BURST, 55.0, 120.0, 10.0, Color(1.0, 0.22, 0.12))
	_configure(r, 5.2, 310.0, 0.95, DamageData.DamageType.MAGIC)
	r.is_ultimate = true
	var passive := _passive(&"embersage_passive", "Ignite", "Permanent bonus ability power.", {"ability_power": 15.0})
	return _hero(
		&"embersage", "Ember Sage", "A burst mage whose area control decides river fights.", HeroRoles.Role.MAGE, 2,
		{"hp": 850.0, "hp_growth": 88.0, "mana": 480.0, "mana_growth": 55.0, "hp_regen": 5.5, "mana_regen": 7.5, "ad": 50.0, "ad_growth": 4.0, "ap": 35.0, "ap_growth": 8.0, "armor": 20.0, "armor_growth": 2.2, "mr": 28.0, "mr_growth": 2.8, "speed": 5.4, "range": 6.2, "interval": 1.05, "ranged": true, "projectile_speed": 18.0},
		passive, [q, w, r], Color(1.0, 0.48, 0.2), [&"void_staff", &"arcane_codex", &"arcane_boots"]
	)


static func _build_frostweaver() -> HeroDefinition:
	var q := _ability(&"frostweaver_q", "Shard Lance", "Fire a piercing shard of ice.", AbilityTypes.Effect.PROJECTILE, 5.5, 45.0, 8.5, Color(0.52, 0.86, 1.0))
	_configure(q, 1.3, 95.0, 0.65, DamageData.DamageType.MAGIC, 16.0)
	var w := _ability(&"frostweaver_w", "Glacier Line", "Carve a long line of frost through enemies.", AbilityTypes.Effect.LINE_SHOT, 10.0, 60.0, 9.0, Color(0.65, 0.9, 1.0))
	_configure(w, 1.5, 125.0, 0.6, DamageData.DamageType.MAGIC)
	var r := _ability(&"frostweaver_r", "Absolute Zero", "Freeze a wide area in a devastating frost field.", AbilityTypes.Effect.AREA_BURST, 52.0, 115.0, 9.5, Color(0.72, 0.94, 1.0))
	_configure(r, 4.6, 285.0, 0.9, DamageData.DamageType.MAGIC)
	r.is_ultimate = true
	var passive := _passive(&"frostweaver_passive", "Frost Affinity", "Bonus ability power and cooldown reduction.", {"ability_power": 12.0, "cooldown_reduction": 0.08}, AbilityTypes.PassiveTrigger.SPELL_VAMP, 0.06)
	return _hero(
		&"frostweaver", "Frostweaver", "A control mage who turns long sightlines into kill zones.", HeroRoles.Role.MAGE, 2,
		{"hp": 880.0, "hp_growth": 90.0, "mana": 460.0, "mana_growth": 52.0, "hp_regen": 5.8, "mana_regen": 7.0, "ad": 52.0, "ad_growth": 4.2, "ap": 30.0, "ap_growth": 7.5, "armor": 21.0, "armor_growth": 2.3, "mr": 30.0, "mr_growth": 3.0, "speed": 5.35, "range": 6.0, "interval": 1.0, "ranged": true, "projectile_speed": 18.0},
		passive, [q, w, r], Color(0.52, 0.86, 1.0), [&"void_staff", &"sages_crown", &"arcane_boots"]
	)


static func _build_hawkeye() -> HeroDefinition:
	var q := _ability(&"hawkeye_q", "Piercing Shot", "Fire a fast arrow that damages the first target hit.", AbilityTypes.Effect.PROJECTILE, 4.5, 35.0, 9.5, Color(0.55, 0.95, 0.55))
	_configure(q, 1.0, 90.0, 0.85, DamageData.DamageType.PHYSICAL, 26.0)
	var w := _ability(&"hawkeye_w", "Longbow Volley", "Sweep a narrow line with a high-velocity volley.", AbilityTypes.Effect.LINE_SHOT, 8.0, 45.0, 10.0, Color(0.72, 1.0, 0.62))
	_configure(w, 1.0, 105.0, 0.8, DamageData.DamageType.PHYSICAL)
	var r := _ability(&"hawkeye_r", "Horizon Breaker", "Loose an ultra-long-range shot for massive damage.", AbilityTypes.Effect.PROJECTILE, 46.0, 90.0, 14.0, Color(0.9, 1.0, 0.55))
	_configure(r, 1.1, 265.0, 1.1, DamageData.DamageType.PHYSICAL, 30.0)
	r.is_ultimate = true
	var passive := _passive(&"hawkeye_passive", "Steady Aim", "Critical strikes and clean basic attacks hit harder.", {"crit_chance": 0.1, "attack_damage": 6.0}, AbilityTypes.PassiveTrigger.CRIT_CHANCE, 0.1)
	return _hero(
		&"hawkeye", "Hawkeye", "A patient marksman who rewards positioning and precise target focus.", HeroRoles.Role.MARKSMAN, 2,
		{"hp": 840.0, "hp_growth": 86.0, "mana": 300.0, "mana_growth": 30.0, "hp_regen": 5.0, "mana_regen": 4.5, "ad": 70.0, "ad_growth": 7.5, "armor": 22.0, "armor_growth": 2.4, "mr": 24.0, "mr_growth": 2.2, "speed": 5.55, "range": 6.8, "interval": 0.78, "ranged": true, "projectile_speed": 24.0},
		passive, [q, w, r], Color(0.55, 0.95, 0.55), [&"titan_cleaver", &"berserker_edge", &"swift_boots"]
	)


static func _build_stormshot() -> HeroDefinition:
	var q := _ability(&"stormshot_q", "Arc Bolt", "Fire a crackling bolt of charged steel.", AbilityTypes.Effect.PROJECTILE, 4.5, 35.0, 8.8, Color(1.0, 0.88, 0.32))
	_configure(q, 1.0, 85.0, 0.75, DamageData.DamageType.PHYSICAL, 24.0)
	var w := _ability(&"stormshot_w", "Voltaic Line", "Unleash a rapid line of lightning-charged shots.", AbilityTypes.Effect.LINE_SHOT, 8.5, 45.0, 8.0, Color(1.0, 0.95, 0.5))
	_configure(w, 1.2, 110.0, 0.75, DamageData.DamageType.PHYSICAL)
	var r := _ability(&"stormshot_r", "Tempest Barrage", "Blanket a distant area in a storm of shots.", AbilityTypes.Effect.AREA_BURST, 50.0, 95.0, 12.0, Color(1.0, 0.78, 0.2))
	_configure(r, 3.8, 250.0, 1.05, DamageData.DamageType.PHYSICAL)
	r.is_ultimate = true
	var passive := _passive(&"stormshot_passive", "Charged Bolts", "Bonus attack damage and movement speed.", {"attack_damage": 8.0, "move_speed": 0.25})
	return _hero(
		&"stormshot", "Stormshot", "A mobile marksman who keeps firing while repositioning around objectives.", HeroRoles.Role.MARKSMAN, 1,
		{"hp": 860.0, "hp_growth": 88.0, "mana": 320.0, "mana_growth": 32.0, "hp_regen": 5.2, "mana_regen": 4.8, "ad": 68.0, "ad_growth": 7.2, "ap": 10.0, "ap_growth": 1.5, "armor": 23.0, "armor_growth": 2.5, "mr": 25.0, "mr_growth": 2.4, "speed": 5.7, "range": 6.4, "interval": 0.8, "ranged": true, "projectile_speed": 22.0},
		passive, [q, w, r], Color(1.0, 0.88, 0.32), [&"titan_cleaver", &"berserker_edge", &"wayfarer_boots"]
	)
