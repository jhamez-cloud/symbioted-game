class_name AIDirector
extends Node

signal callout_posted(speaker: String, message: String)

var match_controller: Node = null
var ollama_client: OllamaClient = null
var entries: Array[Dictionary] = []
var player_hero: HeroUnit = null
var running: bool = true
var _rebalance_timer: float = 15.0
var _callout_times: Dictionary = {}


func setup(
	controller: Node,
	ally_ai_heroes: Array[HeroUnit],
	enemy_heroes: Array[HeroUnit],
	player_hero_node: HeroUnit,
) -> void:
	match_controller = controller
	player_hero = player_hero_node
	ollama_client = OllamaClient.new()
	add_child(ollama_client)
	var all_ai: Array[HeroUnit] = []
	all_ai.append_array(ally_ai_heroes)
	all_ai.append_array(enemy_heroes)
	for hero: HeroUnit in all_ai:
		_register_hero(hero)
	LaneBalancer.assign_lanes(entries, player_hero)
	running = true
	_rebalance_timer = 15.0


func _register_hero(hero: HeroUnit) -> void:
	var slot := hero.slot_config
	if slot == null:
		slot = TeamSlotConfig.new()
	var persona := AIPersonaCatalog.get_by_id(slot.persona_id)
	if persona == null:
		persona = AIPersonaCatalog.get_by_id(&"balanced")
	var difficulty := clampi(slot.difficulty, 0, 2)
	var strategic := StrategicBrain.new()
	add_child(strategic)
	strategic.setup(hero, match_controller, persona, difficulty, ollama_client)
	var tactical := TacticalBrain.new()
	add_child(tactical)
	tactical.setup(hero, match_controller, persona, difficulty, strategic.get_current_decision())
	strategic.decision_ready.connect(tactical.apply_decision)
	strategic.decision_ready.connect(_on_decision_ready.bind(hero))
	tactical.team_order_finished.connect(_on_team_order_finished.bind(strategic))
	entries.append({
		"hero": hero,
		"team": hero.team,
		"tactical": tactical,
		"strategic": strategic,
		"persona": persona,
		"slot": slot,
	})


func _physics_process(delta: float) -> void:
	if not running:
		return
	_rebalance_timer -= delta
	if _rebalance_timer <= 0.0:
		_rebalance_timer = 15.0
		LaneBalancer.assign_lanes(entries, player_hero)


func apply_team_order(order: StringName, target_position: Vector3 = Vector3.INF, target_unit: Node3D = null) -> void:
	for entry: Dictionary in entries:
		if int(entry.get("team", -1)) != TeamTypes.Team.BLUE:
			continue
		var strategic := entry.get("strategic") as StrategicBrain
		var tactical := entry.get("tactical") as TacticalBrain
		if strategic != null:
			strategic.set_team_order(order, target_position)
		if tactical != null:
			tactical.apply_team_order(order, target_position, target_unit)


func apply_chat_command(message: String) -> void:
	if message.strip_edges().is_empty():
		return
	var parsed := ChatCommandParser.parse(message)
	if not parsed.is_empty():
		var order: StringName = parsed.get("order", &"group")
		var target_position: Vector3 = parsed.get("position", Vector3.INF)
		apply_team_order(order, target_position, null)
	for entry: Dictionary in entries:
		if int(entry.get("team", -1)) != TeamTypes.Team.BLUE:
			continue
		var strategic := entry.get("strategic") as StrategicBrain
		if strategic != null and strategic.has_method("set_chat_order"):
			strategic.call("set_chat_order", message)


func set_running(enabled: bool) -> void:
	running = enabled
	set_physics_process(enabled)
	for entry: Dictionary in entries:
		var strategic := entry.get("strategic") as StrategicBrain
		var tactical := entry.get("tactical") as TacticalBrain
		if strategic != null:
			strategic.set_physics_process(enabled)
		if tactical != null:
			tactical.set_physics_process(enabled)
	if not enabled and ollama_client != null:
		ollama_client.cancel_all()


func _on_decision_ready(decision: Dictionary, source: StringName, hero: HeroUnit) -> void:
	if source == &"initial" or hero == null:
		return
	var callout := str(decision.get("chat_callout", "")).strip_edges()
	if callout.is_empty():
		return
	var instance_id := hero.get_instance_id()
	var now := Time.get_ticks_msec()
	if now - int(_callout_times.get(instance_id, -999999)) < 6000:
		return
	_callout_times[instance_id] = now
	callout_posted.emit(hero.display_name, callout)


func _on_team_order_finished(strategic: StrategicBrain) -> void:
	if strategic != null:
		strategic.clear_team_order()
