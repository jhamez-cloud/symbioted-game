class_name EconomyManager
extends Node

signal score_changed(blue_kills: int, red_kills: int)
signal team_gold_changed(blue_gold: int, red_gold: int)
signal reward_granted(hero: HeroUnit, gold: int, experience: float, source: StringName)
signal team_reward_granted(team: int, gold: int, experience: float, source: StringName)
signal boss_reward(kind: int, team: int, lane: int)

const ASSIST_WINDOW_MSEC := 10000
const SHARED_EXP_RADIUS := 10.0
const SHARED_EXP_RATIO := 0.35
const ASSIST_GOLD := 65
const ASSIST_EXP := 55.0

var match_controller: Node = null
var combat_service: Node = null
var lane_manager: Node = null
var structure_manager: Node = null
var jungle_manager: Node = null
var _heroes_by_team: Dictionary = {
	TeamTypes.Team.BLUE: [],
	TeamTypes.Team.RED: [],
}
var _all_heroes: Array[HeroUnit] = []
var _kills: Array[int] = [0, 0]
var _deaths: Array[int] = [0, 0]
var _team_gold_earned: Array[int] = [0, 0]
var _hero_stats: Dictionary = {}
var _damage_history: Dictionary = {}


func setup(
	controller: Node,
	service: Node,
	lanes: Node,
	structures: Node,
	jungle: Node,
) -> void:
	match_controller = controller
	combat_service = service
	lane_manager = lanes
	structure_manager = structures
	jungle_manager = jungle
	_kills = [0, 0]
	_deaths = [0, 0]
	_team_gold_earned = [0, 0]
	_hero_stats.clear()
	_damage_history.clear()
	if not combat_service.damage_applied.is_connected(_on_damage_applied):
		combat_service.damage_applied.connect(_on_damage_applied)
	if not combat_service.unit_killed.is_connected(_on_unit_killed):
		combat_service.unit_killed.connect(_on_unit_killed)


func set_heroes(blue_heroes: Array[HeroUnit], red_heroes: Array[HeroUnit]) -> void:
	_heroes_by_team[TeamTypes.Team.BLUE] = blue_heroes.duplicate()
	_heroes_by_team[TeamTypes.Team.RED] = red_heroes.duplicate()
	_all_heroes.clear()
	_all_heroes.append_array(blue_heroes)
	_all_heroes.append_array(red_heroes)
	for hero: HeroUnit in _all_heroes:
		_ensure_hero_stats(hero)


func get_team_gold(team: int) -> int:
	if team < 0 or team > 1:
		return 0
	return _team_gold_earned[team]


func get_score() -> Dictionary:
	return {
		"blue_kills": _kills[TeamTypes.Team.BLUE],
		"red_kills": _kills[TeamTypes.Team.RED],
		"blue_deaths": _deaths[TeamTypes.Team.BLUE],
		"red_deaths": _deaths[TeamTypes.Team.RED],
		"blue_gold": _team_gold_earned[TeamTypes.Team.BLUE],
		"red_gold": _team_gold_earned[TeamTypes.Team.RED],
	}


func get_hero_stats(hero: HeroUnit) -> Dictionary:
	if hero == null or not is_instance_valid(hero):
		return {}
	return (_ensure_hero_stats(hero) as Dictionary).duplicate()


func _on_damage_applied(source: Node, target: Node, data: DamageData) -> void:
	if source == null or target == null or data == null or not is_instance_valid(source) or not is_instance_valid(target):
		return
	var source_hero := source as HeroUnit
	if source_hero != null and is_instance_valid(source_hero):
		var source_stats := _ensure_hero_stats(source_hero)
		source_stats["damage"] = float(source_stats.get("damage", 0.0)) + data.amount
	var target_hero := target as HeroUnit
	if source_hero == null or target_hero == null:
		return
	var now := Time.get_ticks_msec()
	var victim_id := target_hero.get_instance_id()
	var history: Dictionary = _damage_history.get(victim_id, {})
	for attacker_id: Variant in history.keys():
		if now - int(history[attacker_id]) > ASSIST_WINDOW_MSEC:
			history.erase(attacker_id)
	history[source_hero.get_instance_id()] = now
	_damage_history[victim_id] = history


func _on_unit_killed(victim: Node, killer: Node, _data: DamageData) -> void:
	if victim == null or not is_instance_valid(victim):
		return
	var kind := int(victim.get("unit_kind"))
	var killer_hero := killer as HeroUnit
	if killer_hero != null and not is_instance_valid(killer_hero):
		killer_hero = null
	match kind:
		UnitKinds.Kind.HERO:
			_handle_hero_kill(victim as HeroUnit, killer_hero)
		UnitKinds.Kind.MELEE_MINION, UnitKinds.Kind.RANGED_MINION, UnitKinds.Kind.SUPER_MINION, UnitKinds.Kind.SIEGE_BOSS:
			_handle_minion_kill(victim as Node3D, killer_hero)
		UnitKinds.Kind.JUNGLE, UnitKinds.Kind.BOSS:
			_handle_neutral_kill(victim as Node3D, killer_hero)
		UnitKinds.Kind.TURRET, UnitKinds.Kind.CORE:
			_handle_structure_kill(victim as Node3D)
	_emit_economy_changed()


