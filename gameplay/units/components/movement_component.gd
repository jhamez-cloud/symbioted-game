class_name MovementComponent
extends Node

const ARRIVAL_DISTANCE := 0.65
const RETARGET_EPSILON := 0.3

var body: CharacterBody3D = null
var agent: NavigationAgent3D = null
var speed: float = 5.5
var direct_direction: Vector3 = Vector3.ZERO
var has_move_target: bool = false
var move_target: Vector3 = Vector3.ZERO
var _target_dirty: bool = false
var _ready_frames: int = 0
var _nav_ready: bool = false


func setup(character_body: CharacterBody3D, nav_agent: NavigationAgent3D, collision_radius: float = 0.55) -> void:
	body = character_body
	agent = nav_agent
	if agent != null:
		agent.path_desired_distance = 0.8
		agent.target_desired_distance = 0.9
		agent.avoidance_enabled = true
		agent.radius = collision_radius
		agent.height = 1.8
		agent.neighbor_distance = 4.0
		agent.max_neighbors = 6


func set_speed(value: float) -> void:
	speed = maxf(0.5, value)


func move_to(target_position: Vector3) -> void:
	move_target = target_position
	has_move_target = true
	direct_direction = Vector3.ZERO
	_target_dirty = true


func set_direct_direction(direction: Vector3) -> void:
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() <= 0.0001:
		direct_direction = Vector3.ZERO
		return
	direct_direction = flat.normalized()
	has_move_target = false
	_target_dirty = false


func stop() -> void:
	has_move_target = false
	direct_direction = Vector3.ZERO
	_target_dirty = false
	if body != null:
		body.velocity = Vector3.ZERO


func is_moving() -> bool:
	return has_move_target or direct_direction.length_squared() > 0.001


func has_arrived() -> bool:
	if body == null:
		return true
	if direct_direction.length_squared() > 0.001:
		return false
	if not has_move_target:
		return true
	var delta := body.global_position - move_target
	delta.y = 0.0
	return delta.length() <= ARRIVAL_DISTANCE


func face_position(world_position: Vector3) -> void:
	if body == null:
		return
	var direction := world_position - body.global_position
	direction.y = 0.0
	face_direction(direction)


func face_direction(direction: Vector3) -> void:
	if body == null:
		return
	var flat := Vector3(direction.x, 0.0, direction.z)
	if flat.length_squared() <= 0.0001:
		return
	body.rotation.y = atan2(-flat.x, -flat.z)


func _physics_process(delta: float) -> void:
	if body == null:
		return
	if body.has_method("is_alive") and not bool(body.call("is_alive")):
		body.velocity = Vector3.ZERO
		return
	_ready_frames += 1
	if direct_direction.length_squared() > 0.001:
		body.velocity = direct_direction * speed
		face_direction(direct_direction)
		body.move_and_slide()
		return
	if not has_move_target:
		if body.velocity.length_squared() > 0.001:
			body.velocity = Vector3.ZERO
		return
	var to_target := move_target - body.global_position
	to_target.y = 0.0
	if to_target.length() <= ARRIVAL_DISTANCE:
		stop()
		return
	var direction := to_target.normalized()
	if _try_navigation():
		if not agent.is_navigation_finished():
			var next_position := agent.get_next_path_position()
			var path_delta := next_position - body.global_position
			path_delta.y = 0.0
			if path_delta.length_squared() > 0.001:
				direction = path_delta.normalized()
	body.velocity = direction * speed
	face_direction(direction)
	body.move_and_slide()


func _try_navigation() -> bool:
	if agent == null:
		return false
	var map_rid := agent.get_navigation_map()
	if not map_rid.is_valid():
		return false
	if NavigationServer3D.map_get_iteration_id(map_rid) == 0:
		return false
	if _ready_frames < 2:
		return false
	if _target_dirty:
		agent.target_position = move_target
		_target_dirty = false
		_nav_ready = true
	return _nav_ready
