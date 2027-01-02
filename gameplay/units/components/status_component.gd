class_name StatusComponent
extends Node

signal buffs_changed
signal buff_expired(buff_id: StringName)

var _buffs: Dictionary = {}


func add_buff(buff_id: StringName, duration: float, bonuses: Dictionary) -> void:
	if buff_id == &"" or duration <= 0.0:
		return
	_buffs[buff_id] = {
		"remaining": duration,
		"bonuses": bonuses.duplicate(true),
	}
	buffs_changed.emit()


func remove_buff(buff_id: StringName) -> void:
	if _buffs.erase(buff_id):
		buffs_changed.emit()
		buff_expired.emit(buff_id)


func has_buff(buff_id: StringName) -> bool:
	return _buffs.has(buff_id)


func get_remaining(buff_id: StringName) -> float:
	if not _buffs.has(buff_id):
		return 0.0
	return float((_buffs[buff_id] as Dictionary).get("remaining", 0.0))


func get_active_bonuses() -> Dictionary:
	var total: Dictionary = {}
	for buff_id: Variant in _buffs:
		var buff: Dictionary = _buffs[buff_id]
		var bonuses: Dictionary = buff.get("bonuses", {})
		for key: Variant in bonuses:
			total[key] = float(total.get(key, 0.0)) + float(bonuses[key])
	return total


func _physics_process(delta: float) -> void:
	if _buffs.is_empty():
		return
	var expired: Array[StringName] = []
	for buff_id: Variant in _buffs.keys():
		var buff: Dictionary = _buffs[buff_id]
		var remaining := float(buff.get("remaining", 0.0)) - delta
		if remaining <= 0.0:
			expired.append(StringName(buff_id))
		else:
			buff["remaining"] = remaining
			_buffs[buff_id] = buff
	if expired.is_empty():
		return
	for buff_id: StringName in expired:
		_buffs.erase(buff_id)
		buff_expired.emit(buff_id)
	buffs_changed.emit()
