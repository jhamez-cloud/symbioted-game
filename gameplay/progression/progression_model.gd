class_name ProgressionModel
extends RefCounted

signal level_changed(new_level: int, old_level: int)
signal experience_changed(current: float, required: float)

const MAX_LEVEL := 15

var level: int = 1
var experience: float = 0.0


func experience_to_next(level_value: int = level) -> float:
	if level_value >= MAX_LEVEL:
		return 0.0
	var steps := float(level_value - 1)
	return 180.0 + 110.0 * steps + 18.0 * steps * steps


func add_experience(amount: float) -> int:
	if amount <= 0.0 or level >= MAX_LEVEL:
		return 0
	var old_level := level
	experience += amount
	while level < MAX_LEVEL and experience >= experience_to_next(level):
		experience -= experience_to_next(level)
		level += 1
	if level >= MAX_LEVEL:
		level = MAX_LEVEL
		experience = 0.0
	if level != old_level:
		level_changed.emit(level, old_level)
	experience_changed.emit(experience, experience_to_next(level))
	return level - old_level


func reset() -> void:
	level = 1
	experience = 0.0
	experience_changed.emit(experience, experience_to_next(level))
