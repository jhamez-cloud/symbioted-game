extends Node

var _failures: Array[String] = []
var _checks: int = 0
var _match: MatchController = null
var _elapsed: float = 0.0
var _stage: int = 0
var _main: Node = null


func _ready() -> void:
	GameSettings.ollama_enabled = false
	_main = get_tree().root.get_node_or_null("Main") if get_tree().root.has_node("Main") else null
	_run_static_checks()
	_start_live_match()


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		push_error("SMOKE FAIL: %s" % label)


func _run_static_checks() -> void:
	_check(HeroCatalog.all().size() == 10, "hero catalog has 10 heroes")
	for role: int in HeroRoles.all():
		_check(HeroCatalog.get_by_role(role).size() == 2, "role %s has 2 heroes" % HeroRoles.display_name(role))
	for hero: HeroDefinition in HeroCatalog.all():
		_check(hero.passive != null, "%s has passive" % hero.id)
		_check(hero.abilities.size() == 3, "%s has 3 active skills" % hero.id)
		var ultimates := 0
		for ability: AbilityDefinition in hero.abilities:
			if ability.is_ultimate:
				ultimates += 1
		_check(ultimates == 1, "%s has 1 ultimate" % hero.id)
	_check(ItemCatalog.all().size() >= 25, "item catalog populated")
	for category: int in ItemCategories.all():
		_check(not ItemCatalog.get_by_category(category).is_empty(), "item category %s populated" % ItemCategories.display_name(category))
	_check(BattleSpellCatalog.all().size() == 4, "4 battle spells")
	_check(EmblemCatalog.all().size() >= 6, "emblem pages")
	_check(AIPersonaCatalog.all().size() >= 5, "AI personas")
	_check(CampaignCatalog.stage_count() == 12, "12 campaign stages")
	for index in range(12):
		var stage := CampaignCatalog.get_stage(index)
		_check(stage != null and stage.ally_count >= 0 and stage.ally_count <= 4, "stage %d ally count valid" % index)
		_check(stage != null and stage.enemy_count >= 1 and stage.enemy_count <= 5, "stage %d enemy count valid" % index)
	var inventory := InventoryModel.new()
	inventory.setup(2000)
	_check(inventory.buy_item(&"iron_sword"), "can buy tier-1 item")
	_check(not inventory.buy_item(&"iron_sword"), "duplicate item purchase is rejected")
	inventory.add_gold(700)
	var plan := inventory.get_craft_plan(&"steel_blade")
	_check(bool(plan.get("uses_components", false)), "craft plan detects component")
	_check(int(plan.get("cost", 9999)) == 550, "craft plan discounts owned component")
	_check(inventory.buy_item(&"steel_blade"), "can craft upgrade")
	_check(inventory.slots.has(&"steel_blade"), "crafted item occupies slot")
	_check(not inventory.slots.has(&"iron_sword"), "component consumed")
	var builder := TeamBuilderModel.new()
	builder.set_counts(4, 5)
	var config := builder.build_match_config()
	_check(config.validate().is_empty(), "5v5 lobby config validates")
	builder.set_counts(0, 1)
	config = builder.build_match_config()
	_check(config.validate().is_empty(), "1v1 lobby config validates")
	var invalid_spell := config.clone()
	invalid_spell.player_battle_spell_id = &"invalid_spell"
	_check(not invalid_spell.validate().is_empty(), "invalid battle spell is rejected")
	var invalid_emblem := config.clone()
	invalid_emblem.player_emblem_id = &"invalid_emblem"
	_check(not invalid_emblem.validate().is_empty(), "invalid emblem is rejected")
	var invalid_slot := config.clone()
	invalid_slot.enemy_slots[0].persona_id = &"invalid_persona"
	invalid_slot.enemy_slots[0].lane = 9
	invalid_slot.enemy_slots[0].difficulty = 7
	_check(invalid_slot.validate().size() >= 3, "invalid lane, persona, and difficulty are rejected")
	var invalid_campaign := config.clone()
	invalid_campaign.mode = MatchConfig.Mode.CAMPAIGN
	invalid_campaign.campaign_stage_index = 99
	_check(not invalid_campaign.validate().is_empty(), "invalid campaign stage is rejected")
	var resolved_boss_state := {
		"hp_pct": 90,
		"lane": "MID",
		"ally_towers": [3, 3, 3],
		"enemy_towers": [3, 3, 3],
		"late_boss_alive": false,
		"late_boss_in": 0,
		"late_boss_resolved": true,
	}
	var resolved_decision := HeuristicPlanner.decide(resolved_boss_state, AIPersonaCatalog.get_by_id(&"hunter"))
	_check(int(resolved_decision.get("action", AIActions.Action.CONTEST_BOSS)) != AIActions.Action.CONTEST_BOSS, "resolved late boss is not contested")
	var parsed := PromptBuilder.parse_decision("{\"action\":\"PUSH_BOT\",\"target_priority\":\"TOWER\",\"chat_callout\":\"Push bot now\"}")
	_check(not parsed.is_empty() and int(parsed.get("action", -1)) == AIActions.Action.PUSH_BOT, "Ollama JSON parser")
	var bad := PromptBuilder.parse_decision("not json")
	_check(bad.is_empty(), "invalid Ollama output rejected")


