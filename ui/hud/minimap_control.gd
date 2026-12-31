class_name MinimapControl
extends Control

const MAP_HALF := 56.0
const PING_LIFETIME := 3.2

var match_controller: Node = null
var _pings: Array[Dictionary] = []


func setup(controller: Node) -> void:
	match_controller = controller
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Click the minimap to focus the camera and ping the team."
	_pings.clear()
	resized.connect(queue_redraw)


func add_ping(ping_type: StringName, world_position: Vector3) -> void:
	_pings.append({
		"type": ping_type,
		"position": world_position,
		"time": PING_LIFETIME,
	})
	if _pings.size() > 12:
		_pings.pop_front()
	queue_redraw()


func _process(delta: float) -> void:
	if _pings.is_empty():
		return
	for index in range(_pings.size() - 1, -1, -1):
		var ping: Dictionary = _pings[index]
		ping["time"] = float(ping.get("time", 0.0)) - delta
		if float(ping["time"]) <= 0.0:
			_pings.remove_at(index)
		else:
			_pings[index] = ping
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if match_controller == null:
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			var world_position := _screen_to_world(button.position)
			if match_controller.has_method("issue_ping"):
				match_controller.call("issue_ping", &"attack", world_position)
			var camera_rig: Node = match_controller.call("get_camera_rig") as Node
			if camera_rig != null and camera_rig.has_method("focus_on_world"):
				camera_rig.call("focus_on_world", world_position)
			accept_event()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.03, 0.055, 0.085, 0.96), true)
	draw_rect(rect, UiTheme.BORDER, false, 1.5)
	if match_controller == null:
		return
	_draw_lanes()
	_draw_structures()
	_draw_neutrals()
	_draw_heroes()
	_draw_pings()


func _draw_lanes() -> void:
	for lane: int in LaneTypes.all():
		var path := ArenaLayout.get_blue_lane_path(lane)
		var points := PackedVector2Array()
		for point: Vector3 in path:
			points.append(_world_to_screen(point))
		if points.size() >= 2:
			draw_polyline(points, Color(0.20, 0.29, 0.38, 0.75), 2.0, true)


func _draw_structures() -> void:
	var structure_manager: Node = match_controller.call("get_structure_manager") as Node if match_controller.has_method("get_structure_manager") else null
	if structure_manager == null or not structure_manager.has_method("get_snapshots"):
		return
	for snapshot: Dictionary in structure_manager.call("get_snapshots") as Array[Dictionary]:
		if not bool(snapshot.get("active", false)):
			continue
		var point := _world_to_screen(snapshot["position"] as Vector3)
		var team := int(snapshot.get("team", TeamTypes.Team.BLUE))
		var color := TeamTypes.color(team)
		var is_core := int(snapshot.get("kind", 0)) == UnitKinds.Kind.CORE
		if is_core:
			draw_rect(Rect2(point - Vector2(5, 5), Vector2(10, 10)), color, true)
		else:
			draw_rect(Rect2(point - Vector2(3, 3), Vector2(6, 6)), color, true)


func _draw_neutrals() -> void:
	var jungle_manager: Node = match_controller.call("get_jungle_manager") as Node if match_controller.has_method("get_jungle_manager") else null
	if jungle_manager == null:
		return
	for snapshot: Dictionary in jungle_manager.call("get_camp_snapshots") as Array[Dictionary]:
		if not bool(snapshot.get("alive", false)):
			continue
		var point := _world_to_screen(snapshot["position"] as Vector3)
		draw_circle(point, 2.4, Color(0.52, 0.78, 0.42, 0.9))
	for snapshot: Dictionary in jungle_manager.call("get_boss_snapshots") as Array[Dictionary]:
		if not bool(snapshot.get("alive", false)):
			continue
		var point := _world_to_screen(snapshot["position"] as Vector3)
		draw_circle(point, 4.6, Color(0.95, 0.72, 0.22, 0.95))


func _draw_heroes() -> void:
	if not match_controller.has_method("get_hero_snapshots"):
		return
	for snapshot: Dictionary in match_controller.call("get_hero_snapshots") as Array[Dictionary]:
		if not bool(snapshot.get("alive", false)):
			continue
		var point := _world_to_screen(snapshot["position"] as Vector3)
		var color := TeamTypes.color(int(snapshot.get("team", TeamTypes.Team.BLUE)))
		var radius := 5.0 if bool(snapshot.get("is_player", false)) else 3.8
		draw_circle(point, radius + 1.5, Color(0.02, 0.03, 0.05, 0.9))
		draw_circle(point, radius, Color(1.0, 0.86, 0.38) if bool(snapshot.get("is_player", false)) else color)


func _draw_pings() -> void:
	for ping: Dictionary in _pings:
		var remaining := float(ping.get("time", 0.0))
		var point := _world_to_screen(ping["position"] as Vector3)
		var alpha := clampf(remaining / PING_LIFETIME, 0.0, 1.0)
		var ping_type := StringName(str(ping.get("type", &"attack")))
		var color := UiTheme.DANGER if ping_type == &"retreat" else UiTheme.GOLD
		color.a = alpha
		var pulse := 1.0 + (1.0 - alpha) * 1.8
		draw_arc(point, 14.0 * pulse, 0.0, TAU, 20, color, 2.0, true)
		draw_line(point + Vector2(-6, 0), point + Vector2(6, 0), color, 2.0, true)
		draw_line(point + Vector2(0, -6), point + Vector2(0, 6), color, 2.0, true)


func _world_to_screen(world_position: Vector3) -> Vector2:
	var normalized := Vector2(
		(world_position.x + MAP_HALF) / (MAP_HALF * 2.0),
		(world_position.z + MAP_HALF) / (MAP_HALF * 2.0),
	)
	return Vector2(normalized.x * size.x, normalized.y * size.y)


func _screen_to_world(screen_position: Vector2) -> Vector3:
	var normalized := Vector2(
		clampf(screen_position.x / maxf(1.0, size.x), 0.0, 1.0),
		clampf(screen_position.y / maxf(1.0, size.y), 0.0, 1.0),
	)
	return Vector3(
		normalized.x * MAP_HALF * 2.0 - MAP_HALF,
		0.0,
		normalized.y * MAP_HALF * 2.0 - MAP_HALF,
	)
