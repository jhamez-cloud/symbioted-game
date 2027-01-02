class_name ChatCommandParser
extends RefCounted


static func parse(message: String) -> Dictionary:
	var text := message.strip_edges().to_lower()
	if text.is_empty():
		return {}
	if text in ["g", "group", "group up", "come", "help"]:
		return {"order": &"group", "position": Vector3.INF}
	if text in ["v", "retreat", "back", "fall back"]:
		return {"order": &"retreat", "position": Vector3.INF}
	if text in ["defend", "defend base", "base"]:
		return {"order": &"defend_base", "position": ArenaLayout.get_base_position(TeamTypes.Team.BLUE)}
	if text in ["boss", "contest boss", "objective"]:
		return {"order": &"attack", "position": ArenaLayout.get_mid_boss_position()}
	if text in ["push top", "top"]:
		return {"order": &"attack", "position": ArenaLayout.sample_lane(TeamTypes.Team.BLUE, LaneTypes.Lane.TOP, 0.72)}
	if text in ["push mid", "mid"]:
		return {"order": &"attack", "position": ArenaLayout.sample_lane(TeamTypes.Team.BLUE, LaneTypes.Lane.MID, 0.72)}
	if text in ["push bot", "push bottom", "bot", "bottom"]:
		return {"order": &"attack", "position": ArenaLayout.sample_lane(TeamTypes.Team.BLUE, LaneTypes.Lane.BOTTOM, 0.72)}
	if text in ["attack", "push", "engage"]:
		return {"order": &"attack", "position": Vector3.INF}
	if text.begins_with("attack "):
		var lane := _lane_from_text(text)
		return {"order": &"attack", "position": ArenaLayout.sample_lane(TeamTypes.Team.BLUE, lane, 0.72)}
	return {}


static func _lane_from_text(text: String) -> int:
	if text.contains("top"):
		return LaneTypes.Lane.TOP
	if text.contains("bot") or text.contains("bottom"):
		return LaneTypes.Lane.BOTTOM
	return LaneTypes.Lane.MID