func _handle_hero_kill(victim: HeroUnit, killer_hero: HeroUnit) -> void:
	if victim == null:
		return
	var victim_team := victim.team
	var enemy_team := TeamTypes.enemy_of(victim_team)
	_kills[enemy_team] += 1
	_deaths[victim_team] += 1
	var victim_stats := _ensure_hero_stats(victim)
	victim_stats["deaths"] = int(victim_stats.get("deaths", 0)) + 1
	var victim_level := victim.get_level()
	var base_gold := 180 + victim_level * 22
	var base_exp := 110.0 + float(victim_level) * 18.0
	var multiplier := _comeback_multiplier(enemy_team)
	var killer_id := -1
	if killer_hero != null and killer_hero.team == enemy_team:
		killer_id = killer_hero.get_instance_id()
		var killer_stats := _ensure_hero_stats(killer_hero)
		killer_stats["kills"] = int(killer_stats.get("kills", 0)) + 1
		_grant_hero(killer_hero, roundi(float(base_gold) * multiplier), base_exp * multiplier, &"hero_kill")
	var now := Time.get_ticks_msec()
	var history: Dictionary = _damage_history.get(victim.get_instance_id(), {})
	if killer_hero == null:
		var latest_time := -1
		for attacker_id: Variant in history.keys():
			if now - int(history[attacker_id]) > ASSIST_WINDOW_MSEC:
				continue
			var candidate := _find_hero_by_instance_id(int(attacker_id))
			if candidate == null or candidate.team != enemy_team or not is_instance_valid(candidate):
				continue
			if int(history[attacker_id]) > latest_time:
				latest_time = int(history[attacker_id])
				killer_hero = candidate
	if killer_hero != null and killer_id < 0:
		killer_id = killer_hero.get_instance_id()
		var credited_stats := _ensure_hero_stats(killer_hero)
		credited_stats["kills"] = int(credited_stats.get("kills", 0)) + 1
		_grant_hero(killer_hero, roundi(float(base_gold) * multiplier), base_exp * multiplier, &"hero_kill")
	for attacker_id: Variant in history.keys():
		if int(attacker_id) == killer_id or now - int(history[attacker_id]) > ASSIST_WINDOW_MSEC:
			continue
		var assistant := _find_hero_by_instance_id(int(attacker_id))
		if assistant == null or assistant.team != enemy_team or not is_instance_valid(assistant):
			continue
		var assist_stats := _ensure_hero_stats(assistant)
		assist_stats["assists"] = int(assist_stats.get("assists", 0)) + 1
		_grant_hero(assistant, ASSIST_GOLD, ASSIST_EXP, &"assist")
	_damage_history.erase(victim.get_instance_id())


func _handle_minion_kill(victim: Node3D, killer_hero: HeroUnit) -> void:
	if victim == null or killer_hero == null:
		return
	var team := killer_hero.team
	var multiplier := 1.0
	if lane_manager != null and lane_manager.has_method("get_reward_multiplier"):
		multiplier = float(lane_manager.call("get_reward_multiplier", team))
	var base_gold := int(victim.get("gold_reward")) if victim.get("gold_reward") != null else 0
	var base_exp := float(victim.get("exp_reward")) if victim.get("exp_reward") != null else 0.0
	_grant_hero(killer_hero, roundi(float(base_gold) * multiplier), base_exp * multiplier, &"last_hit")
	if base_exp <= 0.0 or combat_service == null:
		return
	var nearby: Array[Node3D] = combat_service.call("find_allies_in_radius", victim.global_position, team, SHARED_EXP_RADIUS, true) as Array[Node3D]
	for ally_node: Node3D in nearby:
		var ally := ally_node as HeroUnit
		if ally == null or ally == killer_hero or not is_instance_valid(ally):
			continue
		_grant_hero(ally, 0, base_exp * multiplier * SHARED_EXP_RATIO, &"shared_exp")


