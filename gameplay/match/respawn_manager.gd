class_name RespawnManager
extends Node

signal hero_respawn_changed(hero: HeroUnit, remaining: float)
signal hero_respawned(hero: HeroUnit)

var match_controller: Node = null
var _entries: Array[Dictionary] = []


func setup(controller: Node) -> void:
	match_controller = controller
	_entries.clear()


func schedule(hero: HeroUnit) -> void:
	if hero == null or not is_instance_valid(hero):
		return
	for entry: Dictionary in _entries:
		if entry.get("hero") == hero:
			return
	var remaining := hero.get_respawn_time()
	_entries.append({
		"hero": hero,
		"remaining": remaining,
		"emit_timer": 0.0,
	})
	hero_respawn_changed.emit(hero, remaining)


func get_remaining(hero: HeroUnit) -> float:
	for entry: Dictionary in _entries:
		if entry.get("hero") == hero:
			return float(entry.get("remaining", 0.0))
	return 0.0


func clear() -> void:
	_entries.clear()


func _physics_process(delta: float) -> void:
	if _entries.is_empty():
		return
	for index in range(_entries.size() - 1, -1, -1):
		var entry: Dictionary = _entries[index]
		var hero := entry.get("hero") as HeroUnit
		if hero == null or not is_instance_valid(hero):
			_entries.remove_at(index)
			continue
		var remaining := float(entry.get("remaining", 0.0)) - delta
		entry["remaining"] = remaining
		entry["emit_timer"] = float(entry.get("emit_timer", 0.0)) - delta
		if remaining <= 0.0:
			_entries.remove_at(index)
			hero.respawn_at(ArenaLayout.get_spawn_position(hero.team))
			hero_respawn_changed.emit(hero, 0.0)
			hero_respawned.emit(hero)
			continue
		_entries[index] = entry
		if float(entry.get("emit_timer", 0.0)) <= 0.0:
			entry["emit_timer"] = 0.1
			_entries[index] = entry
			hero_respawn_changed.emit(hero, remaining)
