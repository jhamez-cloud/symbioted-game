class_name CameraRig
extends Node3D

const PITCH_DEGREES := -55.0
const MIN_DISTANCE := 16.0
const MAX_DISTANCE := 40.0
const EDGE_MARGIN := 10.0
const EDGE_PAN_SPEED := 28.0
const DRAG_PAN_SPEED := 0.055

var camera: Camera3D = null
var target: Node3D = null
var focus_position: Vector3 = Vector3.ZERO
var desired_focus: Vector3 = Vector3.ZERO
var zoom_distance: float = 27.0
var follow_enabled: bool = true
var _dragging: bool = false


func _ready() -> void:
	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.fov = 50.0
	camera.near = 0.5
	camera.far = 240.0
	camera.current = true
	add_child(camera)
	_update_camera_offset()


func setup(target_node: Node3D) -> void:
	target = target_node
	if target != null and is_instance_valid(target):
		focus_position = target.global_position
		desired_focus = focus_position
		global_position = focus_position
	follow_enabled = true
	_update_camera_offset()


func recenter() -> void:
	follow_enabled = true
	if target != null and is_instance_valid(target):
		desired_focus = target.global_position
		focus_position = target.global_position
		global_position = focus_position


func focus_on_world(world_position: Vector3) -> void:
	follow_enabled = false
	desired_focus = ArenaLayout.clamp_to_playable(world_position, 0.0)
	focus_position = desired_focus


func _physics_process(delta: float) -> void:
	if follow_enabled and target != null and is_instance_valid(target):
		desired_focus = target.global_position
	focus_position = focus_position.lerp(desired_focus, clampf(delta * 10.0, 0.0, 1.0))
	focus_position = ArenaLayout.clamp_to_playable(focus_position, 0.0)
	global_position = focus_position
	_update_camera_offset()


func _process(delta: float) -> void:
	if camera == null or _dragging or not GameSettings.edge_pan_enabled:
		return
	var viewport := get_viewport()
	if viewport == null:
		return
	var mouse_position := viewport.get_mouse_position()
	var viewport_size := viewport.get_visible_rect().size
	var pan := Vector2.ZERO
	if mouse_position.x <= EDGE_MARGIN:
		pan.x -= 1.0
	elif mouse_position.x >= viewport_size.x - EDGE_MARGIN:
		pan.x += 1.0
	if mouse_position.y <= EDGE_MARGIN:
		pan.y -= 1.0
	elif mouse_position.y >= viewport_size.y - EDGE_MARGIN:
		pan.y += 1.0
	if pan.length_squared() <= 0.001:
		return
	follow_enabled = false
	var speed := EDGE_PAN_SPEED * (zoom_distance / 27.0) * delta
	desired_focus += Vector3(pan.x, 0.0, pan.y) * speed
	desired_focus = ArenaLayout.clamp_to_playable(desired_focus, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("center_camera"):
		recenter()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("camera_drag"):
		_dragging = true
		follow_enabled = false
		return
	if event.is_action_released("camera_drag"):
		_dragging = false
		return
	if event is InputEventMouseMotion and _dragging:
		var motion := event as InputEventMouseMotion
		var scale := DRAG_PAN_SPEED * (zoom_distance / 27.0)
		desired_focus += Vector3(-motion.relative.x, 0.0, -motion.relative.y) * scale
		desired_focus = ArenaLayout.clamp_to_playable(desired_focus, 0.0)
		follow_enabled = false
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom_distance = clampf(zoom_distance - 2.5, MIN_DISTANCE, MAX_DISTANCE)
			_update_camera_offset()
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_distance = clampf(zoom_distance + 2.5, MIN_DISTANCE, MAX_DISTANCE)
			_update_camera_offset()


func screen_to_ground(screen_position: Vector2) -> Vector3:
	if camera == null:
		return Vector3.ZERO
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	if absf(direction.y) < 0.001:
		return Vector3.ZERO
	var distance := -origin.y / direction.y
	if distance < 0.0:
		return Vector3.ZERO
	var point := origin + direction * distance
	return ArenaLayout.clamp_to_playable(point)


func raycast_screen(screen_position: Vector2, collision_mask: int = 6) -> Dictionary:
	if camera == null:
		return {}
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 180.0, collision_mask)
	var space_state := get_world_3d().direct_space_state
	if space_state == null:
		return {}
	return space_state.intersect_ray(query)


func get_ground_forward() -> Vector3:
	if camera == null:
		return Vector3(0.0, 0.0, -1.0)
	var forward := -camera.global_transform.basis.z
	forward.y = 0.0
	return forward.normalized()


func get_ground_right() -> Vector3:
	if camera == null:
		return Vector3(1.0, 0.0, 0.0)
	var right := camera.global_transform.basis.x
	right.y = 0.0
	return right.normalized()


func _update_camera_offset() -> void:
	if camera == null:
		return
	var pitch_radians := deg_to_rad(PITCH_DEGREES)
	var height := absf(sin(pitch_radians)) * zoom_distance
	var behind := absf(cos(pitch_radians)) * zoom_distance
	camera.position = Vector3(0.0, height, behind)
	camera.rotation_degrees = Vector3(PITCH_DEGREES, 0.0, 0.0)
