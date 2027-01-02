class_name JungleManager
extends Node

signal camp_spawned(unit: Node3D)
signal boss_spawned(kind: int, unit: Node3D)

const MID_BOSS_SPAWN_TIME := 120.0
const LATE_BOSS_SPAWN_TIME := 480.0
const MID_BOSS_RESPAWN_TIME := 180.0

var match_controller: Node = null
var combat_service: Node = null
var units_parent: Node3D = null
var match_time: float = 0.0
var match_running: bool = true
var _camp_defs: Array[Dictionary] = []
var _camp_units: Dictionary = {}
var _camp_timers: Dictionary = {}
var _mid_boss: Node3D = null
var _late_boss: Node3D = null
var _mid_boss_spawned: bool = false
var _late_boss_spawned: bool = false
var _mid_boss_killed: bool = false
var _mid_respawn_timer: float = 0.0


func setup(controller: Node, service: Node, parent: Node3D) -> void:
	match_controller = controller
	combat_service = service
	units_parent = parent
	_camp_units.clear()
	_camp_timers.clear()
	_mid_boss = null
	_late_boss = null
	_mid_boss_spawned = false
	_late_boss_spawned = false
	_mid_boss_killed = false
	_mid_respawn_timer = 0.0
	_camp_defs = ArenaLayout.get_jungle_camps()
	match_time = 0.0
	match_running = true
	for definition: Dictionary in _camp_defs:
		_spawn_camp(definition)


func set_running(enabled: bool) -> void:
	match_running = enabled


func _spawn_camp(definition: Dictionary) -> void:
	var camp_id: StringName = definition["id"]
	var monster := UnitFactory.create_jungle(
		units_parent,
		camp_id,
		definition["buff_id"],
		0,
		combat_service,
		definition["position"],
	)
	monster.died.connect(_on_camp_died.bind(camp_id))
	_camp_units[camp_id] = monster
	_camp_timers.erase(camp_id)
	camp_spawned.emit(monster)


func _on_camp_died(_unit: UnitActor, _killer: Node, _data: DamageData, camp_id: StringName) -> void:
	var definition := _find_camp_definition(camp_id)
	_camp_units.erase(camp_id)
	var respawn_time := 60.0 if definition != null and definition.get("buff_id", &"") != &"" else 75.0
	_camp_timers[camp_id] = respawn_time


func _spawn_boss(kind: int) -> void:
	var position := ArenaLayout.get_mid_boss_position() if kind == 1 else ArenaLayout.get_late_boss_position()
	var camp_id := &"mid_boss" if kind == 1 else &"late_boss"
	var boss := UnitFactory.create_jungle(units_parent, camp_id, &"", kind, combat_service, position)
	if kind == 1:
		_mid_boss = boss
		_mid_boss_spawned = true
		boss.died.connect(_on_mid_boss_died)
	else:
		_late_boss = boss
		_late_boss_spawned = true
		boss.died.connect(_on_late_boss_died)
	boss_spawned.emit(kind, boss)


func _on_mid_boss_died(_unit: UnitActor, _killer: Node, _data: DamageData) -> void:
	_mid_boss = null
	_mid_boss_spawned = false
	_mid_boss_killed = true
	_mid_respawn_timer = MID_BOSS_RESPAWN_TIME


func _on_late_boss_died(_unit: UnitActor, _killer: Node, _data: DamageData) -> void:
	_late_boss = null


func _physics_process(delta: float) -> void:
	if not match_running:
		return
	match_time += delta
	for camp_id: Variant in _camp_timers.keys():
		var remaining := float(_camp_timers[camp_id]) - delta
		if remaining <= 0.0:
			_camp_timers.erase(camp_id)
			var definition := _find_camp_definition(StringName(camp_id))
			if definition != null:
				_spawn_camp(definition)
		else:
			_camp_timers[camp_id] = remaining
	if _mid_boss_killed:
		_mid_respawn_timer -= delta
		if _mid_respawn_timer <= 0.0:
			_mid_boss_killed = false
	if not _mid_boss_spawned and not _mid_boss_killed and match_time >= MID_BOSS_SPAWN_TIME:
		_spawn_boss(1)
	if not _late_boss_spawned and match_time >= LATE_BOSS_SPAWN_TIME:
		_spawn_boss(2)


func get_boss_status() -> Dictionary:
	var mid_spawn_in := 0.0
	if _mid_boss_killed:
		mid_spawn_in = maxf(0.0, _mid_respawn_timer)
	elif not _mid_boss_spawned:
		mid_spawn_in = maxf(0.0, MID_BOSS_SPAWN_TIME - match_time)
	return {
		"mid_alive": _mid_boss != null and is_instance_valid(_mid_boss) and bool(_mid_boss.call("is_alive")),
		"mid_position": _mid_boss.global_position if _mid_boss != null and is_instance_valid(_mid_boss) else ArenaLayout.get_mid_boss_position(),
		"mid_spawn_in": mid_spawn_in,
		"late_alive": _late_boss != null and is_instance_valid(_late_boss) and bool(_late_boss.call("is_alive")),
		"late_position": _late_boss.global_position if _late_boss != null and is_instance_valid(_late_boss) else ArenaLayout.get_late_boss_position(),
		"late_spawn_in": maxf(0.0, LATE_BOSS_SPAWN_TIME - match_time) if not _late_boss_spawned else 0.0,
		"late_resolved": _late_boss_spawned and _late_boss == null,
	}


func get_camp_snapshots() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for definition: Dictionary in _camp_defs:
		var camp_id: StringName = definition["id"]
		var alive := _camp_units.has(camp_id) and is_instance_valid(_camp_units[camp_id])
		result.append({
			"id": camp_id,
			"position": definition["position"],
			"buff_id": definition["buff_id"],
			"alive": alive,
		})
	return result


func get_boss_snapshots() -> Array[Dictionary]:
	return [
		{
			"kind": 1,
			"position": _mid_boss.global_position if _mid_boss != null and is_instance_valid(_mid_boss) else ArenaLayout.get_mid_boss_position(),
			"alive": _mid_boss != null and is_instance_valid(_mid_boss) and bool(_mid_boss.call("is_alive")),
		},
		{
			"kind": 2,
			"position": _late_boss.global_position if _late_boss != null and is_instance_valid(_late_boss) else ArenaLayout.get_late_boss_position(),
			"alive": _late_boss != null and is_instance_valid(_late_boss) and bool(_late_boss.call("is_alive")),
		},
	]


func get_nearest_camp_position(from_position: Vector3, buff_only: bool = false) -> Vector3:
	var best := Vector3.ZERO
	var best_distance := INF
	for definition: Dictionary in _camp_defs:
		if buff_only and definition.get("buff_id", &"") == &"":
			continue
		var camp_position: Vector3 = definition["position"]
		var distance := from_position.distance_to(camp_position)
		if distance < best_distance:
			best_distance = distance
			best = camp_position
	return best


func _find_camp_definition(camp_id: StringName) -> Dictionary:
	for definition: Dictionary in _camp_defs:
		if definition["id"] == camp_id:
			return definition
	return {}
