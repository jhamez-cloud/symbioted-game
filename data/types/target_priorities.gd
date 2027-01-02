class_name TargetPriorities
extends RefCounted

enum Priority { MINIONS = 0, TOWER = 1, LOWEST_HP_HERO = 2, BOSS = 3 }

const STRING_TO_PRIORITY: Dictionary = {
	"MINIONS": Priority.MINIONS,
	"TOWER": Priority.TOWER,
	"LOWEST_HP_HERO": Priority.LOWEST_HP_HERO,
	"BOSS": Priority.BOSS,
}


static func from_string(value: String) -> int:
	return int(STRING_TO_PRIORITY.get(value.strip_edges().to_upper(), Priority.MINIONS))


static func to_string_name(priority: int) -> String:
	match priority:
		Priority.MINIONS:
			return "MINIONS"
		Priority.TOWER:
			return "TOWER"
		Priority.LOWEST_HP_HERO:
			return "LOWEST_HP_HERO"
		Priority.BOSS:
			return "BOSS"
	return "MINIONS"
