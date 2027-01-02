class_name HeroRoles
extends RefCounted

enum Role { TANK = 0, FIGHTER = 1, ASSASSIN = 2, MAGE = 3, MARKSMAN = 4 }


static func all() -> Array[int]:
	return [Role.TANK, Role.FIGHTER, Role.ASSASSIN, Role.MAGE, Role.MARKSMAN]


static func display_name(role: int) -> String:
	match role:
		Role.TANK:
			return "Tank"
		Role.FIGHTER:
			return "Fighter"
		Role.ASSASSIN:
			return "Assassin"
		Role.MAGE:
			return "Mage"
		Role.MARKSMAN:
			return "Marksman"
	return "Fighter"


static func primary_lane(role: int) -> int:
	match role:
		Role.TANK, Role.FIGHTER:
			return LaneTypes.Lane.TOP
		Role.ASSASSIN, Role.MAGE:
			return LaneTypes.Lane.MID
		Role.MARKSMAN:
			return LaneTypes.Lane.BOTTOM
	return LaneTypes.Lane.MID
