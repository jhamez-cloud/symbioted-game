extends Node

var _ui_layer: CanvasLayer = null
var _screen_root: Control = null
var _current_screen: Control = null
var _match_controller: MatchController = null
var _hud: HudScreen = null
var _shop_panel: ShopPanel = null
var _pause_overlay: MatchMenuOverlay = null
var _result_overlay: MatchResultOverlay = null
var _settings_overlay: SettingsOverlay = null
var _current_config: MatchConfig = null
var _player_hero_id: StringName = &"riftblade"
var _player_battle_spell_id: StringName = &"heal"
var _player_emblem_id: StringName = &"conquest"
var _return_to_campaign: bool = false


func _ready() -> void:
	_build_ui_layer()
	show_main_menu()


func _build_ui_layer() -> void:
	_ui_layer = CanvasLayer.new()
	_ui_layer.name = "UiLayer"
	_ui_layer.layer = 10
	add_child(_ui_layer)
	_screen_root = Control.new()
	_screen_root.name = "ScreenRoot"
	_screen_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_root.theme = UiTheme.make_theme()
	_ui_layer.add_child(_screen_root)


func _set_screen(screen: Control) -> void:
	if _current_screen != null and is_instance_valid(_current_screen):
		_current_screen.queue_free()
	_current_screen = screen
	_screen_root.add_child(screen)


func _clear_match_ui() -> void:
	_close_settings_overlay()
	if _hud != null and is_instance_valid(_hud):
		_hud.queue_free()
	if _shop_panel != null and is_instance_valid(_shop_panel):
		_shop_panel.queue_free()
	if _pause_overlay != null and is_instance_valid(_pause_overlay):
		_pause_overlay.queue_free()
	if _result_overlay != null and is_instance_valid(_result_overlay):
		_result_overlay.queue_free()
	_hud = null
	_shop_panel = null
	_pause_overlay = null
	_result_overlay = null


func _destroy_match() -> void:
	get_tree().paused = false
	_clear_match_ui()
	if _match_controller != null and is_instance_valid(_match_controller):
		_match_controller.shutdown()
		remove_child(_match_controller)
		_match_controller.queue_free()
	_match_controller = null
	_current_config = null


func show_main_menu() -> void:
	_return_to_campaign = false
	_destroy_match()
	var screen := MainMenuScreen.new()
	_set_screen(screen)
	screen.setup()
	screen.set_selected_player_hero(_player_hero_id)
	screen.hero_selected.connect(func(hero_id: StringName) -> void: _player_hero_id = hero_id)
	screen.skirmish_requested.connect(show_lobby)
	screen.campaign_requested.connect(show_campaign)
	screen.settings_requested.connect(_open_settings_from_menu)


func show_lobby() -> void:
	_return_to_campaign = false
	_destroy_match()
	var screen := LobbyScreen.new()
	_set_screen(screen)
	screen.setup()
	screen.set_player_hero_id(_player_hero_id)
	screen.set_player_loadout(_player_battle_spell_id, _player_emblem_id)
	screen.start_match_requested.connect(_start_match)
	screen.back_requested.connect(show_main_menu)


func show_campaign() -> void:
	_destroy_match()
	_return_to_campaign = true
	var screen := CampaignScreen.new()
	_set_screen(screen)
	screen.set_player_hero_id(_player_hero_id)
	screen.set_player_loadout(_player_battle_spell_id, _player_emblem_id)
	screen.setup()
	screen.stage_start_requested.connect(_start_match)
	screen.back_requested.connect(show_main_menu)


func _open_settings_from_menu() -> void:
	_open_settings()


func _open_settings() -> void:
	if _settings_overlay != null and is_instance_valid(_settings_overlay):
		return
	if _pause_overlay != null and is_instance_valid(_pause_overlay):
		_pause_overlay.set_process_unhandled_input(false)
	_settings_overlay = SettingsOverlay.new()
	_settings_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_screen_root.add_child(_settings_overlay)
	_settings_overlay.setup()
	_settings_overlay.closed.connect(_on_settings_closed)


func _on_settings_closed() -> void:
	_settings_overlay = null
	if _pause_overlay != null and is_instance_valid(_pause_overlay):
		_pause_overlay.set_process_unhandled_input(true)


func _close_settings_overlay() -> void:
	if _settings_overlay != null and is_instance_valid(_settings_overlay):
		_settings_overlay.queue_free()
	_settings_overlay = null
	if _pause_overlay != null and is_instance_valid(_pause_overlay):
		_pause_overlay.set_process_unhandled_input(true)


