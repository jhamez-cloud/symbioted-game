class_name JungleMonster
extends UnitActor

var camp_id: StringName = &""
var buff_id: StringName = &""
var boss_kind: int = 0
var home_position: Vector3 = Vector3.ZERO

@onready var brain: JungleBrain = %Brain


func _ready() -> void:
	super._ready()


func setup_jungle(
	camp: StringName,
	buff: StringName,
	kind_of_boss: int,
	service: Node,
	spawn_position: Vector3,
) -> void:
	camp_id = camp
	buff_id = buff
	boss_kind = kind_of_boss
	auto_free_on_death = true
	team = TeamTypes.Team.NEUTRAL
	combat_service = service
	var unit_stats := UnitStats.new()
	if boss_kind == 2:
		unit_kind = UnitKinds.Kind.BOSS
		display_name = "Ancient Siege Titan"
		unit_stats.max_health = 9000.0
		unit_stats.attack_damage = 190.0
		unit_stats.armor = 55.0
		unit_stats.magic_resist = 55.0
		unit_stats.move_speed = 4.0
		unit_stats.attack_range = 2.9
		unit_stats.attack_interval = 1.25
	elif boss_kind == 1:
		unit_kind = UnitKinds.Kind.BOSS
		display_name = "Arena Behemoth"
		unit_stats.max_health = 5200.0
		unit_stats.attack_damage = 130.0
		unit_stats.armor = 42.0
		unit_stats.magic_resist = 42.0
		unit_stats.move_speed = 4.2
		unit_stats.attack_range = 2.6
		unit_stats.attack_interval = 1.3
	else:
		unit_kind = UnitKinds.Kind.JUNGLE
		display_name = "Buff Camp" if buff != &"" else "Jungle Camp"
		unit_stats.max_health = 1500.0 if buff != &"" else 900.0
		unit_stats.attack_damage = 60.0 if buff != &"" else 45.0
		unit_stats.armor = 28.0 if buff != &"" else 20.0
		unit_stats.magic_resist = 28.0 if buff != &"" else 20.0
		unit_stats.move_speed = 4.0
		unit_stats.attack_range = 2.2
		unit_stats.attack_interval = 1.2
	unit_stats.max_mana = 0.0
	stats = unit_stats
	global_position = spawn_position
	home_position = spawn_position
	_dead = false
	if movement != null:
		movement.setup(self, nav_agent, _collision_radius())
		movement.set_speed(stats.move_speed)
	if combat != null:
		combat.setup(self, combat_service)
		combat.configure_from_stats(stats, false, 18.0)
	if health != null:
		health.configure(stats.max_health, 0.0, 0.0, 0.0, false, true)
	if combat_service != null and combat_service.has_method("register_unit"):
		combat_service.call("register_unit", self)
	UnitVisualFactory.populate_jungle(visual_root, boss_kind)
	if brain != null:
		brain.setup(self, home_position, 16.0 if boss_kind > 0 else 12.0, 12.0 if boss_kind > 0 else 8.0)


func get_combat_radius() -> float:
	if boss_kind > 0:
		return 1.7
	return 0.75


func _collision_radius() -> float:
	return 1.5 if boss_kind > 0 else 0.7
