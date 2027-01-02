class_name UnitFactory
extends RefCounted

const HERO_SCENE: PackedScene = preload("res://scenes/units/hero_unit.tscn")
const MINION_SCENE: PackedScene = preload("res://scenes/units/minion_unit.tscn")
const JUNGLE_SCENE: PackedScene = preload("res://scenes/units/jungle_monster.tscn")
const STRUCTURE_SCENE: PackedScene = preload("res://scenes/structures/structure_unit.tscn")


static func create_hero(
	parent: Node,
	definition: HeroDefinition,
	team_id: int,
	slot: TeamSlotConfig,
	service: Node,
	player_controlled: bool,
	spell_id: StringName,
	emblem_id: StringName,
	spawn_position: Vector3,
) -> HeroUnit:
	var hero := HERO_SCENE.instantiate() as HeroUnit
	parent.add_child(hero)
	hero.global_position = spawn_position
	hero.setup_hero(definition, team_id, slot, service, player_controlled, spell_id, emblem_id)
	return hero


static func create_minion(
	parent: Node,
	team_id: int,
	kind: int,
	lane: int,
	service: Node,
	spawn_position: Vector3,
	scale_factor: float = 1.0,
	siege: bool = false,
) -> MinionUnit:
	var minion := MINION_SCENE.instantiate() as MinionUnit
	parent.add_child(minion)
	minion.global_position = spawn_position
	minion.setup_minion(team_id, kind, lane, service, scale_factor, siege)
	return minion


static func create_structure(
	parent: Node,
	team_id: int,
	kind: int,
	lane: int,
	tier: int,
	service: Node,
	world_position: Vector3,
	time_scale: float = 1.0,
) -> StructureUnit:
	var structure := STRUCTURE_SCENE.instantiate() as StructureUnit
	parent.add_child(structure)
	structure.global_position = world_position
	structure.setup_structure(team_id, kind, lane, tier, service, time_scale)
	return structure


static func create_jungle(
	parent: Node,
	camp_id: StringName,
	buff_id: StringName,
	boss_kind: int,
	service: Node,
	world_position: Vector3,
) -> JungleMonster:
	var monster := JUNGLE_SCENE.instantiate() as JungleMonster
	parent.add_child(monster)
	monster.setup_jungle(camp_id, buff_id, boss_kind, service, world_position)
	return monster
