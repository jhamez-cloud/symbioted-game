class_name CombatMath
extends RefCounted


static func mitigate(raw_damage: float, damage_type: int, armor: float, magic_resist: float, damage_reduction: float = 0.0) -> float:
	var raw := maxf(0.0, raw_damage)
	if damage_type == DamageData.DamageType.TRUE:
		return raw
	var defense := maxf(0.0, armor if damage_type == DamageData.DamageType.PHYSICAL else magic_resist)
	var mitigated := raw * (100.0 / (100.0 + defense))
	var reduction := clampf(damage_reduction, 0.0, 0.75)
	return maxf(1.0, mitigated * (1.0 - reduction))
