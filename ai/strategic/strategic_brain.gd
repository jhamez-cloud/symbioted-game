class_name StrategicBrain
extends Node

signal decision_ready(decision: Dictionary, source: StringName)

var hero: HeroUnit = null
var match_controller: Node = null
var persona: AIPersonaDefinition = null
var difficulty: int = 1
var poll_interval: float = 3.2
var poll_timer: float = 0.0
var team_order: StringName = &""
var team_order_position: Vector3 = Vector3.INF
var chat_order: String = ""
var _chat_order_timer: float = 0.0
var current_decision: Dictionary = {}
var _client: OllamaClient = null
var _request_in_flight: bool = false
var _request_id: int = -1
var _pending_state: Dictionary = {}


func _ready() -> void:
	if not GlobalEventBus.settings_changed.is_connected(_on_settings_changed):
		GlobalEventBus.settings_changed.connect(_on_settings_changed)


func setup(
	hero_node: HeroUnit,
	controller: Node,
	persona_definition: AIPersonaDefinition,
	difficulty_value: int,
	client: OllamaClient,
) -> void:
	hero = hero_node
	match_controller = controller
	persona = persona_definition
	difficulty = clampi(difficulty_value, 0, 2)
	_client = client
	_refresh_poll_interval()
	poll_timer = randf_range(0.15, poll_interval)
	team_order = &""
	team_order_position = Vector3.INF
	chat_order = ""
	_chat_order_timer = 0.0
	_request_in_flight = false
	_pending_state = PromptBuilder.build_state(match_controller, hero, persona, team_order, team_order_position, chat_order)
	current_decision = HeuristicPlanner.decide(_pending_state, persona)
	decision_ready.emit(current_decision, &"initial")


func _on_settings_changed() -> void:
	_refresh_poll_interval(true)


func _refresh_poll_interval(clamp_timer: bool = false) -> void:
	var minimum := maxf(0.5, GameSettings.ai_poll_min_seconds)
	var maximum := maxf(minimum, GameSettings.ai_poll_max_seconds)
	var difficulty_factor := clampf(float(difficulty) / 2.0, 0.0, 1.0)
	poll_interval = lerpf(maximum, minimum, difficulty_factor)
	if clamp_timer:
		poll_timer = minf(maxf(poll_timer, 0.0), poll_interval)


func set_team_order(order: StringName, target_position: Vector3 = Vector3.INF) -> void:
	team_order = order
	team_order_position = target_position
	if hero == null or not is_instance_valid(hero) or not hero.is_alive():
		return
	var state := PromptBuilder.build_state(match_controller, hero, persona, team_order, team_order_position, chat_order)
	_pending_state = state
	current_decision = HeuristicPlanner.decide(state, persona)
	decision_ready.emit(current_decision, &"team_order")


func clear_team_order() -> void:
	team_order = &""
	team_order_position = Vector3.INF


func set_chat_order(message: String) -> void:
	chat_order = message.strip_edges().substr(0, 160)
	_chat_order_timer = 12.0
	if hero == null or not is_instance_valid(hero) or not hero.is_alive():
		return
	var state := PromptBuilder.build_state(match_controller, hero, persona, team_order, team_order_position, chat_order)
	_pending_state = state
	current_decision = HeuristicPlanner.decide(state, persona)
	decision_ready.emit(current_decision, &"chat_order")


func get_current_decision() -> Dictionary:
	return current_decision


func _physics_process(delta: float) -> void:
	if hero == null or not is_instance_valid(hero) or not hero.is_alive():
		return
	if _chat_order_timer > 0.0:
		_chat_order_timer = maxf(0.0, _chat_order_timer - delta)
		if _chat_order_timer <= 0.0:
			chat_order = ""
	poll_timer -= delta
	if poll_timer > 0.0 or _request_in_flight:
		return
	poll_timer = poll_interval
	_request_decision()


func _request_decision() -> void:
	if hero == null or not is_instance_valid(hero):
		return
	_pending_state = PromptBuilder.build_state(match_controller, hero, persona, team_order, team_order_position, chat_order)
	if _client == null or not GameSettings.ollama_enabled:
		_apply_fallback(_pending_state, &"heuristic")
		return
	var messages: Array = [
		{"role": "system", "content": PromptBuilder.system_prompt(persona, hero.display_name)},
		{"role": "user", "content": PromptBuilder.build_user_prompt(_pending_state)},
	]
	_request_in_flight = true
	_request_id = _client.request_chat(messages, PromptBuilder.decision_schema(), Callable(self, "_on_ollama_response"), 2.5)
	if _request_id < 0:
		_request_in_flight = false
		_apply_fallback(_pending_state, &"heuristic")


func _on_ollama_response(success: bool, content: String, _error: String) -> void:
	if not is_inside_tree():
		return
	_request_in_flight = false
	if success:
		var parsed := PromptBuilder.parse_decision(content)
		if not parsed.is_empty():
			_apply_decision(parsed, &"ollama")
			return
	_apply_fallback(_pending_state, &"heuristic")


func _apply_fallback(state: Dictionary, source: StringName) -> void:
	_apply_decision(HeuristicPlanner.decide(state, persona), source)


func _apply_decision(decision: Dictionary, source: StringName) -> void:
	current_decision = decision
	decision_ready.emit(decision, source)
