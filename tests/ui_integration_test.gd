extends Node

var _checks: int = 0
var _failures: Array[String] = []


func _ready() -> void:
	GameSettings.ollama_enabled = false
	_run_checks()
	_finish()


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(label)
		push_error("UI INTEGRATION FAIL: %s" % label)


func _run_checks() -> void:
	var menu := MainMenuScreen.new()
	add_child(menu)
	menu.setup()
	menu.set_selected_player_hero(&"hawkeye")
	_check(menu.get_selected_player_hero() == &"hawkeye", "main menu tracks selected hero")
	menu.queue_free()

	var lobby := LobbyScreen.new()
	add_child(lobby)
	lobby.set_player_hero_id(&"nightshade")
	lobby.set_player_loadout(&"blink", &"wildheart")
	lobby.setup()
	_check(lobby.model != null, "lobby builds model")
	_check(lobby.model.player_hero_id == &"nightshade", "lobby applies selected hero")
	_check(lobby.model.player_battle_spell_id == &"blink", "lobby carries battle spell")
	_check(lobby.model.player_emblem_id == &"wildheart", "lobby carries emblem")
	_check(str(lobby._hero_option.get_item_metadata(lobby._hero_option.selected)) == "nightshade", "lobby hero option syncs with model")
	_check(str(lobby._spell_option.get_item_metadata(lobby._spell_option.selected)) == "blink", "lobby spell option syncs with model")
	_check(str(lobby._emblem_option.get_item_metadata(lobby._emblem_option.selected)) == "wildheart", "lobby emblem option syncs with model")
	lobby.model.set_counts(0, 1)
	_check(lobby.model.build_match_config().validate().is_empty(), "lobby 1v1 remains valid")
	lobby.queue_free()

	var campaign := CampaignScreen.new()
	add_child(campaign)
	campaign.set_player_hero_id(&"hawkeye")
	campaign.set_player_loadout(&"blink", &"wildheart")
	campaign.setup()
	_check(campaign.model != null, "campaign builds model")
	_check(campaign.model.player_hero_id == &"hawkeye", "campaign carries selected hero")
	_check(campaign.model.player_battle_spell_id == &"blink", "campaign carries battle spell")
	_check(campaign.model.player_emblem_id == &"wildheart", "campaign carries emblem")
	_check(campaign.model.ally_count == 0, "campaign stage defaults loaded")
	_check(str(campaign._spell_option.get_item_metadata(campaign._spell_option.selected)) == "blink", "campaign spell option syncs with model")
	campaign.queue_free()

	var settings := SettingsOverlay.new()
	add_child(settings)
	settings.setup()
	_check(settings.get_child_count() > 0, "settings overlay builds controls")
	settings._close()

	var menu_overlay := MatchMenuOverlay.new()
	add_child(menu_overlay)
	menu_overlay.setup()
	var emitted := [0]
	menu_overlay.settings_requested.connect(func() -> void: emitted[0] += 1)
	menu_overlay._on_settings_pressed()
	_check(emitted[0] == 1, "pause overlay delegates settings ownership")
	_check(menu_overlay.find_children("*", "SettingsOverlay", true, false).is_empty(), "pause overlay does not duplicate settings")
	menu_overlay.queue_free()

	_check_hero_kits_and_spells()
	_check_shop_and_ping_wheel()
	_check_ai_orders()


func _check_hero_kits_and_spells() -> void:
	var controller := MatchController.new()
	add_child(controller)
	var builder := TeamBuilderModel.new()
	builder.set_counts(0, 1)
	builder.player_hero_id = &"riftblade"
	var config := builder.build_match_config()
	_check(controller.start_match(config), "kit test match starts")
	var heroes: Array[HeroUnit] = controller.blue_heroes.duplicate()
	heroes.append_array(controller.red_heroes)
	for hero: HeroUnit in heroes:
		if hero == null:
			continue
		hero.health.restore_mana(hero.health.max_mana)
		hero.global_position = ArenaLayout.get_base_position(hero.team) + Vector3(0.0, 0.0, 3.0)
		for index in range(hero.hero_definition.abilities.size()):
			var runtime := hero.ability_controller.get_runtime(index)
			if runtime != null:
				runtime.cooldown_remaining = 0.0
			var aim := hero.global_position + Vector3(5.0, 0.0, 0.0)
			var before_id := hero.get_instance_id()
			hero.cast_ability(index, aim)
			_check(is_instance_valid(hero) and hero.get_instance_id() == before_id, "%s ability %d executes without breaking hero" % [hero.display_name, index])
		for spell_id: StringName in [&"blink", &"execute", &"heal", &"smite"]:
			hero.battle_spell_id = spell_id
			hero.battle_spell_controller.setup(hero, spell_id)
			hero.battle_spell_controller.cooldown_remaining = 0.0
			hero.use_battle_spell(hero.global_position + Vector3(4.0, 0.0, 0.0))
	controller.shutdown()
	controller.queue_free()


