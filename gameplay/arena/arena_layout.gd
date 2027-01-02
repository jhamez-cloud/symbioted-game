class_name ArenaLayout
extends RefCounted

const MAP_HALF_EXTENT := 62.0
const PLAYABLE_HALF_EXTENT := 56.0
const TURRET_TIER_BASE := 0
const TURRET_TIER_INNER := 1
const TURRET_TIER_OUTER := 2
const TURRET_PROGRESS: Array[float] = [0.08, 0.18, 0.32]

const BLUE_BASE := Vector3(-45.0, 0.0, 45.0)
const RED_BASE := Vector3(45.0, 0.0, -45.0)
const BLUE_SPAWN := Vector3(-50.0, 0.0, 50.0)
const RED_SPAWN := Vector3(50.0, 0.0, -50.0)
const MID_BOSS_POSITION := Vector3(-18.0, 0.0, -18.0)
const LATE_BOSS_POSITION := Vector3(18.0, 0.0, 18.0)


static func get_base_position(team: int) -> Vector3:
	return BLUE_BASE if team == TeamTypes.Team.BLUE else RED_BASE


static func get_spawn_position(team: int) -> Vector3:
	return BLUE_SPAWN if team == TeamTypes.Team.BLUE else RED_SPAWN


static func get_blue_lane_path(lane: int) -> Array[Vector3]:
	match lane:
		LaneTypes.Lane.TOP:
			return [
				Vector3(-45.0, 0.0, 45.0),
				Vector3(-50.0, 0.0, 40.0),
				Vector3(-50.0, 0.0, -48.0),
				Vector3(-42.0, 0.0, -50.0),
				Vector3(45.0, 0.0, -45.0),
			]
		LaneTypes.Lane.BOTTOM:
			return [
				Vector3(-45.0, 0.0, 45.0),
				Vector3(-40.0, 0.0, 50.0),
				Vector3(48.0, 0.0, 50.0),
				Vector3(50.0, 0.0, 42.0),
				Vector3(45.0, 0.0, -45.0),
			]
	return [
		Vector3(-45.0, 0.0, 45.0),
		Vector3(45.0, 0.0, -45.0),
	]


static func get_lane_path(team: int, lane: int) -> Array[Vector3]:
	var path := get_blue_lane_path(lane)
	if team == TeamTypes.Team.RED:
		path.reverse()
	return path


static func sample_lane(team: int, lane: int, progress: float) -> Vector3:
	var path := get_lane_path(team, lane)
	return sample_polyline(path, clampf(progress, 0.0, 1.0))


static func get_lane_spawn_point(team: int, lane: int) -> Vector3:
	return sample_lane(team, lane, 0.035)


static func get_turret_position(team: int, lane: int, tier: int) -> Vector3:
	var progress := TURRET_PROGRESS[clampi(tier, 0, TURRET_PROGRESS.size() - 1)]
	return sample_lane(team, lane, progress)


static func get_turret_positions(team: int, lane: int) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for tier in range(TURRET_PROGRESS.size()):
		result.append(get_turret_position(team, lane, tier))
	return result


static func get_jungle_camps() -> Array[Dictionary]:
	return [
		{"id": &"blue_buff_blue", "position": Vector3(-24.0, 0.0, 20.0), "buff_id": &"cooldown_mana", "major": false, "team_half": TeamTypes.Team.BLUE},
		{"id": &"red_buff_blue", "position": Vector3(-20.0, 0.0, 34.0), "buff_id": &"slow_burn", "major": false, "team_half": TeamTypes.Team.BLUE},
		{"id": &"minor_blue", "position": Vector3(-34.0, 0.0, 12.0), "buff_id": &"", "major": false, "team_half": TeamTypes.Team.BLUE},
		{"id": &"blue_buff_red", "position": Vector3(20.0, 0.0, -24.0), "buff_id": &"cooldown_mana", "major": false, "team_half": TeamTypes.Team.RED},
		{"id": &"red_buff_red", "position": Vector3(34.0, 0.0, -20.0), "buff_id": &"slow_burn", "major": false, "team_half": TeamTypes.Team.RED},
		{"id": &"minor_red", "position": Vector3(12.0, 0.0, -34.0), "buff_id": &"", "major": false, "team_half": TeamTypes.Team.RED},
	]


static func get_mid_boss_position() -> Vector3:
	return MID_BOSS_POSITION


static func get_late_boss_position() -> Vector3:
	return LATE_BOSS_POSITION


static func clamp_to_playable(position: Vector3, margin: float = 2.0) -> Vector3:
	var limit := PLAYABLE_HALF_EXTENT - margin
	return Vector3(clampf(position.x, -limit, limit), 0.0, clampf(position.z, -limit, limit))


static func sample_polyline(points: Array[Vector3], progress: float) -> Vector3:
	if points.is_empty():
		return Vector3.ZERO
	if points.size() == 1:
		return points[0]
	var total_length := 0.0
	for index in range(points.size() - 1):
		total_length += points[index].distance_to(points[index + 1])
	if total_length <= 0.001:
		return points[0]
	var target_distance := clampf(progress, 0.0, 1.0) * total_length
	var walked := 0.0
	for index in range(points.size() - 1):
		var segment_start := points[index]
		var segment_end := points[index + 1]
		var segment_length := segment_start.distance_to(segment_end)
		if walked + segment_length >= target_distance:
			var local_t := (target_distance - walked) / maxf(segment_length, 0.001)
			return segment_start.lerp(segment_end, local_t)
		walked += segment_length
	return points[points.size() - 1]


static func nearest_lane_to_position(position: Vector3) -> int:
	var best_lane := LaneTypes.Lane.MID
	var best_distance := INF
	for lane: int in LaneTypes.all():
		var path := get_blue_lane_path(lane)
		for index in range(path.size() - 1):
			var distance := _point_segment_distance(position, path[index], path[index + 1])
			if distance < best_distance:
				best_distance = distance
				best_lane = lane
	return best_lane


static func nearest_progress_on_lane(team: int, lane: int, position: Vector3) -> float:
	var path := get_lane_path(team, lane)
	if path.size() < 2:
		return 0.0
	var total_length := 0.0
	for index in range(path.size() - 1):
		total_length += path[index].distance_to(path[index + 1])
	if total_length <= 0.001:
		return 0.0
	var walked := 0.0
	var best_distance := INF
	var best_progress := 0.0
	for index in range(path.size() - 1):
		var start := path[index]
		var end := path[index + 1]
		var segment := end - start
		var length_squared := segment.length_squared()
		var t := 0.0
		if length_squared > 0.0001:
			t = clampf((position - start).dot(segment) / length_squared, 0.0, 1.0)
		var closest := start + segment * t
		var distance := position.distance_to(closest)
		if distance < best_distance:
			best_distance = distance
			best_progress = (walked + t * segment.length()) / total_length
		walked += segment.length()
	return best_progress


static func _point_segment_distance(point: Vector3, segment_start: Vector3, segment_end: Vector3) -> float:
	var segment := segment_end - segment_start
	var length_squared := segment.length_squared()
	if length_squared <= 0.0001:
		return point.distance_to(segment_start)
	var t := clampf((point - segment_start).dot(segment) / length_squared, 0.0, 1.0)
	return point.distance_to(segment_start + segment * t)
