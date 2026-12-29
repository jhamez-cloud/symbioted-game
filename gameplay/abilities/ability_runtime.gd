class_name AbilityRuntime
extends RefCounted

var definition: AbilityDefinition = null
var cooldown_remaining: float = 0.0
var rank: int = 1


func _init(source_definition: AbilityDefinition = null) -> void:
	if source_definition != null:
		definition = source_definition.duplicate_runtime()


func tick(delta: float) -> bool:
	if cooldown_remaining <= 0.0:
		return false
	cooldown_remaining = maxf(0.0, cooldown_remaining - delta)
	return cooldown_remaining <= 0.0


func start_cooldown(cooldown_reduction: float = 0.0) -> void:
	if definition == null:
		return
	cooldown_remaining = maxf(0.5, definition.cooldown * (1.0 - clampf(cooldown_reduction, 0.0, 0.4)))


func is_ready() -> bool:
	return definition != null and cooldown_remaining <= 0.0


func get_cooldown_duration(cooldown_reduction: float = 0.0) -> float:
	if definition == null:
		return 0.0
	return maxf(0.5, definition.cooldown * (1.0 - clampf(cooldown_reduction, 0.0, 0.4)))


func get_cooldown_ratio(cooldown_reduction: float = 0.0) -> float:
	var duration := get_cooldown_duration(cooldown_reduction)
	if duration <= 0.0:
		return 0.0
	return clampf(cooldown_remaining / duration, 0.0, 1.0)
