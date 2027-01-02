class_name TeamTypes
extends RefCounted

enum Team { BLUE = 0, RED = 1, NEUTRAL = 2 }


static func enemy_of(team: int) -> int:
	match team:
		Team.BLUE:
			return Team.RED
		Team.RED:
			return Team.BLUE
	return Team.NEUTRAL


static func is_hostile(team_a: int, team_b: int) -> bool:
	if team_a == team_b:
		return false
	if team_a == Team.NEUTRAL or team_b == Team.NEUTRAL:
		return true
	return true


static func is_team(team: int) -> bool:
	return team == Team.BLUE or team == Team.RED


static func display_name(team: int) -> String:
	match team:
		Team.BLUE:
			return "Azure Vanguard"
		Team.RED:
			return "Crimson Dominion"
	return "Neutral"


static func color(team: int) -> Color:
	match team:
		Team.BLUE:
			return Color(0.22, 0.64, 1.0)
		Team.RED:
			return Color(1.0, 0.28, 0.35)
	return Color(0.62, 0.56, 0.9)
