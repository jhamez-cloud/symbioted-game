class_name EffectPool
extends Node3D

const POOL_SIZE := 24

var _effects: Array[MeshInstance3D] = []
var _active: Array[Dictionary] = []
var _next_index: int = 0


func _ready() -> void:
	for _index in range(POOL_SIZE):
		var effect := MeshInstance3D.new()
		effect.mesh = VisualLibrary.cylinder_mesh(0.5, 0.5, 0.06)
		effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		effect.visible = false
		add_child(effect)
		_effects.append(effect)


func spawn_burst(center: Vector3, radius: float, color: Color, duration: float = 0.28) -> void:
	if _effects.is_empty():
		return
	var effect := _effects[_next_index]
	_next_index = (_next_index + 1) % _effects.size()
	effect.material_override = VisualLibrary.material(color, 1.1)
	effect.global_position = Vector3(center.x, 0.12, center.z)
	effect.scale = Vector3(0.25, 1.0, 0.25)
	effect.visible = true
	_active.append({
		"effect": effect,
		"time": duration,
		"duration": duration,
		"radius": maxf(0.5, radius),
	})


func spawn_impact(position: Vector3, color: Color) -> void:
	spawn_burst(position, 1.1, color, 0.16)


func _physics_process(delta: float) -> void:
	if _active.is_empty():
		return
	for index in range(_active.size() - 1, -1, -1):
		var entry: Dictionary = _active[index]
		var remaining := float(entry["time"]) - delta
		var effect: MeshInstance3D = entry["effect"]
		if remaining <= 0.0:
			effect.visible = false
			_active.remove_at(index)
			continue
		entry["time"] = remaining
		_active[index] = entry
		var progress := 1.0 - remaining / float(entry["duration"])
		var scale_value := lerpf(0.25, float(entry["radius"]) * 2.0, progress)
		effect.scale = Vector3(scale_value, 1.0, scale_value)
