class_name UnitActor
extends CharacterBody3D

signal died(unit: UnitActor, killer: Node, data: DamageData)
signal revived(unit: UnitActor)
signal stats_changed

var team: int = TeamTypes.Team.NEUTRAL
var unit_kind: int = UnitKinds.Kind.HERO
var display_name: String = ""
var stats: UnitStats = UnitStats.new()
var combat_service: Node = null
var auto_free_on_death: bool = false
var _dead: bool = false

@onready var collision_shape: CollisionShape3D = %CollisionShape3D
@onready var nav_agent: NavigationAgent3D = %NavigationAgent3D
@onready var health: HealthComponent = %HealthComponent
@onready var status: StatusComponent = %StatusComponent
@onready var movement: MovementComponent = %MovementComponent
@onready var combat: CombatComponent = %CombatComponent
@onready var visual_root: Node3D = %VisualRoot


func _ready() -> void:
	if health != null:
		health.died.connect(_on_health_died)
	if status != null:
		status.buffs_changed.connect(_on_buffs_changed)
	if movement != null:
		movement.setup(self, nav_agent, _collision_radius())
	if combat != null:
		combat.setup(self, combat_service)


func setup_unit(
	team_id: int,
	kind: int,
	unit_name: String,
	unit_stats: UnitStats,
	service: Node,
	is_ranged: bool,
	projectile_speed: float,
	enable_regen: bool = false,
) -> void:
	team = team_id
	unit_kind = kind
	display_name = unit_name
	stats = unit_stats
	combat_service = service
	_dead = false
	if movement != null:
		movement.setup(self, nav_agent, _collision_radius())
		movement.set_speed(stats.move_speed)
	if combat != null:
		combat.setup(self, combat_service)
		combat.configure_from_stats(stats, is_ranged, projectile_speed)
	if health != null:
		health.configure(stats.max_health, stats.max_mana, stats.hp_regen, stats.mana_regen, enable_regen, true)
	if combat_service != null and combat_service.has_method("register_unit"):
		combat_service.call("register_unit", self)


func is_alive() -> bool:
	return not _dead and health != null and not health.is_dead


func get_level() -> int:
	return 1


func get_combat_radius() -> float:
	return 0.55


func get_projectile_color() -> Color:
	return TeamTypes.color(team)


func set_move_target(target_position: Vector3) -> void:
	if movement != null:
		movement.move_to(ArenaLayout.clamp_to_playable(target_position))


func stop_moving() -> void:
	if movement != null:
		movement.stop()


func set_attack_target(target: Node3D) -> void:
	if combat != null:
		combat.set_target(target)


func clear_attack_target() -> void:
	if combat != null:
		combat.clear_target()


func revive_at(world_position: Vector3) -> void:
	if health == null:
		return
	_dead = false
	health.revive_full()
	global_position = ArenaLayout.clamp_to_playable(world_position, 2.0)
	visible = true
	if visual_root != null:
		visual_root.visible = true
	if collision_shape != null:
		collision_shape.set_deferred("disabled", false)
	if combat != null:
		combat.auto_attack_enabled = true
	if movement != null:
		movement.stop()
	if combat_service != null and combat_service.has_method("register_unit"):
		combat_service.call("register_unit", self)
	revived.emit(self)


func _on_health_died(data: DamageData) -> void:
	if _dead:
		return
	_dead = true
	if movement != null:
		movement.stop()
	if combat != null:
		combat.clear_target()
		combat.auto_attack_enabled = false
	if collision_shape != null:
		collision_shape.set_deferred("disabled", true)
	if visual_root != null:
		visual_root.visible = false
	var killer: Node = data.source if data != null else null
	died.emit(self, killer, data)
	if combat_service != null and combat_service.has_method("notify_unit_killed"):
		combat_service.call("notify_unit_killed", self, data)
	if auto_free_on_death:
		queue_free()


func _on_buffs_changed() -> void:
	_recalculate_stats(false)


func _recalculate_stats(_is_initial: bool = false) -> void:
	pass


func _collision_radius() -> float:
	return 0.55
