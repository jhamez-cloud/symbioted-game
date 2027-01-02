class_name ProjectileManager
extends Node3D

const INITIAL_POOL_SIZE := 24
const MAX_POOL_SIZE := 72

var combat_service: Node = null
var _pool: Array[Projectile] = []
var _next_index: int = 0


func setup(service: Node) -> void:
	combat_service = service
	for _index in range(INITIAL_POOL_SIZE):
		_create_projectile()


func _create_projectile() -> Projectile:
	var projectile := Projectile.new()
	add_child(projectile)
	projectile.setup(combat_service)
	_pool.append(projectile)
	return projectile


func _acquire() -> Projectile:
	for projectile: Projectile in _pool:
		if not projectile.active:
			return projectile
	if _pool.size() < MAX_POOL_SIZE:
		return _create_projectile()
	_next_index = (_next_index + 1) % _pool.size()
	_pool[_next_index].deactivate()
	return _pool[_next_index]


func spawn_homing(source: Node3D, target: Node3D, data: DamageData, speed: float, color: Color) -> void:
	var projectile := _acquire()
	projectile.activate_homing(source, target, data, speed, color)


func spawn_linear(
	source: Node3D,
	origin: Vector3,
	direction: Vector3,
	data: DamageData,
	speed: float,
	max_distance: float,
	radius: float,
	color: Color,
) -> void:
	var projectile := _acquire()
	projectile.activate_linear(source, origin, direction, data, speed, max_distance, radius, color)


func clear_all() -> void:
	for projectile: Projectile in _pool:
		projectile.deactivate()


func get_active_projectiles() -> Array[Projectile]:
	var result: Array[Projectile] = []
	for projectile: Projectile in _pool:
		if projectile.active:
			result.append(projectile)
	return result
