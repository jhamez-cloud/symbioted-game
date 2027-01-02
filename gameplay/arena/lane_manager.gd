class_name LaneManager
extends Node

signal wave_spawned(team: int, lane: int, count: int)

const WAVE_INTERVAL := 30.0
const FIRST_WAVE_DELAY := 5.0
const MAX_ACTIVE_MINIONS := 180

var match_controller: Node = null
var combat_service: Node = null
var units_parent: Node3D = null
var team_sizes: Array[int] = [1, 1]
var reward_multipliers: Array[float] = [1.0, 1.0]
var stat_scales: Array[float] = [1.0, 1.0]
var super_unlocked: Array = [
	[false, false, false],
	[false, false, false],
]
var match_time: float = 0.0
var next_wave_time: float = FIRST_WAVE_DELAY
var wave_number: int = 0
var match_running: bool = true


func setup(controller: Node, service: Node, parent: Node3D, sizes: Array[int]) -> void:
	match_controller = controller
	combat_service = service
	units_parent = parent
	team_sizes = sizes.duplicate()
	for team in [TeamTypes.Team.BLUE, TeamTypes.Team.RED]:
		var enemy_team := TeamTypes.enemy_of(team)
		var deficit := maxi(0, team_sizes[enemy_team] - team_sizes[team])
		reward_multipliers[team] = 1.0 + float(deficit) * 0.1
		stat_scales[team] = 1.0 + float(deficit) * 0.04
	match_time = 0.0
	next_wave_time = FIRST_WAVE_DELAY
	wave_number = 0
	match_running = true
	for team in [TeamTypes.Team.BLUE, TeamTypes.Team.RED]:
		for lane in LaneTypes.all():
			super_unlocked[team][lane] = false


func unlock_super_minions(team: int, lane: int) -> void:
	if team < 0 or team > 1 or lane < 0 or lane > 2:
		return
	super_unlocked[team][lane] = true


func spawn_siege_boss(team: int, lane: int) -> void:
	if combat_service == null or units_parent == null:
		return
	var spawn_point := ArenaLayout.get_lane_spawn_point(team, lane)
	var scale_factor := stat_scales[clampi(team, 0, 1)]
	UnitFactory.create_minion(
		units_parent,
		team,
		UnitKinds.Kind.SIEGE_BOSS,
		lane,
		combat_service,
		ArenaLayout.clamp_to_playable(spawn_point, 1.5),
		scale_factor,
		true,
	)
	wave_spawned.emit(team, lane, 1)


func spawn_super_minion(team: int, lane: int) -> void:
	if combat_service == null or units_parent == null:
		return
	var spawn_point := ArenaLayout.get_lane_spawn_point(team, lane)
	var scale_factor := stat_scales[clampi(team, 0, 1)]
	UnitFactory.create_minion(
		units_parent,
		team,
		UnitKinds.Kind.SUPER_MINION,
		lane,
		combat_service,
		ArenaLayout.clamp_to_playable(spawn_point + Vector3(0.0, 0.0, 2.2), 1.5),
		scale_factor,
	)
	wave_spawned.emit(team, lane, 1)


func get_reward_multiplier(team: int) -> float:
	return reward_multipliers[clampi(team, 0, 1)]


func get_stat_scale(team: int) -> float:
	return stat_scales[clampi(team, 0, 1)]


func set_running(enabled: bool) -> void:
	match_running = enabled


func _physics_process(delta: float) -> void:
	if not match_running:
		return
	match_time += delta
	if match_time < next_wave_time:
		return
	next_wave_time += WAVE_INTERVAL
	if _count_active_minions() >= MAX_ACTIVE_MINIONS:
		return
	_spawn_wave()
	wave_number += 1


func _spawn_wave() -> void:
	for team in [TeamTypes.Team.BLUE, TeamTypes.Team.RED]:
		for lane: int in LaneTypes.all():
			_spawn_lane_wave(team, lane)


func _spawn_lane_wave(team: int, lane: int) -> void:
	var path := ArenaLayout.get_lane_path(team, lane)
	var spawn_point := ArenaLayout.get_lane_spawn_point(team, lane)
	var forward := Vector3.ZERO
	if path.size() >= 2:
		forward = path[1] - path[0]
		forward.y = 0.0
		forward = forward.normalized()
	var lateral := Vector3(-forward.z, 0.0, forward.x)
	var scale_factor := stat_scales[team]
	var spawned := 0
	var offsets: Array[Vector3] = [
		Vector3(0.0, 0.0, 0.0),
		lateral * 1.45,
		-lateral * 1.45,
		forward * 1.35,
		forward * 1.35 + lateral * 1.45,
		forward * 1.35 - lateral * 1.45,
	]
	for index in range(3):
		var position := ArenaLayout.clamp_to_playable(spawn_point + offsets[index], 1.5)
		UnitFactory.create_minion(units_parent, team, UnitKinds.Kind.MELEE_MINION, lane, combat_service, position, scale_factor)
		spawned += 1
	for index in range(3, 6):
		var position := ArenaLayout.clamp_to_playable(spawn_point + offsets[index], 1.5)
		UnitFactory.create_minion(units_parent, team, UnitKinds.Kind.RANGED_MINION, lane, combat_service, position, scale_factor)
		spawned += 1
	if (wave_number + 1) % 3 == 0:
		var cannon_position := ArenaLayout.clamp_to_playable(spawn_point + forward * 2.7, 1.5)
		UnitFactory.create_minion(units_parent, team, UnitKinds.Kind.RANGED_MINION, lane, combat_service, cannon_position, scale_factor * 1.45)
		spawned += 1
	if super_unlocked[team][lane]:
		var super_position := ArenaLayout.clamp_to_playable(spawn_point + forward * 3.8, 1.5)
		UnitFactory.create_minion(units_parent, team, UnitKinds.Kind.SUPER_MINION, lane, combat_service, super_position, scale_factor)
		spawned += 1
	wave_spawned.emit(team, lane, spawned)


func _count_active_minions() -> int:
	if combat_service == null:
		return 0
	var count := 0
	for unit: Node3D in combat_service.call("get_units"):
		if UnitKinds.is_minion(int(unit.get("unit_kind"))):
			count += 1
	return count
