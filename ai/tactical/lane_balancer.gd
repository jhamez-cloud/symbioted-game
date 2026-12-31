class_name LaneBalancer
extends RefCounted


static func assign_lanes(entries: Array[Dictionary], player_hero: Node3D) -> void:
	for team in [TeamTypes.Team.BLUE, TeamTypes.Team.RED]:
		var team_entries: Array[Dictionary] = []
		for entry: Dictionary in entries:
			if int(entry.get("team", -1)) == team:
				team_entries.append(entry)
		if team_entries.is_empty():
			continue
		var has_player: bool = team == TeamTypes.Team.BLUE and player_hero != null and is_instance_valid(player_hero)
		var total_size := team_entries.size() + (1 if has_player else 0)
		var desired := _desired_distribution(total_size)
		var current: Array[int] = [0, 0, 0]
		if has_player:
			var player_lane := ArenaLayout.nearest_lane_to_position(player_hero.global_position)
			current[player_lane] += 1
		for entry: Dictionary in team_entries:
			current[_entry_lane(entry)] += 1
		for entry: Dictionary in team_entries:
			var hero := entry.get("hero") as HeroUnit
			var tactical := entry.get("tactical") as TacticalBrain
			if hero == null or tactical == null or not hero.is_alive():
				continue
			if tactical.forced_order != &"" or hero.recalling:
				continue
			if _in_combat(hero):
				continue
			var old_lane := tactical.lane
			if current[old_lane] <= desired[old_lane]:
				continue
			var new_lane := _find_underfull_lane(desired, current, entry, old_lane)
			if new_lane < 0:
				continue
			current[old_lane] -= 1
			current[new_lane] += 1
			_apply_lane(entry, new_lane)


static func _desired_distribution(total_size: int) -> Array[int]:
	match total_size:
		1:
			return [0, 1, 0]
		2:
			return [0, 1, 1]
		3:
			return [1, 1, 1]
		4:
			return [2, 1, 1]
		_:
			return [2, 2, 1]


static func _entry_lane(entry: Dictionary) -> int:
	var tactical := entry.get("tactical") as TacticalBrain
	if tactical != null:
		return clampi(tactical.lane, 0, 2)
	var hero := entry.get("hero") as HeroUnit
	if hero != null and hero.slot_config != null:
		return clampi(hero.slot_config.lane, 0, 2)
	return LaneTypes.Lane.MID


static func _find_underfull_lane(desired: Array[int], current: Array[int], entry: Dictionary, old_lane: int) -> int:
	var persona := entry.get("persona") as AIPersonaDefinition
	var hero := entry.get("hero") as HeroUnit
	var preferred := -1
	if persona != null and persona.lane_preference >= 0:
		preferred = persona.lane_preference
	elif hero != null and hero.hero_definition != null:
		preferred = hero.hero_definition.ai_lane_preference
	if preferred >= 0 and preferred != old_lane and current[preferred] < desired[preferred]:
		return preferred
	var best_lane := -1
	var best_deficit := 0
	for lane: int in LaneTypes.all():
		if lane == old_lane:
			continue
		var deficit := desired[lane] - current[lane]
		if deficit > best_deficit:
			best_deficit = deficit
			best_lane = lane
	return best_lane


static func _apply_lane(entry: Dictionary, lane: int) -> void:
	var hero := entry.get("hero") as HeroUnit
	var tactical := entry.get("tactical") as TacticalBrain
	if hero != null and hero.slot_config != null:
		hero.slot_config.lane = lane
	if tactical != null:
		tactical.lane = lane
	entry["lane"] = lane


static func _in_combat(hero: HeroUnit) -> bool:
	if hero == null or hero.combat_service == null:
		return false
	var enemy := hero.combat_service.call("find_nearest_enemy_hero", hero, 8.0, hero.team, false) as Node3D
	return enemy != null
