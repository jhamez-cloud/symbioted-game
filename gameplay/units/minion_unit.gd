class_name MinionUnit
extends UnitActor

var lane: int = LaneTypes.Lane.MID
var gold_reward: int = 20
var exp_reward: float = 32.0
var is_super: bool = false

@onready var brain: MinionBrain = %Brain


func _ready() -> void:
	super._ready()


func setup_minion(team_id: int, kind: int, lane_id: int, service: Node, scale_factor: float = 1.0, siege: bool = false) -> void:
	team = team_id
	unit_kind = kind
	lane = lane_id
	combat_service = service
	is_super = kind == UnitKinds.Kind.SUPER_MINION or kind == UnitKinds.Kind.SIEGE_BOSS
	auto_free_on_death = true
	var unit_stats := UnitStats.new()
	var is_ranged := kind == UnitKinds.Kind.RANGED_MINION
	if siege:
		unit_stats.max_health = 3200.0 * scale_factor
		unit_stats.attack_damage = 120.0 * scale_factor
		unit_stats.armor = 50.0
		unit_stats.magic_resist = 50.0
		unit_stats.move_speed = 4.6
		unit_stats.attack_range = 3.0
		unit_stats.attack_interval = 1.2
		display_name = "Siege Boss"
		gold_reward = 0
		exp_reward = 0.0
	elif kind == UnitKinds.Kind.SUPER_MINION:
		unit_stats.max_health = 1150.0 * scale_factor
		unit_stats.attack_damage = 58.0 * scale_factor
		unit_stats.armor = 34.0
		unit_stats.magic_resist = 30.0
		unit_stats.move_speed = 4.8
		unit_stats.attack_range = 2.3
		unit_stats.attack_interval = 1.05
		display_name = "Super Minion"
		gold_reward = 38
		exp_reward = 55.0
	elif is_ranged:
		unit_stats.max_health = 340.0 * scale_factor
		unit_stats.attack_damage = 27.0 * scale_factor
		unit_stats.armor = 12.0
		unit_stats.magic_resist = 12.0
		unit_stats.move_speed = 4.35
		unit_stats.attack_range = 5.2
		unit_stats.attack_interval = 1.35
		display_name = "Ranged Minion"
		gold_reward = 22
		exp_reward = 34.0
	else:
		unit_stats.max_health = 500.0 * scale_factor
		unit_stats.attack_damage = 25.0 * scale_factor
		unit_stats.armor = 18.0
		unit_stats.magic_resist = 16.0
		unit_stats.move_speed = 4.45
		unit_stats.attack_range = 1.9
		unit_stats.attack_interval = 1.2
		display_name = "Melee Minion"
		gold_reward = 20
		exp_reward = 32.0
	unit_stats.max_mana = 0.0
	stats = unit_stats
	_dead = false
	if movement != null:
		movement.setup(self, nav_agent, _collision_radius())
		movement.set_speed(stats.move_speed)
	if combat != null:
		combat.setup(self, combat_service)
		combat.configure_from_stats(stats, is_ranged, 18.0)
	if health != null:
		health.configure(stats.max_health, 0.0, 0.0, 0.0, false, true)
	if combat_service != null and combat_service.has_method("register_unit"):
		combat_service.call("register_unit", self)
	UnitVisualFactory.populate_minion(visual_root, team, kind)
	if brain != null:
		brain.setup(self, team, lane, kind == UnitKinds.Kind.SUPER_MINION, siege)


func get_combat_radius() -> float:
	if unit_kind == UnitKinds.Kind.SIEGE_BOSS:
		return 1.5
	return 0.7 if is_super else 0.45


func _collision_radius() -> float:
	return 0.65 if is_super else 0.4
