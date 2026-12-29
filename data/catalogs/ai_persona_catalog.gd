class_name AIPersonaCatalog
extends RefCounted

static var _cache: Dictionary = {}
static var _order: Array[StringName] = []


static func _ensure_built() -> void:
	if _cache.is_empty():
		_register(_persona(&"balanced", "Balanced Tactician", "Rotates between lanes, objectives, and team fights without taking unnecessary risks.", 0.55, 0.65, 0.6, 0.5, -1, [&"PUSH_MID", &"GANK_ENEMY", &"CONTEST_BOSS", &"DEFEND_BASE"], ["Hold the line. I will rotate with the team.", "Mid is stable. Looking for the next opening."], Color(0.55, 0.8, 1.0)))
		_register(_persona(&"duelist", "Aggressive Duelist", "Pressures enemy heroes and punishes isolated targets, but must be reined in by team orders.", 0.95, 0.4, 0.45, 0.85, LaneTypes.Lane.TOP, [&"PUSH_TOP", &"GANK_ENEMY", &"PUSH_MID"], ["I see a duel. Do not slow me down.", "Top is mine. Send help only if you want the tower faster."], Color(1.0, 0.48, 0.34)))
		_register(_persona(&"support", "Protective Support", "Stays near allies, prioritizes saves, and keeps the carry alive through dangerous fights.", 0.35, 0.95, 0.6, 0.35, LaneTypes.Lane.BOTTOM, [&"DEFEND_BASE", &"PUSH_BOT", &"CONTEST_BOSS", &"RECALL_HEAL"], ["Stay close. I will cover your retreat.", "Carry is safe. I am shadowing the group."], Color(0.42, 0.92, 0.68)))
		_register(_persona(&"hunter", "Objective Hunter", "Tracks buffs, bosses, and tower windows. Prefers guaranteed value over long chases.", 0.65, 0.6, 0.95, 0.55, LaneTypes.Lane.MID, [&"CONTEST_BOSS", &"FARM_JUNGLE", &"GANK_ENEMY", &"PUSH_MID"], ["Boss timer is the priority.", "Camp clear first, then we take the objective."], Color(0.92, 0.74, 0.3)))
		_register(_persona(&"splitter", "Split-Pusher", "Creates pressure in side lanes and forces the enemy to answer waves.", 0.55, 0.25, 0.8, 0.45, LaneTypes.Lane.BOTTOM, [&"PUSH_BOT", &"PUSH_TOP", &"DEFEND_BASE"], ["Keep them busy. I am pressuring the side lane.", "Do not chase me. Take the opposite objective."], Color(0.78, 0.62, 1.0)))


static func _persona(
	id: StringName,
	display_name: String,
	description: String,
	aggression: float,
	cohesion: float,
	objective_focus: float,
	risk_tolerance: float,
	lane_preference: int,
	preferred_actions: Array,
	chat_lines: Array,
	accent: Color,
) -> AIPersonaDefinition:
	var persona := AIPersonaDefinition.new()
	persona.id = id
	persona.display_name = display_name
	persona.description = description
	persona.aggression = aggression
	persona.cohesion = cohesion
	persona.objective_focus = objective_focus
	persona.risk_tolerance = risk_tolerance
	persona.lane_preference = lane_preference
	for action: Variant in preferred_actions:
		persona.preferred_actions.append(StringName(str(action)))
	for line: Variant in chat_lines:
		persona.chat_lines.append(str(line))
	persona.accent_color = accent
	return persona


static func _register(persona: AIPersonaDefinition) -> void:
	_cache[persona.id] = persona
	_order.append(persona.id)


static func all() -> Array[AIPersonaDefinition]:
	_ensure_built()
	var result: Array[AIPersonaDefinition] = []
	for persona_id: StringName in _order:
		result.append(_cache[persona_id] as AIPersonaDefinition)
	return result


static func get_by_id(persona_id: StringName) -> AIPersonaDefinition:
	_ensure_built()
	return _cache.get(persona_id) as AIPersonaDefinition


static func default_persona_for_lane(lane: int) -> StringName:
	match lane:
		LaneTypes.Lane.TOP:
			return &"duelist"
		LaneTypes.Lane.BOTTOM:
			return &"support"
		LaneTypes.Lane.MID:
			return &"balanced"
	return &"balanced"
