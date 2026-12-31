class_name HudScreen
extends Control

signal pause_requested
signal shop_requested
signal team_order_requested(order: StringName, target_position: Vector3)

var match_controller: MatchController = null
var player_hero: HeroUnit = null
var _minimap: MinimapControl = null
var _score_label: Label = null
var _timer_label: Label = null
var _objective_label: Label = null
var _health_bar: ProgressBar = null
var _mana_bar: ProgressBar = null
var _health_label: Label = null
var _mana_label: Label = null
var _level_label: Label = null
var _gold_label: Label = null
var _hero_name_label: Label = null
var _skill_buttons: Array[Button] = []
var _battle_spell_button: Button = null
var _recall_button: Button = null
var _item_buttons: Array[Button] = []
var _shop_button: Button = null
var _quick_buy_button: Button = null
var _callout_feed: CalloutFeed = null
var _respawn_banner: PanelContainer = null
var _respawn_label: Label = null
var _chat_edit: LineEdit = null
var _ping_wheel: PingWheel = null
var _timer_accumulator: float = 0.0
var _ui_update_accumulator: float = 0.0
var _cooldown_running: bool = false


func setup(controller: MatchController) -> void:
	match_controller = controller
	player_hero = controller.get_player_hero()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_top_bar()
	_build_minimap_panel()
	_build_objective_panel()
	_build_callout_feed()
	_build_bottom_panel()
	_build_respawn_banner()
	_build_chat_bar()
	_connect_controller_signals()
	_connect_hero_signals()
	if not GlobalEventBus.settings_changed.is_connected(_on_settings_changed):
		GlobalEventBus.settings_changed.connect(_on_settings_changed)
	_refresh_all()


func _connect_controller_signals() -> void:
	match_controller.match_time_changed.connect(_on_match_time_changed)
	match_controller.score_changed.connect(_on_score_changed)
	match_controller.callout_posted.connect(_on_callout_posted)
	match_controller.ping_emitted.connect(_on_ping_emitted)
	match_controller.team_gold_changed.connect(_on_team_gold_changed)
	match_controller.hero_respawn_changed.connect(_on_hero_respawn_changed)
	match_controller.team_order_issued.connect(_on_team_order_issued)
	if match_controller.player_controller != null:
		match_controller.player_controller.ping_wheel_requested.connect(_on_ping_wheel_requested)


func _connect_hero_signals() -> void:
	if player_hero == null:
		return
	player_hero.gold_changed.connect(_on_gold_changed)
	player_hero.level_changed.connect(_on_level_changed)
	player_hero.inventory_changed.connect(_on_inventory_changed)
	player_hero.recall_started.connect(_on_recall_changed)
	player_hero.recall_cancelled.connect(_on_recall_changed)
	player_hero.recall_finished.connect(_on_recall_changed)
	if player_hero.health != null:
		player_hero.health.health_changed.connect(_on_health_changed)
		player_hero.health.mana_changed.connect(_on_mana_changed)