func _start_live_match() -> void:
	var builder := TeamBuilderModel.new()
	builder.set_counts(2, 2)
	builder.player_hero_id = &"riftblade"
	var config := builder.build_match_config()
	config.player_battle_spell_id = &"smite"
	_match = MatchController.new()
	add_child(_match)
	_match.match_ended.connect(_on_match_ended)
	_check(_match.start_match(config), "match starts")
	_check(_match.get_player_hero() != null, "player hero spawned")
	_check(_match.blue_heroes.size() == 3, "blue team spawned 3 heroes")
	_check(_match.red_heroes.size() == 2, "red team spawned 2 heroes")
	_check(_match.structure_manager.get_structure(TeamTypes.Team.BLUE, LaneTypes.Lane.MID, ArenaLayout.TURRET_TIER_OUTER).is_active(), "outer turret active")
	_check(not _match.structure_manager.get_structure(TeamTypes.Team.BLUE, LaneTypes.Lane.MID, ArenaLayout.TURRET_TIER_INNER).is_active(), "inner turret protected")
	_check(not _match.structure_manager.get_core(TeamTypes.Team.BLUE).is_active(), "core protected by base turret")
	var player := _match.get_player_hero()
	var strategic := StrategicBrain.new()
	add_child(strategic)
	strategic.setup(player, _match, AIPersonaCatalog.get_by_id(&"balanced"), 0, null)
	GameSettings.set_ai_poll_range(3.0, 6.0)
	_check(is_equal_approx(strategic.poll_interval, 6.0), "strategic poll interval uses configured range and difficulty")
	GameSettings.set_ai_poll_range(2.5, 4.0)
	strategic.queue_free()
	player.add_experience(5000.0)
	_check(player.level > 1 and player.level <= 15, "progression levels up and caps at 15")
	player.add_gold(5000)
	_check(player.inventory.buy_item(&"iron_sword"), "inventory purchase works on hero")
	player.status.add_buff(&"blue_buff", 30.0, {"cooldown_reduction": 0.15, "mana_regen": 6.0})
	_check(player.stats.cooldown_reduction >= 0.15, "jungle buff recalculates stats")
	var nearest_neutral: Node3D = _match.combat_service.call("find_nearest_neutral", player.global_position, 200.0) as Node3D
	_check(nearest_neutral != null, "jungle camp exists for smite")
	if nearest_neutral != null:
		var smite_before: float = (nearest_neutral.get("health") as HealthComponent).current_health
		player.global_position = nearest_neutral.global_position + Vector3(2.0, 0.0, 0.0)
		_check(player.use_battle_spell(nearest_neutral.global_position), "Monster Smite casts on neutral")
		_check((nearest_neutral.get("health") as HealthComponent).current_health < smite_before, "Smite damages neutral monster")
	_match.issue_team_order(&"group", _match.player_hero.global_position, null)
	_match.issue_ping(&"attack", _match.player_hero.global_position)
	_match.issue_chat_command("retreat")
	_match.quick_buy_for_player()
	_match.get_player_hero().cast_ability(0, _match.player_hero.global_position + Vector3(4, 0, 0))
	_match.player_hero.start_recall()
	_stage = 0