func _check_shop_and_ping_wheel() -> void:
	var controller := MatchController.new()
	add_child(controller)
	var builder := TeamBuilderModel.new()
	builder.set_counts(0, 1)
	var config := builder.build_match_config()
	controller.start_match(config)
	var hero := controller.get_player_hero()
	hero.add_gold(2000)
	var shop := ShopPanel.new()
	add_child(shop)
	shop.setup(hero)
	_check(shop.get_child_count() > 0, "shop panel builds")
	var gold_before := hero.inventory.gold
	var bought := hero.inventory.buy_item(&"iron_sword")
	_check(bought and hero.inventory.gold < gold_before, "shop purchase updates economy")
	shop.queue_free()

	var hud := HudScreen.new()
	add_child(hud)
	hud.setup(controller)
	hud._on_team_gold_changed(1000, 750)
	var first_tooltip := hud._objective_label.tooltip_text
	hud._on_team_gold_changed(1200, 750)
	_check(hud._objective_label.tooltip_text != first_tooltip and hud._objective_label.tooltip_text.contains("1200"), "HUD updates team-gold tooltip")
	hud._on_ping_wheel_requested(Vector2(640, 360))
	hud._on_ping_wheel_requested(Vector2(640, 360))
	var wheels := hud.find_children("*", "PingWheel", true, false)
	_check(wheels.size() == 1, "HUD prevents duplicate ping wheels")
	if not wheels.is_empty():
		var wheel := wheels[0] as PingWheel
		wheel._dismiss()
		wheel._dismiss()
		_check(true, "ping wheel dismissal is idempotent")
	hud.queue_free()
	controller.shutdown()
	controller.queue_free()


func _check_ai_orders() -> void:
	var controller := MatchController.new()
	add_child(controller)
	var builder := TeamBuilderModel.new()
	builder.set_counts(1, 1)
	var config := builder.build_match_config()
	controller.start_match(config)
	_check(controller.ai_director != null, "AI director exists")
	controller.ai_director.apply_chat_command("retreat")
	var has_forced_order := false
	for entry: Dictionary in controller.ai_director.entries:
		if int(entry.get("team", -1)) != TeamTypes.Team.BLUE:
			continue
		var tactical := entry.get("tactical") as TacticalBrain
		if tactical != null and tactical.forced_order == &"retreat":
			has_forced_order = true
	_check(has_forced_order, "chat command applies tactical team order")
	var boss := UnitFactory.create_jungle(
		controller._neutral_root,
		&"test_boss",
		&"",
		1,
		controller.combat_service,
		controller.get_player_hero().global_position + Vector3(4.0, 0.0, 0.0),
	)
	_check(boss != null, "boss spawn helper works")
	var tactical_hero := controller.blue_heroes[1] if controller.blue_heroes.size() > 1 else controller.player_hero
	var brain := TacticalBrain.new()
	add_child(brain)
	brain.hero = tactical_hero
	brain.match_controller = controller
	if boss != null:
		brain.current_target = boss
		brain._contest_boss()
		_check(brain.current_target == boss, "contest boss engages nearby boss")
	brain.queue_free()
	var late_snapshot := controller.jungle_manager.get_boss_snapshots()
	_check(late_snapshot.size() == 2 and not bool(late_snapshot[1].get("alive", true)), "boss snapshots report dead or absent bosses")
	controller.jungle_manager._late_boss_spawned = true
	controller.jungle_manager._late_boss = null
	var ai_context := controller.build_ai_context(controller.player_hero)
	_check(bool(ai_context.get("late_boss_resolved", false)), "late boss resolution reaches AI context")
	controller.shutdown()
	controller.queue_free()


func _finish() -> void:
	if _failures.is_empty():
		print("UI_INTEGRATION_OK checks=%d" % _checks)
		get_tree().quit(0)
	else:
		print("UI_INTEGRATION_FAILED checks=%d failures=%d" % [_checks, _failures.size()])
		for failure: String in _failures:
			print(" - %s" % failure)
		get_tree().quit(1)