func _build_top_bar() -> void:
	var top := UiFactory.hbox(10)
	top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	top.offset_left = -300.0
	top.offset_right = 300.0
	top.offset_top = 12.0
	top.offset_bottom = 66.0
	add_child(top)
	var blue_panel := UiFactory.panel(Color(0.04, 0.10, 0.16, 0.92), TeamTypes.color(TeamTypes.Team.BLUE), 8)
	blue_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var blue_box := UiFactory.hbox(8)
	blue_box.alignment = BoxContainer.ALIGNMENT_CENTER
	blue_box.add_child(UiFactory.label("AZURE", 12, TeamTypes.color(TeamTypes.Team.BLUE)))
	_score_label = UiFactory.label("0  —  0", 22, UiTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_score_label.custom_minimum_size = Vector2(96.0, 0.0)
	blue_box.add_child(_score_label)
	blue_box.add_child(UiFactory.label("CRIMSON", 12, TeamTypes.color(TeamTypes.Team.RED)))
	blue_panel.add_child(blue_box)
	top.add_child(blue_panel)
	var timer_panel := UiFactory.panel(UiTheme.PANEL, UiTheme.BORDER, 8)
	timer_panel.custom_minimum_size = Vector2(96.0, 0.0)
	_timer_label = UiFactory.label("00:00", 20, UiTheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_timer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	timer_panel.add_child(_timer_label)
	top.add_child(timer_panel)
	var gold_panel := UiFactory.panel(UiTheme.PANEL, UiTheme.BORDER_SOFT, 8)
	gold_panel.custom_minimum_size = Vector2(126.0, 0.0)
	var gold_box := UiFactory.hbox(4)
	gold_box.alignment = BoxContainer.ALIGNMENT_CENTER
	gold_box.add_child(UiFactory.label("GOLD", 11, UiTheme.MUTED))
	_gold_label = UiFactory.label("500", 18, UiTheme.GOLD)
	gold_box.add_child(_gold_label)
	gold_panel.add_child(gold_box)
	top.add_child(gold_panel)


func _build_minimap_panel() -> void:
	var anchor := MarginContainer.new()
	anchor.set_anchors_preset(Control.PRESET_TOP_LEFT)
	anchor.offset_left = 16.0
	anchor.offset_top = 16.0
	anchor.offset_right = 230.0
	anchor.offset_bottom = 230.0
	anchor.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(anchor)
	var panel := UiFactory.panel(UiTheme.PANEL, UiTheme.BORDER, 7)
	anchor.add_child(panel)
	_minimap = MinimapControl.new()
	_minimap.custom_minimum_size = Vector2(198.0, 186.0)
	_minimap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_minimap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(_minimap)
	_minimap.setup(match_controller)


func _build_objective_panel() -> void:
	var panel := UiFactory.panel(Color(0.04, 0.065, 0.10, 0.9), UiTheme.BORDER_SOFT, 9)
	panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	panel.offset_left = 16.0
	panel.offset_top = 238.0
	panel.offset_right = 230.0
	panel.offset_bottom = 338.0
	panel.custom_minimum_size = Vector2(214.0, 0.0)
	add_child(panel)
	var box := UiFactory.vbox(4)
	_hero_name_label = UiFactory.label("", 14, UiTheme.TEXT)
	box.add_child(_hero_name_label)
	_level_label = UiFactory.label("Level 1", 12, UiTheme.GOLD)
	box.add_child(_level_label)
	_objective_label = UiFactory.label("Boss in 2:00", 12, UiTheme.MUTED)
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_objective_label)
	panel.add_child(box)


func _build_callout_feed() -> void:
	_callout_feed = CalloutFeed.new()
	_callout_feed.setup()
	_callout_feed.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_callout_feed.offset_left = -386.0
	_callout_feed.offset_top = 16.0
	_callout_feed.offset_right = -16.0
	_callout_feed.offset_bottom = 230.0
	_callout_feed.custom_minimum_size = Vector2(370.0, 0.0)
	add_child(_callout_feed)


func _build_bottom_panel() -> void:
	var bottom := UiFactory.hbox(10)
	bottom.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.offset_left = -470.0
	bottom.offset_right = 470.0
	bottom.offset_top = -158.0
	bottom.offset_bottom = -12.0
	add_child(bottom)

	var status_panel := UiFactory.panel(UiTheme.PANEL, UiTheme.BORDER_SOFT, 10)
	status_panel.custom_minimum_size = Vector2(262.0, 0.0)
	var status_box := UiFactory.vbox(6)
	status_panel.add_child(status_box)
	var top_row := UiFactory.hbox(6)
	top_row.add_child(UiFactory.label("HP", 11, UiTheme.SUCCESS))
	_health_bar = UiFactory.progress_bar(UiTheme.SUCCESS, 16.0)
	_health_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(_health_bar)
	status_box.add_child(top_row)
	_health_label = UiFactory.label("1000 / 1000", 11, UiTheme.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	status_box.add_child(_health_label)
	var mana_row := UiFactory.hbox(6)
	mana_row.add_child(UiFactory.label("MP", 11, UiTheme.ACCENT))
	_mana_bar = UiFactory.progress_bar(UiTheme.ACCENT, 11.0)
	_mana_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mana_row.add_child(_mana_bar)
	status_box.add_child(mana_row)
	_mana_label = UiFactory.label("300 / 300", 11, UiTheme.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	status_box.add_child(_mana_label)
	bottom.add_child(status_panel)

	var skill_panel := UiFactory.panel(UiTheme.PANEL, UiTheme.BORDER_SOFT, 10)
	var skill_box := UiFactory.vbox(6)
	skill_panel.add_child(skill_box)
	var skills_row := UiFactory.hbox(6)
	for index in range(4):
		var button := UiFactory.button("Q", UiTheme.ACCENT, 58.0)
		button.custom_minimum_size = Vector2(66.0, 58.0)
		button.clip_text = true
		button.add_theme_font_size_override("font_size", 11)
		button.pressed.connect(_on_skill_pressed.bind(index))
		skills_row.add_child(button)
		_skill_buttons.append(button)
	skill_box.add_child(skills_row)
	var utility_row := UiFactory.hbox(6)
	_battle_spell_button = UiFactory.button("D", UiTheme.SUCCESS, 34.0)
	_battle_spell_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battle_spell_button.add_theme_font_size_override("font_size", 11)
	_battle_spell_button.pressed.connect(_on_battle_spell_pressed)
	utility_row.add_child(_battle_spell_button)
	_recall_button = UiFactory.button("Recall F", UiTheme.GOLD, 34.0)
	_recall_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_recall_button.add_theme_font_size_override("font_size", 11)
	_recall_button.pressed.connect(_on_recall_pressed)
	utility_row.add_child(_recall_button)
	_quick_buy_button = UiFactory.button("Quick-Buy Z", UiTheme.MAGIC, 34.0)
	_quick_buy_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_quick_buy_button.add_theme_font_size_override("font_size", 11)
	_quick_buy_button.pressed.connect(_on_quick_buy_pressed)
	utility_row.add_child(_quick_buy_button)
	skill_box.add_child(utility_row)
	bottom.add_child(skill_panel)

	var inventory_panel := UiFactory.panel(UiTheme.PANEL, UiTheme.BORDER_SOFT, 10)
	panel_build_inventory(inventory_panel)
	bottom.add_child(inventory_panel)


func panel_build_inventory(inventory_panel: PanelContainer) -> void:
	var box := UiFactory.vbox(6)
	inventory_panel.add_child(box)
	var header := UiFactory.hbox(6)
	header.add_child(UiFactory.label("ITEMS", 12, UiTheme.ACCENT))
	header.add_child(UiFactory.spacer(true))
	_shop_button = UiFactory.button("Shop B", UiTheme.GOLD, 28.0)
	_shop_button.add_theme_font_size_override("font_size", 11)
	_shop_button.pressed.connect(func() -> void: shop_requested.emit())
	header.add_child(_shop_button)
	box.add_child(header)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	for index in range(InventoryModel.MAX_SLOTS):
		var button := UiFactory.button("—", UiTheme.MUTED, 40.0)
		button.custom_minimum_size = Vector2(74.0, 40.0)
		button.clip_text = true
		button.add_theme_font_size_override("font_size", 10)
		button.pressed.connect(func() -> void: shop_requested.emit())
		grid.add_child(button)
		_item_buttons.append(button)
	box.add_child(grid)


func _build_respawn_banner() -> void:
	_respawn_banner = UiFactory.panel(Color(0.08, 0.02, 0.03, 0.92), UiTheme.DANGER, 14)
	_respawn_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_respawn_banner.offset_left = -180.0
	_respawn_banner.offset_right = 180.0
	_respawn_banner.offset_top = -60.0
	_respawn_banner.offset_bottom = 30.0
	_respawn_banner.custom_minimum_size = Vector2(360.0, 90.0)
	_respawn_banner.visible = false
	_respawn_label = UiFactory.label("Respawning in 8.0s", 20, UiTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_respawn_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_respawn_banner.add_child(_respawn_label)
	add_child(_respawn_banner)


func _build_chat_bar() -> void:
	var panel := UiFactory.panel(Color(0.035, 0.055, 0.085, 0.9), UiTheme.BORDER_SOFT, 7)
	panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	panel.offset_left = 16.0
	panel.offset_top = -214.0
	panel.offset_right = 436.0
	panel.offset_bottom = -166.0
	panel.custom_minimum_size = Vector2(420.0, 46.0)
	add_child(panel)
	var row := UiFactory.hbox(6)
	panel.add_child(row)
	_chat_edit = LineEdit.new()
	_chat_edit.placeholder_text = "Team command: group / retreat / defend / boss / attack top"
	_chat_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_edit.text_submitted.connect(_on_chat_submitted)
	row.add_child(_chat_edit)
	var send_button := UiFactory.button("Send", UiTheme.ACCENT, 30.0)
	send_button.custom_minimum_size = Vector2(66.0, 30.0)
	send_button.pressed.connect(func() -> void: _on_chat_submitted(_chat_edit.text))
	row.add_child(send_button)


func _process(delta: float) -> void:
	if match_controller == null or not match_controller.running:
		return
	_ui_update_accumulator += delta
	if _ui_update_accumulator >= 0.1:
		_ui_update_accumulator = 0.0
		_refresh_dynamic_labels()
	if player_hero != null and player_hero.is_alive():
		_refresh_skill_cooldowns()


func _refresh_all() -> void:
	if player_hero == null:
		return
	_hero_name_label.text = "%s  •  %s" % [
		player_hero.display_name,
		HeroRoles.display_name(player_hero.hero_definition.role) if player_hero.hero_definition != null else "Hero",
	]
	_on_health_changed(player_hero.health.current_health, player_hero.health.max_health)
	_on_mana_changed(player_hero.health.current_mana, player_hero.health.max_mana)
	_on_gold_changed(player_hero.inventory.gold)
	_on_level_changed(player_hero.level, 1)
	_on_inventory_changed()
	_refresh_skill_labels()
	_refresh_dynamic_labels()


func _refresh_dynamic_labels() -> void:
	if match_controller == null:
		return
	var boss := match_controller.get_boss_status()
	var mid_in := maxi(0, int(boss.get("mid_spawn_in", 0.0)))
	var late_in := maxi(0, int(boss.get("late_spawn_in", 0.0)))
	var objectives: PackedStringArray = []
	if bool(boss.get("mid_alive", false)):
		objectives.append("Mid Boss: ALIVE")
	elif mid_in > 0:
		objectives.append("Mid Boss: %d:%02d" % [mid_in / 60, mid_in % 60])
	if bool(boss.get("late_alive", false)):
		objectives.append("Siege Titan: ALIVE")
	elif late_in > 0:
		objectives.append("Siege Titan: %d:%02d" % [late_in / 60, late_in % 60])
	elif bool(boss.get("late_resolved", false)):
		objectives.append("Siege Titan: DEFEATED")
	_objective_label.text = "\n".join(objectives) if not objectives.is_empty() else "All major objectives resolved"
	_refresh_minimap()


func _refresh_minimap() -> void:
	if _minimap != null:
		_minimap.queue_redraw()


func _refresh_skill_cooldowns() -> void:
	if player_hero == null or player_hero.ability_controller == null:
		return
	var elapsed := 0.0
	for index in range(_skill_buttons.size()):
		var button := _skill_buttons[index]
		var runtime := player_hero.ability_controller.get_runtime(index)
		if runtime == null:
			button.disabled = true
			continue
		var remaining := runtime.cooldown_remaining
		button.disabled = remaining > 0.0
		if remaining > 0.0:
			button.text = "%.1fs" % remaining
		elif runtime.definition != null:
			var key := _skill_key(index)
			button.text = "%s\n%s" % [key, runtime.definition.display_name]
	if player_hero.battle_spell_controller != null:
		var spell_def := player_hero.battle_spell_controller.definition
		var remaining_spell := player_hero.battle_spell_controller.cooldown_remaining
		_battle_spell_button.disabled = remaining_spell > 0.0 or spell_def == null
		if spell_def != null:
			_battle_spell_button.text = ("%.1fs" % remaining_spell) if remaining_spell > 0.0 else ("%s %s" % [_spell_key(), spell_def.display_name])
	_recall_button.text = "Recall (%.1fs)" % player_hero.recall_timer if player_hero.recalling else ("Recall %s" % _recall_key())


func _refresh_skill_labels() -> void:
	if player_hero == null or player_hero.ability_controller == null:
		return
	for index in range(_skill_buttons.size()):
		var runtime := player_hero.ability_controller.get_runtime(index)
		if runtime == null or runtime.definition == null:
			continue
		var button := _skill_buttons[index]
		button.text = "%s\n%s" % [_skill_key(index), runtime.definition.display_name]
		button.tooltip_text = "%s\nCooldown %.1fs • Mana %.0f\n%s" % [
			runtime.definition.display_name,
			runtime.definition.cooldown,
			runtime.definition.mana_cost,
			runtime.definition.description,
		]


func _skill_key(index: int) -> String:
	if GameSettings.control_mode == ControlModes.Mode.WASD_ACTION:
		return str(index + 1)
	match index:
		0:
			return "Q"
		1:
			return "W"
		2:
			return "E"
		3:
			return "R"
	return "?"


func _spell_key() -> String:
	return "Q" if GameSettings.control_mode == ControlModes.Mode.WASD_ACTION else "D"


func _recall_key() -> String:
	return "E" if GameSettings.control_mode == ControlModes.Mode.WASD_ACTION else "F"


func _on_skill_pressed(index: int) -> void:
	if match_controller.player_controller != null:
		match_controller.player_controller.cast_skill_at_cursor(index)


func _on_battle_spell_pressed() -> void:
	if match_controller.player_controller != null:
		match_controller.player_controller.use_battle_spell_at_cursor()


func _on_recall_pressed() -> void:
	if match_controller.player_controller != null:
		match_controller.player_controller.recall()


func _on_quick_buy_pressed() -> void:
	if match_controller.quick_buy_for_player():
		_on_callout_posted("Shop", "Quick-bought the next recommended item.")


func _on_match_time_changed(seconds: float) -> void:
	var total := int(seconds)
	_timer_label.text = "%02d:%02d" % [total / 60, total % 60]


func _on_score_changed(blue_kills: int, red_kills: int) -> void:
	_score_label.text = "%d  —  %d" % [blue_kills, red_kills]


func _on_team_gold_changed(blue_gold: int, red_gold: int) -> void:
	if _objective_label != null:
		var diff := blue_gold - red_gold
		_objective_label.tooltip_text = "Team gold: %d vs %d (diff %+d)" % [blue_gold, red_gold, diff]


func _on_gold_changed(amount: int) -> void:
	_gold_label.text = str(amount)


func _on_level_changed(new_level: int, _old_level: int) -> void:
	_level_label.text = "Level %d  •  %s" % [
		new_level,
		player_hero.hero_definition.display_name if player_hero.hero_definition != null else "Hero",
	]


func _on_health_changed(current: float, maximum: float) -> void:
	_health_bar.max_value = maxf(1.0, maximum)
	_health_bar.value = clampf(current, 0.0, maximum)
	_health_label.text = "%d / %d" % [roundi(current), roundi(maximum)]


func _on_mana_changed(current: float, maximum: float) -> void:
	_mana_bar.max_value = maxf(1.0, maximum)
	_mana_bar.value = clampf(current, 0.0, maximum)
	_mana_label.text = "%d / %d" % [roundi(current), roundi(maximum)]


func _on_inventory_changed() -> void:
	if player_hero == null:
		return
	var ids := player_hero.inventory.get_item_ids()
	for index in range(_item_buttons.size()):
		var item_id := ids[index] if index < ids.size() else &""
		var button := _item_buttons[index]
		if item_id == &"":
			button.text = "—"
			button.tooltip_text = "Empty slot — press B to open the shop."
			button.modulate = Color(0.7, 0.75, 0.82, 0.8)
			continue
		var item := ItemCatalog.get_by_id(item_id)
		button.text = item.display_name if item != null else String(item_id)
		button.tooltip_text = ("%s\n%s" % [item.display_name, item.get_bonus_summary()]) if item != null else ""
		button.modulate = Color.WHITE


func _on_recall_changed() -> void:
	_refresh_skill_cooldowns()


func _on_team_order_issued(order: StringName, _target_position: Vector3) -> void:
	_on_callout_posted("Command", _order_label(order))


func _order_label(order: StringName) -> String:
	match order:
		&"group":
			return "Co-op counterparts: group on me!"
		&"retreat":
			return "Co-op counterparts: retreat to base!"
		&"attack_target":
			return "Focus the marked enemy target!"
		&"attack":
			return "Attack the marked location!"
	return "Team order: %s" % String(order)


func _on_callout_posted(speaker: String, message: String) -> void:
	if _callout_feed != null:
		_callout_feed.add_callout(speaker, message)


func _on_ping_emitted(ping_type: StringName, world_position: Vector3) -> void:
	if _minimap != null:
		_minimap.add_ping(ping_type, world_position)


func _on_hero_respawn_changed(hero: HeroUnit, remaining: float) -> void:
	if hero != player_hero:
		return
	_respawn_banner.visible = remaining > 0.05
	if _respawn_banner.visible:
		_respawn_label.text = "You were defeated\nRespawning in %.1fs" % remaining


func _on_ping_wheel_requested(screen_position: Vector2) -> void:
	if _minimap == null or match_controller.camera_rig == null:
		return
	if _ping_wheel != null and is_instance_valid(_ping_wheel):
		return
	_ping_wheel = PingWheel.new()
	add_child(_ping_wheel)
	_ping_wheel.setup()
	var world_position := match_controller.camera_rig.screen_to_ground(screen_position)
	_ping_wheel.open_at(world_position)
	_ping_wheel.ping_chosen.connect(_on_ping_wheel_chosen)
	_ping_wheel.dismissed.connect(_on_ping_wheel_dismissed)
	if match_controller.player_controller != null:
		match_controller.player_controller.set_input_blocked(true)


func _on_ping_wheel_dismissed() -> void:
	_ping_wheel = null
	if match_controller != null and match_controller.player_controller != null and not get_tree().paused:
		match_controller.player_controller.set_input_blocked(false)


func _on_ping_wheel_chosen(ping_type: StringName, world_position: Vector3) -> void:
	match_controller.issue_team_order(ping_type, world_position, null)
	match_controller.issue_ping(ping_type, world_position)


func _on_settings_changed() -> void:
	_refresh_skill_labels()
	_refresh_skill_cooldowns()


func _on_chat_submitted(text: String) -> void:
	if text.strip_edges().is_empty():
		return
	var parsed := ChatCommandParser.parse(text)
	if not parsed.is_empty():
		var order: StringName = parsed.get("order", &"group")
		var target: Vector3 = parsed.get("position", Vector3.INF)
		match_controller.trigger_team_command(order, target, null)
	match_controller.issue_chat_command(text)
	_chat_edit.text = ""


func _player_position() -> Vector3:
	if player_hero != null and is_instance_valid(player_hero):
		return player_hero.global_position
	return Vector3.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		pause_requested.emit()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("toggle_shop"):
		shop_requested.emit()
		get_viewport().set_input_as_handled()
