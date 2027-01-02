class_name ControlModes
extends RefCounted

enum Mode { CLASSIC_MOBA = 0, WASD_ACTION = 1 }


static func display_name(mode: int) -> String:
	return "WASD Action" if mode == Mode.WASD_ACTION else "Classic PC MOBA"