func _handle_neutral_kill(victim: Node3D, killer_hero: HeroUnit) -> void:
	if victim == null or killer_hero == null:
		return
	var team := killer_hero.team
	var enemy_team := TeamTypes.enemy_of(team)
	var boss_kind := int(victim.get("boss_kind")) if victim.get("boss_kind") != null else 0
	if boss_kind == 1:
		_grant_team(team, 170, 180.0, &"mid_boss")
		for hero: HeroUnit in _team_heroes(team):
			if is_instance_valid(hero) and hero.health != null:
				hero.health.add_shield(hero.health.max_health * 0.25, 12.0)
		boss_reward.emit(1, team, LaneTypes.Lane.MID)
		return
	if boss_kind == 2:
		_grant_team(team, 240, 240.0, &"late_boss")
		var lane := LaneTypes.Lane.MID
		if structure_manager != null and structure_manager.has_method("get_weakest_lane"):
			lane = int(structure_manager.call("get_weakest_lane", enemy_team))
		if lane_manager != null and lane_manager.has_method("spawn_siege_boss"):
			lane_manager.call("spawn_siege_boss", team, lane)
		boss_reward.emit(2, team, lane)
		return
	var buff_id := StringName(str(victim.get("buff_id")))
	var gold := 110 if buff_id != &"" else 80
	_grant_hero(killer_hero, gold, 85.0, &"jungle")
	var status := killer_hero.get("status") as StatusComponent
	if status == null:
		return
	match buff_id:
		&"cooldown_mana":
			status.add_buff(&"blue_buff", 45.0, {"cooldown_reduction": 0.15, "mana_regen": 6.0})
		&"slow_burn":
			status.add_buff(&"red_buff", 45.0, {"attack_damage": 20.0, "move_speed": 0.3})


func _handle_structure_kill(victim: Node3D) -> void:
	if victim == null:
		return
	var kind := int(victim.get("unit_kind"))
	if kind == UnitKinds.Kind.CORE:
		return
	var team := int(victim.get("team"))
	var enemy_team := TeamTypes.enemy_of(team)
	var tier := int(victim.get("tier")) if victim.get("tier") != null else ArenaLayout.TURRET_TIER_OUTER
	var gold := 150
	var exp := 70.0
	match tier:
		ArenaLayout.TURRET_TIER_BASE:
			gold = 260
			exp = 95.0
		ArenaLayout.TURRET_TIER_INNER:
			gold = 200
			exp = 82.0
	_grant_team(enemy_team, gold, exp, &"structure")


func _grant_hero(hero: HeroUnit, base_gold: int, experience: float, source: StringName) -> void:
	if hero == null or not is_instance_valid(hero):
		return
	var actual_gold := 0
	if base_gold > 0:
		var rate := 1.0 + hero.stats.gold_rate
		actual_gold = roundi(float(base_gold) * rate)
		hero.add_gold(actual_gold, false)
		_team_gold_earned[hero.team] += actual_gold
	if experience > 0.0:
		hero.add_experience(experience)
	var stats := _ensure_hero_stats(hero)
	stats["gold"] = int(stats.get("gold", 0)) + actual_gold
	stats["experience"] = float(stats.get("experience", 0.0)) + experience
	reward_granted.emit(hero, actual_gold, experience, source)


func _grant_team(team: int, gold: int, experience: float, source: StringName) -> void:
	for hero: HeroUnit in _team_heroes(team):
		if is_instance_valid(hero):
			_grant_hero(hero, gold, experience, source)
	team_reward_granted.emit(team, gold, experience, source)


func _team_heroes(team: int) -> Array[HeroUnit]:
	var result: Array[HeroUnit] = []
	var source: Variant = _heroes_by_team.get(team, [])
	if source is Array:
		for hero: Variant in source:
			if hero is HeroUnit:
				result.append(hero as HeroUnit)
	return result


func _ensure_hero_stats(hero: HeroUnit) -> Dictionary:
	if hero == null:
		return {}
	var id := hero.get_instance_id()
	if not _hero_stats.has(id):
		_hero_stats[id] = {
			"hero_id": String(hero.hero_definition.id) if hero.hero_definition != null else "",
			"kills": 0,
			"deaths": 0,
			"assists": 0,
			"gold": 0,
			"experience": 0.0,
			"damage": 0.0,
		}
	return _hero_stats[id]


func _find_hero_by_instance_id(instance_id: int) -> HeroUnit:
	for hero: HeroUnit in _all_heroes:
		if is_instance_valid(hero) and hero.get_instance_id() == instance_id:
			return hero
	return null


func _comeback_multiplier(team: int) -> float:
	var enemy_team := TeamTypes.enemy_of(team)
	var deficit := _team_gold_earned[enemy_team] - _team_gold_earned[team]
	if deficit <= 0:
		return 1.0
	return 1.0 + clampf(float(deficit) / 6000.0, 0.0, 0.35)


func _emit_economy_changed() -> void:
	score_changed.emit(_kills[TeamTypes.Team.BLUE], _kills[TeamTypes.Team.RED])
	team_gold_changed.emit(_team_gold_earned[TeamTypes.Team.BLUE], _team_gold_earned[TeamTypes.Team.RED])
