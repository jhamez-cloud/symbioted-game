class_name PromptBuilder
extends RefCounted

const ALLOWED_ACTIONS: Array[String] = [
	"PUSH_TOP", "PUSH_MID", "PUSH_BOT", "FARM_JUNGLE",
	"GANK_ENEMY", "CONTEST_BOSS", "DEFEND_BASE", "RECALL_HEAL",
]
const ALLOWED_PRIORITIES: Array[String] = ["MINIONS", "TOWER", "LOWEST_HP_HERO", "BOSS"]


static func system_prompt(persona: AIPersonaDefinition, hero_name: String) -> String:
	var persona_name := persona.display_name if persona != null else "Balanced Tactician"
	return (
		"/no_think You are %s, the %s controlling %s in a 3-lane MOBA. "
		+ "Choose one macro action from PUSH_TOP, PUSH_MID, PUSH_BOT, FARM_JUNGLE, GANK_ENEMY, CONTEST_BOSS, DEFEND_BASE, RECALL_HEAL. "
		+ "Choose target_priority from MINIONS, TOWER, LOWEST_HP_HERO, BOSS. "
		+ "Do not contest a boss that is dead or already resolved. "
		+ "Respect high-priority team_order and keep chat_callout under 120 characters. "
		+ "Return ONLY valid JSON with keys action, target_priority, chat_callout."
	) % [persona_name, persona.description if persona != null else "team-oriented", hero_name]


static func decision_schema() -> Dictionary:
	return {
		"type": "object",
		"properties": {
			"action": {"type": "string", "enum": ALLOWED_ACTIONS},
			"target_priority": {"type": "string", "enum": ALLOWED_PRIORITIES},
			"chat_callout": {"type": "string", "maxLength": 120},
		},
		"required": ["action", "target_priority", "chat_callout"],
		"additionalProperties": false,
	}


static func build_state(
	match_controller: Node,
	hero: Node3D,
	persona: AIPersonaDefinition,
	team_order: StringName,
	team_order_position: Vector3,
	chat_order: String = "",
) -> Dictionary:
	var health: HealthComponent = hero.get("health") as HealthComponent
	var slot: TeamSlotConfig = hero.get("slot_config") as TeamSlotConfig
	var team := int(hero.get("team"))
	var lane := slot.lane if slot != null else ArenaLayout.nearest_lane_to_position(hero.global_position)
	var context: Dictionary = {}
	if match_controller != null and match_controller.has_method("build_ai_context"):
		context = match_controller.call("build_ai_context", hero) as Dictionary
	var combat_service: Node = hero.get("combat_service") as Node
	var nearby_enemies := 0
	var lowest_hp_enemy_pct := 100
	if combat_service != null:
		var nearby: Array[Node3D] = combat_service.call("find_units_in_radius", hero.global_position, team, 10.0, false, hero) as Array[Node3D]
		nearby_enemies = nearby.size()
		var enemy_hero: Node3D = combat_service.call("find_nearest_enemy_hero", hero, 18.0, team, true) as Node3D
		if enemy_hero != null:
			var enemy_health: HealthComponent = enemy_hero.get("health") as HealthComponent
			if enemy_health != null and enemy_health.max_health > 0.0:
				lowest_hp_enemy_pct = roundi(enemy_health.current_health / enemy_health.max_health * 100.0)
	var state := {
		"hero": str(hero.get("display_name")),
		"role": HeroRoles.display_name(int((hero.get("hero_definition") as HeroDefinition).role)) if hero.get("hero_definition") != null else "Fighter",
		"lane": LaneTypes.short_name(lane),
		"hp_pct": roundi((health.current_health / maxf(1.0, health.max_health)) * 100.0) if health != null else 100,
		"mana_pct": roundi((health.current_mana / maxf(1.0, health.max_mana)) * 100.0) if health != null else 100,
		"level": int(hero.call("get_level")) if hero.has_method("get_level") else 1,
		"gold": int((hero.get("inventory") as InventoryModel).gold) if hero.get("inventory") != null else 0,
		"gold_diff": int(context.get("gold_diff", 0)),
		"ally_towers": context.get("ally_towers", [3, 3, 3]),
		"enemy_towers": context.get("enemy_towers", [3, 3, 3]),
		"mid_boss_in": int(context.get("mid_boss_in", 0)),
		"late_boss_in": int(context.get("late_boss_in", 0)),
		"mid_boss_alive": bool(context.get("mid_boss_alive", false)),
		"late_boss_alive": bool(context.get("late_boss_alive", false)),
		"late_boss_resolved": bool(context.get("late_boss_resolved", false)),
		"nearby_enemies": nearby_enemies,
		"lowest_hp_enemy_pct": lowest_hp_enemy_pct,
		"persona": persona.display_name if persona != null else "Balanced Tactician",
	}
	if team_order != &"":
		state["team_order"] = String(team_order)
		if team_order_position.x < 1.0e6:
			state["team_order_pos"] = [roundi(team_order_position.x), roundi(team_order_position.z)]
	if not chat_order.is_empty():
		state["team_chat"] = chat_order
	return state


static func build_user_prompt(state: Dictionary) -> String:
	return JSON.stringify(state)


static func parse_decision(content: String) -> Dictionary:
	var text := content.strip_edges()
	if text.begins_with("```"):
		var first_newline := text.find("\n")
		if first_newline >= 0:
			text = text.substr(first_newline + 1)
		if text.ends_with("```"):
			text = text.substr(0, text.length() - 3)
	var start := text.find("{")
	var finish := text.rfind("}")
	if start >= 0 and finish > start:
		text = text.substr(start, finish - start + 1)
	var json := JSON.new()
	if json.parse(text) != OK:
		return {}
	var parsed: Variant = json.data
	if not parsed is Dictionary:
		return {}
	var data: Dictionary = parsed
	var raw_action := str(data.get("action", "")).strip_edges().to_upper()
	var raw_priority := str(data.get("target_priority", "")).strip_edges().to_upper()
	if not ALLOWED_ACTIONS.has(raw_action) or not ALLOWED_PRIORITIES.has(raw_priority):
		return {}
	return {
		"action": AIActions.from_string(raw_action),
		"target_priority": TargetPriorities.from_string(raw_priority),
		"chat_callout": sanitize_callout(str(data.get("chat_callout", ""))),
		"raw_action": raw_action,
		"raw_priority": raw_priority,
	}


static func sanitize_callout(text: String) -> String:
	var cleaned := text.replace("\n", " ").replace("\r", " ").strip_edges()
	if cleaned.length() > 120:
		cleaned = cleaned.substr(0, 120)
	return cleaned
