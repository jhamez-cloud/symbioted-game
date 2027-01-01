class_name CampaignScreen
extends Control

signal stage_start_requested(config: MatchConfig)
signal back_requested

var model: TeamBuilderModel = null
var _stage_list: VBoxContainer = null
var _detail_title: Label = null
var _detail_description: Label = null
var _detail_meta: Label = null
var _detail_reward: Label = null
var _override_check: CheckBox = null
var _ally_stepper: StepperControl = null
var _enemy_stepper: StepperControl = null
var _start_button: Button = null
var _selected_index: int = 0
var _stage_buttons: Array[Button] = []
var _player_hero_override: StringName = &""
var _pending_spell_id: StringName = &""
var _pending_emblem_id: StringName = &""
var _hero_option: OptionButton = null
var _spell_option: OptionButton = null
var _emblem_option: OptionButton = null


func setup() -> void:
	model = TeamBuilderModel.new()
	model.player_hero_id = _saved_player_hero()
	if _pending_spell_id != &"":
		model.set_player_loadout(_pending_spell_id, _pending_emblem_id)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = UiTheme.BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var outer := UiFactory.margin(_build_layout(), 28, 22, 28, 22)
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(outer)
	_selected_index = _first_unlocked_stage()
	_load_stage_into_model(_selected_index)
	_refresh_stage_list()
	_refresh_detail()


func set_player_hero_id(hero_id: StringName) -> void:
	if HeroCatalog.get_by_id(hero_id) == null:
		return
	_player_hero_override = hero_id
	if model != null:
		model.set_player_hero(hero_id)


func set_player_loadout(spell_id: StringName, emblem_id: StringName) -> void:
	_pending_spell_id = spell_id
	_pending_emblem_id = emblem_id
	if model != null:
		model.set_player_loadout(spell_id, emblem_id)
		_sync_loadout_controls()


func _build_layout() -> Control:
	var root := UiFactory.vbox(12)
	var header := UiFactory.hbox(14)
	var title_box := UiFactory.vbox(2)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_child(UiFactory.label("ARENA CONQUEST", 30, UiTheme.TEXT))
	title_box.add_child(UiFactory.label("12-stage campaign ladder with persistent local saves and optional team-count overrides.", 14, UiTheme.MUTED))
	header.add_child(title_box)
	var gem_label := UiFactory.label("Progress %d / %d stages" % [CampaignStore.get_completed_stages().size(), CampaignCatalog.stage_count()], 14, UiTheme.GOLD)
	header.add_child(gem_label)
	var back_button := UiFactory.button("Back to Menu", UiTheme.MUTED, 38.0)
	back_button.pressed.connect(func() -> void: back_requested.emit())
	header.add_child(back_button)
	root.add_child(header)
	var content := UiFactory.hbox(16)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(content)
	var list_panel := UiFactory.panel(UiTheme.PANEL, UiTheme.BORDER_SOFT, 12)
	list_panel.custom_minimum_size = Vector2(330.0, 0.0)
	var scroll := UiFactory.scroll()
	_stage_list = UiFactory.vbox(6)
	_stage_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_stage_list)
	list_panel.add_child(scroll)
	content.add_child(list_panel)
	content.add_child(_build_detail_panel())
	return root


