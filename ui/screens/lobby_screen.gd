class_name LobbyScreen
extends Control

signal start_match_requested(config: MatchConfig)
signal back_requested

var model: TeamBuilderModel = null
var _ally_stepper: StepperControl = null
var _enemy_stepper: StepperControl = null
var _ally_rows: VBoxContainer = null
var _enemy_rows: VBoxContainer = null
var _hero_option: OptionButton = null
var _spell_option: OptionButton = null
var _emblem_option: OptionButton = null
var _hero_preview: Label = null
var _summary_label: Label = null
var _error_label: Label = null
var _pending_spell_id: StringName = &""
var _pending_emblem_id: StringName = &""
var _pending_hero_id: StringName = &""


func set_player_hero_id(hero_id: StringName) -> void:
	if HeroCatalog.get_by_id(hero_id) == null:
		return
	_pending_hero_id = hero_id
	if model == null:
		model = TeamBuilderModel.new()
	model.set_player_hero(hero_id)
	_select_option_by_metadata(_hero_option, hero_id)
	_refresh_hero_preview()


func setup() -> void:
	model = TeamBuilderModel.new()
	if _pending_hero_id != &"":
		model.set_player_hero(_pending_hero_id)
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
	_refresh_all()


func set_player_loadout(spell_id: StringName, emblem_id: StringName) -> void:
	_pending_spell_id = spell_id
	_pending_emblem_id = emblem_id
	if model != null:
		model.set_player_loadout(spell_id, emblem_id)
		_sync_loadout_controls()


func _build_layout() -> Control:
	var root := UiFactory.vbox(12)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var header := UiFactory.hbox(14)
	var title_box := UiFactory.vbox(2)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_child(UiFactory.label("SKIRMISH LOBBY", 30, UiTheme.TEXT))
	title_box.add_child(UiFactory.label("Choose a hero, loadout, co-op counterparts, and opposing AI squad.", 14, UiTheme.MUTED))
	header.add_child(title_box)
	var back_button := UiFactory.button("Back to Menu", UiTheme.MUTED, 38.0)
	back_button.pressed.connect(func() -> void: back_requested.emit())
	header.add_child(back_button)
	root.add_child(header)

	var content := UiFactory.hbox(16)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(content)
	content.add_child(_build_loadout_panel())
	content.add_child(_build_team_panel())
	return root


func _build_loadout_panel() -> Control:
	var panel := UiFactory.panel(UiTheme.PANEL, UiTheme.BORDER_SOFT, 16)
	panel.custom_minimum_size = Vector2(340.0, 0.0)
	var box := UiFactory.vbox(10)
	panel.add_child(box)
	box.add_child(UiFactory.label("PLAYER LOADOUT", 17, UiTheme.ACCENT))
	box.add_child(UiFactory.label("Hero", 13, UiTheme.MUTED))
	_hero_option = UiFactory.option_button(model.get_hero_options(), model.player_hero_id)
	_hero_option.item_selected.connect(_on_hero_selected)
	box.add_child(_hero_option)
	box.add_child(UiFactory.label("Battle Spell", 13, UiTheme.MUTED))
	_spell_option = UiFactory.option_button(model.get_spell_options(), model.player_battle_spell_id)
	_spell_option.item_selected.connect(_on_spell_selected)
	box.add_child(_spell_option)
	box.add_child(UiFactory.label("Emblem / Talent Page", 13, UiTheme.MUTED))
	_emblem_option = UiFactory.option_button(model.get_emblem_options(), model.player_emblem_id)
	_emblem_option.item_selected.connect(_on_emblem_selected)
	box.add_child(_emblem_option)
	_hero_preview = UiFactory.label("", 13, UiTheme.MUTED)
	_hero_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hero_preview.custom_minimum_size = Vector2(0.0, 108.0)
	box.add_child(_hero_preview)
	box.add_child(UiFactory.separator())
	box.add_child(UiFactory.label("TEAM SIZES", 17, UiTheme.ACCENT))
	var ally_row := UiFactory.hbox(10)
	var ally_label := UiFactory.label("Co-op AI Teammates", 14, UiTheme.TEXT)
	ally_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ally_row.add_child(ally_label)
	_ally_stepper = StepperControl.new()
	_ally_stepper.setup(model.ally_count, 0, TeamBuilderModel.MAX_ALLY_SLOTS)
	_ally_stepper.value_changed.connect(_on_ally_count_changed)
	ally_row.add_child(_ally_stepper)
	box.add_child(ally_row)
	var enemy_row := UiFactory.hbox(10)
	var enemy_label := UiFactory.label("AI Opponents", 14, UiTheme.TEXT)
	enemy_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemy_row.add_child(enemy_label)
	_enemy_stepper = StepperControl.new()
	_enemy_stepper.setup(model.enemy_count, 1, TeamBuilderModel.MAX_ENEMY_SLOTS)
	_enemy_stepper.value_changed.connect(_on_enemy_count_changed)
	enemy_row.add_child(_enemy_stepper)
	box.add_child(enemy_row)
	_summary_label = UiFactory.label("", 13, UiTheme.GOLD)
	box.add_child(_summary_label)
	box.add_child(UiFactory.spacer(false))
	var fill_button := UiFactory.button("Auto-Fill Balanced Team", UiTheme.GOLD, 40.0)
	fill_button.pressed.connect(_on_auto_fill_pressed)
	box.add_child(fill_button)
	var start_button := UiFactory.button("Start Match", UiTheme.SUCCESS, 46.0)
	start_button.pressed.connect(_on_start_pressed)
	box.add_child(start_button)
	_error_label = UiFactory.label("", 13, UiTheme.DANGER)
	_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_error_label)
	return panel


