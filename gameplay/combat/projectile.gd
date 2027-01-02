class_name Projectile
extends Node3D

var combat_service: Node = null
var visual: MeshInstance3D = null
var active: bool = false
var source: Node3D = null
var target: Node3D = null
var data: DamageData = null
var direction: Vector3 = Vector3.ZERO
var speed: float = 20.0
var max_distance: float = 24.0
var traveled: float = 0.0
var hit_radius: float = 0.6
var homing: bool = false
var _hit_ids: Dictionary = {}


func setup(service: Node) -> void:
	combat_service = service
	visual = MeshInstance3D.new()
	visual.mesh = VisualLibrary.sphere_mesh(0.22)
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(visual)
	visible = false
	set_physics_process(false)


func activate_homing(source_node: Node3D, target_node: Node3D, damage: DamageData, projectile_speed: float, color: Color) -> void:
	source = source_node
	target = target_node
	data = damage
	speed = maxf(4.0, projectile_speed)
	max_distance = 32.0
	traveled = 0.0
	hit_radius = 0.65
	homing = true
	_hit_ids.clear()
	global_position = source.global_position + Vector3.UP * 1.1
	visual.material_override = VisualLibrary.material(color, 1.2)
	visual.scale = Vector3.ONE
	visible = true
	active = true
	set_physics_process(true)


func activate_linear(
	source_node: Node3D,
	origin: Vector3,
	travel_direction: Vector3,
	damage: DamageData,
	projectile_speed: float,
	max_travel: float,
	radius: float,
	color: Color,
) -> void:
	source = source_node
	target = null
	data = damage
	speed = maxf(4.0, projectile_speed)
	max_distance = maxf(2.0, max_travel)
	traveled = 0.0
	hit_radius = maxf(0.3, radius)
	homing = false
	direction = travel_direction.normalized()
	_hit_ids.clear()
	global_position = origin
	visual.material_override = VisualLibrary.material(color, 1.4)
	visual.scale = Vector3.ONE * maxf(0.8, radius * 1.4)
	visible = true
	active = true
	set_physics_process(true)


func deactivate() -> void:
	active = false
	visible = false
	source = null
	target = null
	data = null
	_hit_ids.clear()
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not active:
		return
	if homing:
		_update_homing(delta)
	else:
		_update_linear(delta)


func _update_homing(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		deactivate()
		return
	if target.has_method("is_alive") and not bool(target.call("is_alive")):
		deactivate()
		return
	var target_point := target.global_position + Vector3.UP * 0.9
	var offset := target_point - global_position
	var distance := offset.length()
	var step := speed * delta
	if distance <= step + hit_radius:
		if combat_service != null:
			combat_service.call("deal_damage", source, target, data)
		deactivate()
		return
	global_position += offset.normalized() * step


func _update_linear(delta: float) -> void:
	var step_vector := direction * speed * delta
	global_position += step_vector
	traveled += step_vector.length()
	if combat_service == null:
		deactivate()
		return
	var hit: Node3D = combat_service.call("find_first_hostile_near", global_position, int(data.source_team), hit_radius, false, source) as Node3D
	if hit != null and is_instance_valid(hit):
		var instance_id: int = hit.get_instance_id()
		if not _hit_ids.has(instance_id):
			_hit_ids[instance_id] = true
			combat_service.call("deal_damage", source, hit, data)
			deactivate()
			return
	if traveled >= max_distance:
		deactivate()
