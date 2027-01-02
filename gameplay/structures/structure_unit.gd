class_name StructureUnit
extends StaticBody3D

signal destroyed(structure: StructureUnit)

var team: int = TeamTypes.Team.NEUTRAL
var unit_kind: int = UnitKinds.Kind.TURRET
var display_name: String = ""
var lane: int = LaneTypes.Lane.MID
var tier: int = 0
var stats: UnitStats = UnitStats.new()
var combat_service: Node = null
var _dead: bool = false
var _active: bool = true

@onready var collision_shape: CollisionShape3D = %CollisionShape3D
@onready var health: HealthComponent = %HealthComponent
@onready var turret_combat: TurretCombatComponent = %TurretCombat
@onready var visual_root: Node3D = %VisualRoot


func _ready() -> void:
	health.died.connect(_on_health_died)


func setup_structure(team_id: int, kind: int, lane_id: int, tier_id: int, service: Node, time_scale: float = 1.0) -> void:
	team = team_id
	unit_kind = kind
	lane = lane_id
	tier = tier_id
	combat_service = service
	_dead = false
	stats = UnitStats.new()
	var max_health := 2400.0
	var damage := 145.0
	var attack_range := 11.0
	var armor := 35.0
	if kind == UnitKinds.Kind.CORE:
		display_name = "Main Core Crystal"
		max_health = 6500.0
		damage = 0.0
		attack_range = 0.0
		armor = 60.0
		stats.damage_reduction = 0.25
	else:
		match tier:
			ArenaLayout.TURRET_TIER_BASE:
				display_name = "Base Turret"
				max_health = 4200.0
				damage = 200.0
				attack_range = 12.0
				armor = 50.0
			ArenaLayout.TURRET_TIER_INNER:
				display_name = "Inner Turret"
				max_health = 3200.0
				damage = 170.0
				attack_range = 11.5
				armor = 42.0
			_:
				display_name = "Outer Turret"
				max_health = 2400.0
				damage = 145.0
				attack_range = 11.0
				armor = 35.0
		max_health *= time_scale
		damage *= time_scale
	stats.max_health = max_health
	stats.attack_damage = damage
	stats.attack_range = attack_range
	stats.armor = armor
	stats.magic_resist = armor
	if health != null:
		health.configure(max_health, 0.0, 0.0, 0.0, false, true)
	if turret_combat != null:
		turret_combat.setup(self, combat_service, attack_range, damage, 1.05, kind == UnitKinds.Kind.TURRET)
	UnitVisualFactory.populate_structure(visual_root, team, kind, tier)
	if combat_service != null and combat_service.has_method("register_unit"):
		combat_service.call("register_unit", self)


func set_active(active: bool) -> void:
	_active = active
	if turret_combat != null:
		turret_combat.enabled = active and unit_kind == UnitKinds.Kind.TURRET
	if visual_root != null and not _dead:
		visual_root.visible = active


func is_active() -> bool:
	return _active and not _dead


func can_receive_damage() -> bool:
	return is_active() and is_alive()


func is_alive() -> bool:
	return not _dead and health != null and not health.is_dead


func get_combat_radius() -> float:
	return 2.0 if unit_kind == UnitKinds.Kind.CORE else 1.35


func get_projectile_color() -> Color:
	return TeamTypes.color(team)


func _on_health_died(data: DamageData) -> void:
	if _dead:
		return
	_dead = true
	if collision_shape != null:
		collision_shape.set_deferred("disabled", true)
	if visual_root != null:
		visual_root.visible = false
	if turret_combat != null:
		turret_combat.enabled = false
	destroyed.emit(self)
	if combat_service != null and combat_service.has_method("notify_unit_killed"):
		combat_service.call("notify_unit_killed", self, data)
