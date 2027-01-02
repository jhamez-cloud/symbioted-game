class_name AbilityTypes
extends RefCounted

enum Effect {
	PASSIVE = 0,
	PROJECTILE = 1,
	DASH = 2,
	AREA_BURST = 3,
	HEAL_SHIELD = 4,
	BUFF = 5,
	LINE_SHOT = 6,
	EXECUTE = 7,
}

enum PassiveTrigger { NONE = 0, LIFESTEAL = 1, LOW_HP_SHIELD = 2, SPELL_VAMP = 3, CRIT_CHANCE = 4, MOVE_SPEED_ON_HIT = 5 }


static func display_name(effect: int) -> String:
	match effect:
		Effect.PROJECTILE:
			return "Projectile"
		Effect.DASH:
			return "Dash"
		Effect.AREA_BURST:
			return "Area Burst"
		Effect.HEAL_SHIELD:
			return "Heal / Shield"
		Effect.BUFF:
			return "Buff"
		Effect.LINE_SHOT:
			return "Line Shot"
		Effect.EXECUTE:
			return "Execute"
		Effect.PASSIVE:
			return "Passive"
	return "Ability"
