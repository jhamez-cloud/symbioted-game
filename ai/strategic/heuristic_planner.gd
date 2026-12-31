class_name HeuristicPlanner
extends RefCounted


static func decide(state: Dictionary, persona: AIPersonaDefinition) -> Dictionary:
	var hp_pct := float(state.get("hp_pct", 100))
	var nearby_enemies := int(state.get("nearby_enemies", 0))
	var lowest_hp_enemy := int(state.get("lowest_hp_enemy_pct", 100))
	var mid_boss_in := int(state.get("mid_boss_in", 999))
	var late_boss_in := int(state.get("late_boss_in", 999))
	var mid_boss_alive := bool(state.get("mid_boss_alive", false))
	var late_boss_alive := bool(state.get("late_boss_alive", false))
	var late_boss_resolved := bool(state.get("late_boss_resolved", false))
	var team_order := str(state.get("team_order", "")).to_lower()
	var ally_towers: Array = state.get("ally_towers", [3, 3, 3])
	var enemy_towers: Array = state.get("enemy_towers", [3, 3, 3])
	var ally_total := _sum_ints(ally_towers)
	var enemy_total := _sum_ints(enemy_towers)
	var lane := _lane_from_short(str(state.get("lane", "MID")))
	var aggression := persona.aggression if persona != null else 0.55
	var objective_focus := persona.objective_focus if persona != null else 0.6
	var cohesion := persona.cohesion if persona != null else 0.6
	var lane_preference := persona.lane_preference if persona != null else -1
	if lane_preference < 0:
		lane_preference = lane
	var mid_boss_soon := mid_boss_in > 0 and mid_boss_in <= 20
	var late_boss_soon := not late_boss_resolved and late_boss_in > 0 and late_boss_in <= 20

	var action := AIActions.Action.PUSH_MID
	if team_order in ["retreat", "retreat_heal"]:
		action = AIActions.Action.RECALL_HEAL if hp_pct < 55.0 else AIActions.Action.DEFEND_BASE
	elif hp_pct <= 28.0 and nearby_enemies > 0:
		action = AIActions.Action.RECALL_HEAL
	elif ally_total <= 2 and enemy_total >= 5 and cohesion >= 0.5:
		action = AIActions.Action.DEFEND_BASE
	elif (mid_boss_alive or late_boss_alive or mid_boss_soon or late_boss_soon) and objective_focus >= 0.55:
		action = AIActions.Action.CONTEST_BOSS
	elif team_order == "attack_target":
		action = AIActions.Action.GANK_ENEMY
	elif team_order == "group":
		action = AIActions.Action.PUSH_MID
	elif lowest_hp_enemy <= 40 and nearby_enemies > 0 and aggression >= 0.55:
		action = AIActions.Action.GANK_ENEMY
	elif persona != null and persona.objective_focus >= 0.85 and hp_pct > 45.0:
		action = AIActions.Action.FARM_JUNGLE
	else:
		action = _lane_action(lane_preference)

	var priority := TargetPriorities.Priority.MINIONS
	if action == AIActions.Action.CONTEST_BOSS:
		priority = TargetPriorities.Priority.BOSS
	elif action == AIActions.Action.GANK_ENEMY:
		priority = TargetPriorities.Priority.LOWEST_HP_HERO
	elif action in [AIActions.Action.PUSH_TOP, AIActions.Action.PUSH_MID, AIActions.Action.PUSH_BOT]:
		priority = TargetPriorities.Priority.TOWER if aggression >= 0.65 and nearby_enemies <= 1 else TargetPriorities.Priority.MINIONS
	return {
		"action": action,
		"target_priority": priority,
		"chat_callout": _callout_for_action(action, lane_preference),
		"raw_action": AIActions.to_string_name(action),
		"raw_priority": TargetPriorities.to_string_name(priority),
	}


static func _sum_ints(values: Array) -> int:
	var total := 0
	for value: Variant in values:
		total += int(value)
	return total


static func _lane_from_short(value: String) -> int:
	match value.to_upper():
		"TOP":
			return LaneTypes.Lane.TOP
		"BOT", "BOTTOM":
			return LaneTypes.Lane.BOTTOM
	return LaneTypes.Lane.MID


static func _lane_action(lane: int) -> int:
	match lane:
		LaneTypes.Lane.TOP:
			return AIActions.Action.PUSH_TOP
		LaneTypes.Lane.BOTTOM:
			return AIActions.Action.PUSH_BOT
	return AIActions.Action.PUSH_MID


static func _callout_for_action(action: int, lane: int) -> String:
	match action:
		AIActions.Action.RECALL_HEAL:
			return "Falling back to heal. Hold the line."
		AIActions.Action.CONTEST_BOSS:
			return "Boss is up. Rotate to the pit."
		AIActions.Action.GANK_ENEMY:
			return "Found a pick. Moving to gank."
		AIActions.Action.DEFEND_BASE:
			return "Base pressure. Returning to defend."
		AIActions.Action.FARM_JUNGLE:
			return "Clearing jungle, then rotating."
		AIActions.Action.PUSH_TOP:
			return "Pushing top. Keep pressure."
		AIActions.Action.PUSH_BOT:
			return "Pushing bottom. Watch the river."
	return "Pushing mid. Rotate with me."
