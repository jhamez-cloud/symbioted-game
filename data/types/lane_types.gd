class_name LaneTypes
extends RefCounted

enum Lane { TOP = 0, MID = 1, BOTTOM = 2 }


static func all() -> Array[int]:
	return [Lane.TOP, Lane.MID, Lane.BOTTOM]


static func display_name(lane: int) -> String:
	match lane:
		Lane.TOP:
			return "Top (EXP)"
		Lane.MID:
			return "Mid"
		Lane.BOTTOM:
			return "Bottom (Gold)"
	return "Mid"


static func short_name(lane: int) -> String:
	match lane:
		Lane.TOP:
			return "TOP"
		Lane.MID:
			return "MID"
		Lane.BOTTOM:
			return "BOT"
	return "MID"
