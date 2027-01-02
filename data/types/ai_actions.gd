class_name AIActions
extends RefCounted

enum Action {
	PUSH_TOP = 0,
	PUSH_MID = 1,
	PUSH_BOT = 2,
	FARM_JUNGLE = 3,
	GANK_ENEMY = 4,
	CONTEST_BOSS = 5,
	DEFEND_BASE = 6,
	RECALL_HEAL = 7,
}

const STRING_TO_ACTION: Dictionary = {
	"PUSH_TOP": Action.PUSH_TOP,
	"PUSH_MID": Action.PUSH_MID,
	"PUSH_BOT": Action.PUSH_BOT,
	"FARM_JUNGLE": Action.FARM_JUNGLE,
	"GANK_ENEMY": Action.GANK_ENEMY,
	"CONTEST_BOSS": Action.CONTEST_BOSS,
	"DEFEND_BASE": Action.DEFEND_BASE,
	"RECALL_HEAL": Action.RECALL_HEAL,
}


static func from_string(value: String) -> int:
	return int(STRING_TO_ACTION.get(value.strip_edges().to_upper(), Action.PUSH_MID))


static func to_string_name(action: int) -> String:
	match action:
		Action.PUSH_TOP:
			return "PUSH_TOP"
		Action.PUSH_MID:
			return "PUSH_MID"
		Action.PUSH_BOT:
			return "PUSH_BOT"
		Action.FARM_JUNGLE:
			return "FARM_JUNGLE"
		Action.GANK_ENEMY:
			return "GANK_ENEMY"
		Action.CONTEST_BOSS:
			return "CONTEST_BOSS"
		Action.DEFEND_BASE:
			return "DEFEND_BASE"
		Action.RECALL_HEAL:
			return "RECALL_HEAL"
	return "PUSH_MID"


static func target_lane(action: int) -> int:
	match action:
		Action.PUSH_TOP:
			return LaneTypes.Lane.TOP
		Action.PUSH_BOT:
			return LaneTypes.Lane.BOTTOM
	return LaneTypes.Lane.MID