func _build_detail_panel() -> Control:
	var panel := UiFactory.panel(UiTheme.PANEL, UiTheme.BORDER_SOFT, 18)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box := UiFactory.vbox(10)
	panel.add_child(box)
	_detail_title = UiFactory.label("", 24, UiTheme.TEXT)
	box.add_child(_detail_title)
	_detail_description = UiFactory.label("", 15, UiTheme.MUTED)
	_detail_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_detail_description)
	_detail_meta = UiFactory.label("", 15, UiTheme.ACCENT)
	box.add_child(_detail_meta)
	_detail_reward = UiFactory.label("", 14, UiTheme.GOLD)
	box.add_child(_detail_reward)
	box.add_child(UiFactory.separator())
	box.add_child(UiFactory.label("PLAYER LOADOUT", 15, UiTheme.ACCENT))
	var loadout_row := UiFactory.hbox(8)
	_hero_option = UiFactory.option_button(model.get_hero_options(), model.player_hero_id)
	_hero_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_option.item_selected.connect(_on_hero_selected)
	loadout_row.add_child(_hero_option)
	_spell_option = UiFactory.option_button(model.get_spell_options(), model.player_battle_spell_id)
	_spell_option.custom_minimum_size = Vector2(160.0, 36.0)
	_spell_option.item_selected.connect(_on_spell_selected)
	loadout_row.add_child(_spell_option)
	_emblem_option = UiFactory.option_button(model.get_emblem_options(), model.player_emblem_id)
	_emblem_option.custom_minimum_size = Vector2(180.0, 36.0)
	_emblem_option.item_selected.connect(_on_emblem_selected)
	loadout_row.add_child(_emblem_option)
	box.add_child(loadout_row)
	box.add_child(UiFactory.separator())
	box.add_child(UiFactory.label("CUSTOM STAGE OVERRIDE", 15, UiTheme.ACCENT))
	_override_check = CheckBox.new()
	_override_check.text = "Override co-op ally and opponent counts for this stage"
	_override_check.toggled.connect(_on_override_toggled)
	box.add_child(_override_check)
	var override_row := UiFactory.hbox(18)
	var ally_box := UiFactory.vbox(4)
	ally_box.add_child(UiFactory.label("Co-op allies (0–4)", 13, UiTheme.MUTED))
	_ally_stepper = StepperControl.new()
	_ally_stepper.setup(0, 0, 4)
	_ally_stepper.value_changed.connect(_on_override_changed)
	ally_box.add_child(_ally_stepper)
	override_row.add_child(ally_box)
	var enemy_box := UiFactory.vbox(4)
	enemy_box.add_child(UiFactory.label("Opponents (1–5)", 13, UiTheme.MUTED))
	_enemy_stepper = StepperControl.new()
	_enemy_stepper.setup(2, 1, 5)
	_enemy_stepper.value_changed.connect(_on_override_changed)
	enemy_box.add_child(_enemy_stepper)
	override_row.add_child(enemy_box)
	box.add_child(override_row)
	box.add_child(UiFactory.spacer(true))
	var player_note := UiFactory.label("Player loadout uses your selected hero from the Skirmish Lobby. Campaign stages unlock personas as you win.", 13, UiTheme.MUTED)
	player_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(player_note)
	_start_button = UiFactory.button("Deploy to Stage", UiTheme.SUCCESS, 48.0)
	_start_button.pressed.connect(_on_start_pressed)
	box.add_child(_start_button)
	return panel


func _first_unlocked_stage() -> int:
	for stage: CampaignStageDefinition in CampaignCatalog.all():
		if CampaignStore.is_stage_unlocked(stage.index) and not CampaignStore.is_stage_completed(stage.index):
			return stage.index
	return CampaignCatalog.stage_count() - 1


func _refresh_stage_list() -> void:
	for child: Node in _stage_list.get_children():
		_stage_list.remove_child(child)
		child.queue_free()
	_stage_buttons.clear()
	for stage: CampaignStageDefinition in CampaignCatalog.all():
		var unlocked := CampaignStore.is_stage_unlocked(stage.index)
		var completed := CampaignStore.is_stage_completed(stage.index)
		var prefix := "✓ " if completed else ("◆ " if stage.index == _selected_index else "• ")
		var button := UiFactory.button(
			"%s%02d  %s   %dv%d" % [prefix, stage.index + 1, stage.title, 1 + stage.ally_count, stage.enemy_count],
			UiTheme.SUCCESS if completed else UiTheme.ACCENT,
			38.0,
		)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = not unlocked
		button.set_meta("stage_index", stage.index)
		button.pressed.connect(_on_stage_pressed.bind(stage.index))
		_stage_list.add_child(button)
		_stage_buttons.append(button)