func _start_match(config: MatchConfig) -> void:
	if config == null:
		return
	if _current_screen != null and is_instance_valid(_current_screen):
		_current_screen.queue_free()
		_current_screen = null
	_destroy_match()
	_current_config = config.clone()
	_player_battle_spell_id = config.player_battle_spell_id
	_player_emblem_id = config.player_emblem_id
	if config.mode == MatchConfig.Mode.CAMPAIGN:
		_return_to_campaign = true
		_player_hero_id = config.player_hero_id
	else:
		_return_to_campaign = false
	_match_controller = MatchController.new()
	_match_controller.name = "MatchController"
	add_child(_match_controller)
	_match_controller.match_failed.connect(_on_match_failed)
	_match_controller.match_ended.connect(_on_match_ended)
	if not _match_controller.start_match(config):
		if _current_config != null and _current_config.mode == MatchConfig.Mode.CAMPAIGN:
			show_campaign()
		return
	_hud = HudScreen.new()
	_hud.name = "Hud"
	_screen_root.add_child(_hud)
	_hud.setup(_match_controller)
	_hud.shop_requested.connect(_open_shop)
	_hud.pause_requested.connect(_open_pause_menu)


func _on_match_failed(errors: PackedStringArray) -> void:
	push_warning("Match failed to start: %s" % " ".join(errors))
	show_main_menu()


func _open_shop() -> void:
	if _match_controller == null or _shop_panel != null:
		return
	if _match_controller.get_player_hero() == null:
		return
	_shop_panel = ShopPanel.new()
	_shop_panel.name = "ShopPanel"
	_shop_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	_screen_root.add_child(_shop_panel)
	_shop_panel.setup(_match_controller.get_player_hero())
	_shop_panel.closed.connect(_on_shop_closed)
	_match_controller.player_controller.set_input_blocked(true)
	get_tree().paused = true


func _on_shop_closed() -> void:
	if _shop_panel != null and is_instance_valid(_shop_panel):
		_shop_panel.queue_free()
	_shop_panel = null
	if _match_controller != null and _match_controller.player_controller != null:
		_match_controller.player_controller.set_input_blocked(false)
	if _pause_overlay == null and _result_overlay == null:
		get_tree().paused = false


func _open_pause_menu() -> void:
	if _pause_overlay != null or _match_controller == null or _result_overlay != null:
		return
	if _shop_panel != null and is_instance_valid(_shop_panel):
		_shop_panel.queue_free()
		_shop_panel = null
	if _match_controller.player_controller != null:
		_match_controller.player_controller.set_input_blocked(true)
	_pause_overlay = MatchMenuOverlay.new()
	_pause_overlay.name = "PauseOverlay"
	_pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_screen_root.add_child(_pause_overlay)
	_pause_overlay.setup()
	_pause_overlay.resume_requested.connect(_close_pause_menu)
	_pause_overlay.settings_requested.connect(_open_settings_from_pause)
	_pause_overlay.leave_requested.connect(_forfeit_match)
	get_tree().paused = true


func _close_pause_menu() -> void:
	if _pause_overlay != null and is_instance_valid(_pause_overlay):
		_pause_overlay.queue_free()
	_pause_overlay = null
	if _match_controller != null and _match_controller.player_controller != null:
		_match_controller.player_controller.set_input_blocked(false)
	if _result_overlay == null:
		get_tree().paused = false


func _open_settings_from_pause() -> void:
	_open_settings()


func _forfeit_match() -> void:
	if _match_controller != null:
		_match_controller.forfeit_match()
	else:
		show_main_menu()


func _on_match_ended(winner_team: int, reason: StringName, summary: Dictionary) -> void:
	if _current_config != null and _current_config.mode == MatchConfig.Mode.CAMPAIGN and winner_team == TeamTypes.Team.BLUE:
		var stage_index := _current_config.campaign_stage_index
		if reason != &"forfeit" and stage_index >= 0:
			CampaignStore.complete_stage(stage_index, float(summary.get("duration", 0.0)))
	get_tree().paused = true
	_clear_match_ui()
	_result_overlay = MatchResultOverlay.new()
	_result_overlay.name = "ResultOverlay"
	_result_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_screen_root.add_child(_result_overlay)
	var is_campaign := _current_config != null and _current_config.mode == MatchConfig.Mode.CAMPAIGN
	_result_overlay.setup(summary, is_campaign)
	_result_overlay.rematch_requested.connect(_on_rematch_requested)
	_result_overlay.return_requested.connect(_on_result_return_requested)
	_result_overlay.next_stage_requested.connect(_on_next_stage_requested)


func _on_rematch_requested() -> void:
	var replay := _current_config.clone() if _current_config != null else null
	if replay == null:
		show_main_menu()
		return
	_start_match(replay)


func _on_result_return_requested() -> void:
	if _return_to_campaign:
		show_campaign()
	else:
		show_main_menu()


func _on_next_stage_requested() -> void:
	if _current_config == null:
		show_campaign()
		return
	var next_index := _current_config.campaign_stage_index + 1
	var stage := CampaignCatalog.get_stage(next_index)
	if stage == null or not CampaignStore.is_stage_unlocked(next_index):
		show_campaign()
		return
	var builder := TeamBuilderModel.new()
	builder.set_player_hero(_current_config.player_hero_id)
	builder.set_player_loadout(_current_config.player_battle_spell_id, _current_config.player_emblem_id)
	builder.apply_campaign_stage(stage, false, stage.ally_count, stage.enemy_count)
	var next_config := builder.build_match_config()
	next_config.campaign_stage_index = next_index
	next_config.mode = MatchConfig.Mode.CAMPAIGN
	_start_match(next_config)
