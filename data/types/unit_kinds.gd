class_name UnitKinds
extends RefCounted

enum Kind {
	HERO = 0,
	MELEE_MINION = 1,
	RANGED_MINION = 2,
	SUPER_MINION = 3,
	TURRET = 4,
	CORE = 5,
	JUNGLE = 6,
	BOSS = 7,
	SIEGE_BOSS = 8,
}


static func is_minion(kind: int) -> bool:
	return kind == Kind.MELEE_MINION or kind == Kind.RANGED_MINION or kind == Kind.SUPER_MINION


static func is_structure(kind: int) -> bool:
	return kind == Kind.TURRET or kind == Kind.CORE


static func is_neutral(kind: int) -> bool:
	return kind == Kind.JUNGLE or kind == Kind.BOSS or kind == Kind.SIEGE_BOSS