func _on_match_ended(_winner: int, _reason: StringName, _summary: Dictionary) -> void:
	pass


func _physics_process(delta: float) -> void:
	if _match == null:
		return
	_elapsed += delta
	if _elapsed > 8.0 and _stage == 0:
		_stage = 1
		_check(_match.blue_heroes.size() >= 3, "heroes persist during early simulation")
		_check(_match.get_score().has("blue_kills"), "score snapshot available")
		_check(_match.get_boss_status().has("mid_spawn_in"), "boss status available")
		# Force objective / core progression checks.
		var blue_outer := _match.structure_manager.get_structure(TeamTypes.Team.BLUE, LaneTypes.Lane.TOP, ArenaLayout.TURRET_TIER_OUTER)
		_check(blue_outer != null and blue_outer.is_alive(), "outer turret alive after warmup")
		if _match.blue_heroes[0] != null:
			_check(_match.blue_heroes[0].is_alive(), "player alive or respawning")
		var outer := _match.structure_manager.get_structure(TeamTypes.Team.BLUE, LaneTypes.Lane.MID, ArenaLayout.TURRET_TIER_OUTER)
		var data := DamageData.create(_match.red_heroes[0], TeamTypes.Team.RED, 99999.0, DamageData.DamageType.TRUE)
		_match.combat_service.call("deal_damage", _match.red_heroes[0], outer, data)
		var inner := _match.structure_manager.get_structure(TeamTypes.Team.BLUE, LaneTypes.Lane.MID, ArenaLayout.TURRET_TIER_INNER)
		_check(inner != null and inner.is_active(), "inner turret activates after outer falls")
		var base_turret := _match.structure_manager.get_structure(TeamTypes.Team.BLUE, LaneTypes.Lane.MID, ArenaLayout.TURRET_TIER_BASE)
		var data2 := DamageData.create(_match.red_heroes[0], TeamTypes.Team.RED, 99999.0, DamageData.DamageType.TRUE)
		_match.combat_service.call("deal_damage", _match.red_heroes[0], inner, data2)
		_check(base_turret != null and base_turret.is_active(), "base turret activates after inner falls")
		var data3 := DamageData.create(_match.red_heroes[0], TeamTypes.Team.RED, 99999.0, DamageData.DamageType.TRUE)
		_match.combat_service.call("deal_damage", _match.red_heroes[0], base_turret, data3)
		_check(_match.lane_manager.super_unlocked[TeamTypes.Team.RED][LaneTypes.Lane.MID], "base turret unlocks super minions")
		var core := _match.structure_manager.get_core(TeamTypes.Team.BLUE)
		_check(core != null and core.is_active(), "core activates after base turret falls")
	if _elapsed > 12.0 and _stage == 1:
		_stage = 2
		var core := _match.structure_manager.get_core(TeamTypes.Team.BLUE)
		var core_data := DamageData.create(_match.red_heroes[0], TeamTypes.Team.RED, 99999.0, DamageData.DamageType.TRUE)
		_match.combat_service.call("deal_damage", _match.red_heroes[0], core, core_data)
		_check(not _match.running, "core destruction ends match")
		_check(_match.winner_team == TeamTypes.Team.RED, "red wins when blue core falls")
		_match.shutdown()
		_match.queue_free()
		_match = null
		_finish()


func _finish() -> void:
	if _failures.is_empty():
		print("SMOKE_TEST_OK checks=%d" % _checks)
		get_tree().quit(0)
	else:
		print("SMOKE_TEST_FAILED checks=%d failures=%d" % [_checks, _failures.size()])
		for failure: String in _failures:
			print(" - %s" % failure)
		get_tree().quit(1)
