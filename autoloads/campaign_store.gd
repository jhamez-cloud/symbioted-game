extends Node

const SAVE_PATH := "user://campaign_save.json"

var _completed_stages: Array[int] = []
var _unlocked_personas: Array[StringName] = [&"balanced"]
var _best_times: Dictionary = {}


func _ready() -> void:
	load_progress()


func load_progress() -> void:
	_completed_stages.clear()
	_unlocked_personas = [&"balanced"]
	_best_times.clear()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		return
	var data: Dictionary = parsed
	for value: Variant in data.get("completed_stages", []):
		_completed_stages.append(int(value))
	for value: Variant in data.get("unlocked_personas", []):
		var persona_id := StringName(str(value))
		if not _unlocked_personas.has(persona_id):
			_unlocked_personas.append(persona_id)
	var times: Variant = data.get("best_times", {})
	if times is Dictionary:
		_best_times = times


func save_progress() -> void:
	var data := {
		"completed_stages": _completed_stages,
		"unlocked_personas": _unlocked_personas.map(func(id: StringName) -> String: return String(id)),
		"best_times": _best_times,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()


func is_stage_unlocked(stage_index: int) -> bool:
	if stage_index <= 0:
		return true
	return _completed_stages.has(stage_index - 1)


func is_stage_completed(stage_index: int) -> bool:
	return _completed_stages.has(stage_index)


func complete_stage(stage_index: int, match_time: float = 0.0) -> void:
	if stage_index < 0 or stage_index >= CampaignCatalog.stage_count():
		return
	if not _completed_stages.has(stage_index):
		_completed_stages.append(stage_index)
		_completed_stages.sort()
	var stage := CampaignCatalog.get_stage(stage_index)
	if stage != null and stage.reward_persona_id != &"" and not _unlocked_personas.has(stage.reward_persona_id):
		_unlocked_personas.append(stage.reward_persona_id)
	if match_time > 0.0:
		var key := str(stage_index)
		var previous := float(_best_times.get(key, 0.0))
		if previous <= 0.0 or match_time < previous:
			_best_times[key] = match_time
	save_progress()
	GlobalEventBus.campaign_progress_changed.emit()


func reset_progress() -> void:
	_completed_stages.clear()
	_unlocked_personas = [&"balanced"]
	_best_times.clear()
	save_progress()
	GlobalEventBus.campaign_progress_changed.emit()


func get_completed_stages() -> Array[int]:
	return _completed_stages.duplicate()


func get_unlocked_personas() -> Array[StringName]:
	return _unlocked_personas.duplicate()


func is_persona_unlocked(persona_id: StringName) -> bool:
	return _unlocked_personas.has(persona_id)
