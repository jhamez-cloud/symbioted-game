class_name AbilityController
extends Node

signal ability_cast(index: int, ability_id: StringName)
signal ability_failed(index: int, reason: StringName)
signal cooldowns_changed

var hero: Node3D = null
var runtimes: Array[AbilityRuntime] = []
var passive_definition: AbilityDefinition = null


func setup(hero_node: Node3D, definition: HeroDefinition) -> void:
	hero = hero_node
	runtimes.clear()
	passive_definition = null
	if definition == null:
		return
	if definition.passive != null:
		passive_definition = definition.passive.duplicate_runtime()
	for ability: AbilityDefinition in definition.abilities:
		runtimes.append(AbilityRuntime.new(ability))
	cooldowns_changed.emit()


func tick(delta: float) -> void:
	var any_finished := false
	for runtime: AbilityRuntime in runtimes:
		if runtime.tick(delta):
			any_finished = true
	if any_finished:
		cooldowns_changed.emit()


func try_cast(index: int, aim_point: Vector3) -> bool:
	if hero == null or index < 0 or index >= runtimes.size():
		return false
	if hero.has_method("is_alive") and not bool(hero.call("is_alive")):
		ability_failed.emit(index, &"dead")
		return false
	var runtime := runtimes[index]
	if not runtime.is_ready():
		ability_failed.emit(index, &"cooldown")
		return false
	var definition := runtime.definition
	var health: HealthComponent = hero.get("health") as HealthComponent
	if health != null and not health.consume_mana(definition.mana_cost):
		ability_failed.emit(index, &"mana")
		return false
	var validation := AbilityExecutor.validate_cast(hero, definition, aim_point)
	if validation != &"":
		if health != null:
			health.restore_mana(definition.mana_cost)
		ability_failed.emit(index, validation)
		return false
	var stats: UnitStats = hero.get("stats") as UnitStats
	var cdr := stats.cooldown_reduction if stats != null else 0.0
	runtime.start_cooldown(cdr)
	var cast_ok := AbilityExecutor.cast(hero, definition, aim_point)
	if not cast_ok:
		runtime.cooldown_remaining = 0.0
		if health != null:
			health.restore_mana(definition.mana_cost)
		ability_failed.emit(index, &"invalid")
		return false
	ability_cast.emit(index, definition.id)
	cooldowns_changed.emit()
	return true


func get_runtime(index: int) -> AbilityRuntime:
	if index < 0 or index >= runtimes.size():
		return null
	return runtimes[index]


func get_cooldown_remaining(index: int) -> float:
	var runtime := get_runtime(index)
	return runtime.cooldown_remaining if runtime != null else 0.0


func get_cooldown_ratio(index: int) -> float:
	var runtime := get_runtime(index)
	if runtime == null:
		return 0.0
	var stats: UnitStats = (hero.get("stats") as UnitStats) if hero != null else null
	var cdr := stats.cooldown_reduction if stats != null else 0.0
	return runtime.get_cooldown_ratio(cdr)


func is_ready(index: int) -> bool:
	var runtime := get_runtime(index)
	return runtime != null and runtime.is_ready()