func _build_team_panel() -> Control:
	var panel := UiFactory.panel(UiTheme.PANEL, UiTheme.BORDER_SOFT, 14)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box := UiFactory.vbox(8)
	panel.add_child(box)
	box.add_child(UiFactory.label("TEAM BUILDER", 17, UiTheme.ACCENT))
	box.add_child(UiFactory.label("Assign hero, lane, persona, and difficulty for every active AI slot.", 13, UiTheme.MUTED))
	var scroll := UiFactory.scroll()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	var scroll_content := UiFactory.vbox(8)
	scroll_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(scroll_content)
	scroll_content.add_child(UiFactory.label("CO-OP COUNTERPARTS", 15, UiTheme.GOLD))
	_ally_rows = UiFactory.vbox(6)
	scroll_content.add_child(_ally_rows)
	scroll_content.add_child(UiFactory.separator())
	scroll_content.add_child(UiFactory.label("ENEMY SQUAD", 15, UiTheme.DANGER))
	_enemy_rows = UiFactory.vbox(6)
	scroll_content.add_child(_enemy_rows)
	return panel


func _refresh_all() -> void:
	if model == null:
		return
	_rebuild_rows()
	_refresh_hero_preview()
	_refresh_summary()
	_sync_loadout_controls()
	_error_label.text = ""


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


func _rebuild_rows() -> void:
	_clear_children(_ally_rows)
	_clear_children(_enemy_rows)
	for index in range(model.ally_count):
		var row := TeamSlotRow.new()
		_ally_rows.add_child(row)
		row.setup(index, model.ally_slots[index], true, model, _on_slot_changed)
	for index in range(model.enemy_count):
		var row := TeamSlotRow.new()
		_enemy_rows.add_child(row)
		row.setup(index, model.enemy_slots[index], false, model, _on_slot_changed)
	if model.ally_count == 0:
		_ally_rows.add_child(UiFactory.label("Solo queue — no AI counterparts assigned.", 13, UiTheme.MUTED))


func _refresh_hero_preview() -> void:
	if _hero_preview == null:
		return
	var hero := HeroCatalog.get_by_id(model.player_hero_id)
	if hero == null:
		_hero_preview.text = ""
		return
	var ability_names: PackedStringArray = []
	for ability: AbilityDefinition in hero.abilities:
		ability_names.append(ability.display_name)
	var passive_name := hero.passive.display_name if hero.passive != null else "None"
	_hero_preview.text = "%s — %s\n%s\nPassive: %s\nSkills: %s" % [
		hero.display_name,
		HeroRoles.display_name(hero.role),
		hero.lore,
		passive_name,
		" / ".join(ability_names),
	]


func _refresh_summary() -> void:
	var total_blue := 1 + model.ally_count
	_summary_label.text = "%d vs %d  •  %d AI hero%s controlled by Tier-1 tactical + Tier-2 strategic brains" % [
		total_blue,
		model.enemy_count,
		model.ally_count + model.enemy_count,
		"" if (model.ally_count + model.enemy_count) == 1 else "es",
	]


func _clear_children(node: Node) -> void:
	if node == null:
		return
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _on_hero_selected(index: int) -> void:
	model.set_player_hero(StringName(str(_hero_option.get_item_metadata(index))))
	_refresh_hero_preview()


func _on_spell_selected(index: int) -> void:
	model.player_battle_spell_id = StringName(str(_spell_option.get_item_metadata(index)))


func _on_emblem_selected(index: int) -> void:
	model.player_emblem_id = StringName(str(_emblem_option.get_item_metadata(index)))


func _on_ally_count_changed(value: int) -> void:
	model.set_counts(value, model.enemy_count)
	_rebuild_rows()
	_refresh_summary()


func _on_enemy_count_changed(value: int) -> void:
	model.set_counts(model.ally_count, value)
	_rebuild_rows()
	_refresh_summary()


func _on_slot_changed() -> void:
	_error_label.text = ""


func _on_auto_fill_pressed() -> void:
	model.auto_fill_balanced()
	_refresh_all()


func _on_start_pressed() -> void:
	var config := model.build_match_config()
	var errors := config.validate()
	if not errors.is_empty():
		_error_label.text = " ".join(errors)
		return
	start_match_requested.emit(config)
