class_name StructureManager
extends Node

signal structure_destroyed(structure: StructureUnit)
signal core_exposed(team: int)

var match_controller: Node = null
var combat_service: Node = null
var structures_parent: Node3D = null
var _structures: Dictionary = {}
var _cores: Dictionary = {}


func setup(controller: Node, service: Node, parent: Node3D) -> void:
	match_controller = controller
	combat_service = service
	structures_parent = parent
	_structures.clear()
	_cores.clear()
	for team in [TeamTypes.Team.BLUE, TeamTypes.Team.RED]:
		for lane: int in LaneTypes.all():
			for tier: int in [ArenaLayout.TURRET_TIER_OUTER, ArenaLayout.TURRET_TIER_INNER, ArenaLayout.TURRET_TIER_BASE]:
				var turret := UnitFactory.create_structure(
					structures_parent,
					team,
					UnitKinds.Kind.TURRET,
					lane,
					tier,
					combat_service,
					ArenaLayout.get_turret_position(team, lane, tier),
				)
				_structures[_turret_key(team, lane, tier)] = turret
				turret.destroyed.connect(_on_structure_destroyed)
				turret.set_active(tier == ArenaLayout.TURRET_TIER_OUTER)
				if tier != ArenaLayout.TURRET_TIER_OUTER:
					combat_service.call("unregister_unit", turret)
		var core := UnitFactory.create_structure(
			structures_parent,
			team,
			UnitKinds.Kind.CORE,
			LaneTypes.Lane.MID,
			0,
			combat_service,
			ArenaLayout.get_base_position(team),
		)
		_structures[_core_key(team)] = core
		_cores[team] = core
		core.destroyed.connect(_on_structure_destroyed)
		core.set_active(false)
		combat_service.call("unregister_unit", core)


func get_structure(team: int, lane: int, tier: int) -> StructureUnit:
	return _structures.get(_turret_key(team, lane, tier)) as StructureUnit


func get_core(team: int) -> StructureUnit:
	return _cores.get(team) as StructureUnit


func get_alive_turret_counts(team: int) -> Array[int]:
	var counts: Array[int] = [0, 0, 0]
	for lane: int in LaneTypes.all():
		for tier: int in [ArenaLayout.TURRET_TIER_BASE, ArenaLayout.TURRET_TIER_INNER, ArenaLayout.TURRET_TIER_OUTER]:
			var turret := get_structure(team, lane, tier)
			if turret != null and turret.is_alive():
				counts[lane] += 1
	return counts


func get_weakest_lane(team: int) -> int:
	var best_lane := LaneTypes.Lane.MID
	var best_score := INF
	for lane: int in LaneTypes.all():
		var alive_count := 0
		var health_sum := 0.0
		for tier: int in [ArenaLayout.TURRET_TIER_BASE, ArenaLayout.TURRET_TIER_INNER, ArenaLayout.TURRET_TIER_OUTER]:
			var turret := get_structure(team, lane, tier)
			if turret != null and turret.is_alive():
				alive_count += 1
				if turret.health.max_health > 0.0:
					health_sum += turret.health.current_health / turret.health.max_health
		var score := float(alive_count) + health_sum * 0.01
		if score < best_score:
			best_score = score
			best_lane = lane
	return best_lane


func get_snapshots() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for key: Variant in _structures:
		var structure := _structures[key] as StructureUnit
		if structure == null or not is_instance_valid(structure):
			continue
		var health_ratio := 0.0
		if structure.health != null and structure.health.max_health > 0.0:
			health_ratio = structure.health.current_health / structure.health.max_health
		result.append({
			"position": structure.global_position,
			"team": structure.team,
			"kind": structure.unit_kind,
			"lane": structure.lane,
			"tier": structure.tier,
			"alive": structure.is_alive(),
			"active": structure.is_active(),
			"health_ratio": health_ratio,
			"display_name": structure.display_name,
		})
	return result


func _on_structure_destroyed(structure: StructureUnit) -> void:
	if structure == null:
		return
	var team := structure.team
	var kind := structure.unit_kind
	var lane := structure.lane
	var tier := structure.tier
	if kind == UnitKinds.Kind.TURRET:
		match tier:
			ArenaLayout.TURRET_TIER_OUTER:
				_activate_turret(team, lane, ArenaLayout.TURRET_TIER_INNER)
			ArenaLayout.TURRET_TIER_INNER:
				_activate_turret(team, lane, ArenaLayout.TURRET_TIER_BASE)
			ArenaLayout.TURRET_TIER_BASE:
				_activate_core(team)
	structure_destroyed.emit(structure)


func _activate_turret(team: int, lane: int, tier: int) -> void:
	var turret := get_structure(team, lane, tier)
	if turret == null or not turret.is_alive() or turret.is_active():
		return
	turret.set_active(true)
	combat_service.call("register_unit", turret)


func _activate_core(team: int) -> void:
	var core := get_core(team)
	if core == null or not core.is_alive() or core.is_active():
		return
	core.set_active(true)
	combat_service.call("register_unit", core)
	core_exposed.emit(team)


func _turret_key(team: int, lane: int, tier: int) -> String:
	return "%d:%d:%d" % [team, lane, tier]


func _core_key(team: int) -> String:
	return "core:%d" % team