func _refresh_detail() -> void:
	var stage := CampaignCatalog.get_stage(_selected_index)
	if stage == null:
		return
	_detail_title.text = "Stage %02d — %s" % [stage.index + 1, stage.title]
	_detail_description.text = stage.description
	_detail_meta.text = "Default matchup: %d vs %d   •   Enemy difficulty: %s" % [
		1 + stage.ally_count,
		stage.enemy_count,
		_difficulty_name(stage.enemy_difficulty),
	]
	var completed_text := "Completed" if CampaignStore.is_stage_completed(stage.index) else "Not yet completed"
	_detail_reward.text = "%s   •   Reward: %s" % [completed_text, stage.reward_text]
	_override_check.disabled = not stage.custom_override_allowed or not CampaignStore.is_stage_unlocked(stage.index)
	_override_check.set_pressed_no_signal(stage.custom_override_allowed and model.custom_override)
	_ally_stepper.minimum = 0
	_ally_stepper.maximum = 4
	_enemy_stepper.minimum = 1
	_enemy_stepper.maximum = 5
	_ally_stepper.setup(model.ally_count, 0, 4)
	_ally_stepper.set_value(stage.ally_count if not model.custom_override else model.ally_count)
	_enemy_stepper.set_value(stage.enemy_count if not model.custom_override else model.enemy_count)
	_set_override_controls_enabled(model.custom_override)
	_sync_loadout_controls()
	_start_button.disabled = not CampaignStore.is_stage_unlocked(stage.index)


func _set_override_controls_enabled(enabled: bool) -> void:
	_ally_stepper.set_interactive(enabled)
	_enemy_stepper.set_interactive(enabled)


func _sync_loadout_controls() -> void:
	_select_option_by_metadata(_hero_option, model.player_hero_id)
	_select_option_by_metadata(_spell_option, model.player_battle_spell_id)
	_select_option_by_metadata(_emblem_option, model.player_emblem_id)


func _select_option_by_metadata(option: OptionButton, selected: Variant) -> void:
	if option == null:
		return
	for index in range(option.item_count):
		if option.get_item_metadata(index) == selected:
			option.select(index)
			return


func _difficulty_name(difficulty: int) -> String:
	match difficulty:
		0:
			return "Rookie"
		1:
			return "Veteran"
		_:
			return "Master"


func _on_stage_pressed(stage_index: int) -> void:
	if not CampaignStore.is_stage_unlocked(stage_index):
		return
	_selected_index = stage_index
	_load_stage_into_model(stage_index)
	_refresh_stage_list()
	_refresh_detail()


func _on_hero_selected(index: int) -> void:
	model.set_player_hero(StringName(str(_hero_option.get_item_metadata(index))))
	if model.player_hero_id != &"":
		_player_hero_override = model.player_hero_id


func _on_spell_selected(index: int) -> void:
	model.player_battle_spell_id = StringName(str(_spell_option.get_item_metadata(index)))


func _on_emblem_selected(index: int) -> void:
	model.player_emblem_id = StringName(str(_emblem_option.get_item_metadata(index)))


func _load_stage_into_model(stage_index: int) -> void:
	var stage := CampaignCatalog.get_stage(stage_index)
	if stage == null:
		return
	model.campaign_stage_index = stage_index
	model.custom_override = false
	model.ally_count = stage.ally_count
	model.enemy_count = stage.enemy_count
	model.reset_slots(stage.ally_count, stage.enemy_count)
	model.apply_campaign_stage(stage, false, stage.ally_count, stage.enemy_count)


func _saved_player_hero() -> StringName:
	if _player_hero_override != &"":
		return _player_hero_override
	var menu := get_tree().get_first_node_in_group("main_menu")
	if menu != null and menu.has_method("get_selected_player_hero"):
		return menu.call("get_selected_player_hero") as StringName
	return &"riftblade"


func _on_override_toggled(toggled: bool) -> void:
	model.custom_override = toggled
	_set_override_controls_enabled(toggled)
	if toggled:
		model.ally_count = _ally_stepper.value
		model.enemy_count = _enemy_stepper.value
	_refresh_stage_list()


func _on_override_changed(_value: int) -> void:
	if model == null:
		return
	model.custom_override = _override_check.button_pressed
	model.ally_count = _ally_stepper.value
	model.enemy_count = _enemy_stepper.value


func _on_start_pressed() -> void:
	var stage := CampaignCatalog.get_stage(_selected_index)
	if stage == null or not CampaignStore.is_stage_unlocked(stage.index):
		return
	if model.player_hero_id == &"":
		model.player_hero_id = &"riftblade"
	model.apply_campaign_stage(
		stage,
		model.custom_override,
		_ally_stepper.value,
		_enemy_stepper.value,
	)
	var config := model.build_match_config()
	config.campaign_stage_index = stage.index
	config.mode = MatchConfig.Mode.CAMPAIGN
	config.custom_campaign_override = model.custom_override
	stage_start_requested.emit(config)
