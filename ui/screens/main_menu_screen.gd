class_name MainMenuScreen
extends Control

signal skirmish_requested
signal campaign_requested
signal settings_requested
signal hero_selected(hero_id: StringName)

var _hero_cards: Array[Button] = []
var _selected_hero_id: StringName = &"riftblade"
var _hero_info_label: Label = null
var _selected_hero_label: Label = null
var _ollama_status_label: Label = null
var _mode_label: Label = null


func setup() -> void:
	add_to_group("main_menu")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background := ColorRect.new()
	background.color = UiTheme.BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var outer := UiFactory.margin(_build_layout(), 36, 28, 36, 28)
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(outer)
	_refresh_status()
	_refresh_hero_info()
	if not GlobalEventBus.settings_changed.is_connected(_on_settings_changed):
		GlobalEventBus.settings_changed.connect(_on_settings_changed)


func get_selected_player_hero() -> StringName:
	return _selected_hero_id


func set_selected_player_hero(hero_id: StringName) -> void:
	if HeroCatalog.get_by_id(hero_id) == null:
		return
	_selected_hero_id = hero_id
	_select_hero_card(hero_id)
	_refresh_hero_info()


func _build_layout() -> Control:
	var root := UiFactory.vbox(14)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var header := UiFactory.hbox(16)
	var title_box := UiFactory.vbox(4)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_child(UiFactory.label("SYMBIOTE ARENA", 42, UiTheme.TEXT))
	title_box.add_child(UiFactory.label("Local-AI 3-lane MOBA  •  Godot 4  •  Ollama qwen3:1.7b tactical command layer", 15, UiTheme.MUTED))
	header.add_child(title_box)
	var settings_button := UiFactory.button("Settings", UiTheme.MUTED, 42.0)
	settings_button.custom_minimum_size = Vector2(130.0, 42.0)
	settings_button.pressed.connect(func() -> void: settings_requested.emit())
	header.add_child(settings_button)
	root.add_child(header)

	var status_bar := UiFactory.panel(UiTheme.PANEL_ALT, UiTheme.BORDER_SOFT, 10)
	var status_row := UiFactory.hbox(18)
	_ollama_status_label = UiFactory.label("", 13, UiTheme.MUTED)
	_ollama_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_row.add_child(_ollama_status_label)
	_mode_label = UiFactory.label("", 13, UiTheme.GOLD)
	status_row.add_child(_mode_label)
	status_bar.add_child(status_row)
	root.add_child(status_bar)

	var content := UiFactory.hbox(18)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(content)
	content.add_child(_build_hero_panel())
	content.add_child(_build_action_panel())
	return root


func _build_hero_panel() -> Control:
	var panel := UiFactory.panel(UiTheme.PANEL, UiTheme.BORDER_SOFT, 16)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box := UiFactory.vbox(10)
	panel.add_child(box)
	box.add_child(UiFactory.label("SELECT YOUR HERO", 17, UiTheme.ACCENT))
	box.add_child(UiFactory.label("10 heroes across Tank, Fighter, Assassin, Mage, and Marksman. Each has a passive and three active skills.", 13, UiTheme.MUTED))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(grid)
	for hero: HeroDefinition in HeroCatalog.all():
		var button := UiFactory.button("%s\n%s" % [hero.display_name, HeroRoles.display_name(hero.role)], hero.accent_color, 66.0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 12)
		button.set_meta("hero_id", hero.id)
		button.pressed.connect(_on_hero_card_pressed.bind(hero.id))
		grid.add_child(button)
		_hero_cards.append(button)
	box.add_child(UiFactory.separator())
	_selected_hero_label = UiFactory.label("", 18, UiTheme.TEXT)
	box.add_child(_selected_hero_label)
	_hero_info_label = UiFactory.label("", 14, UiTheme.MUTED)
	_hero_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hero_info_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(_hero_info_label)
	_select_hero_card(_selected_hero_id)
	return panel


func _build_action_panel() -> Control:
	var panel := UiFactory.panel(UiTheme.PANEL, UiTheme.BORDER_SOFT, 16)
	panel.custom_minimum_size = Vector2(350.0, 0.0)
	var box := UiFactory.vbox(12)
	panel.add_child(box)
	box.add_child(UiFactory.label("DEPLOY", 17, UiTheme.ACCENT))
	var skirmish_info := UiFactory.label("Custom skirmish — choose 0–4 co-op teammates against 1–5 AI opponents, any hero, lane, persona, and difficulty.", 13, UiTheme.MUTED)
	skirmish_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(skirmish_info)
	var skirmish_button := UiFactory.button("Skirmish Lobby", UiTheme.ACCENT, 48.0)
	skirmish_button.pressed.connect(func() -> void: skirmish_requested.emit())
	box.add_child(skirmish_button)
	box.add_child(UiFactory.separator())
	var campaign_info := UiFactory.label("Arena Conquest — 12-stage progression ladder. Unlock personas, face outnumbered sieges, and override any stage's team sizes.", 13, UiTheme.MUTED)
	campaign_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(campaign_info)
	var campaign_button := UiFactory.button("Campaign: Arena Conquest", UiTheme.GOLD, 48.0)
	campaign_button.pressed.connect(func() -> void: campaign_requested.emit())
	box.add_child(campaign_button)
	box.add_child(UiFactory.spacer(true))
	var controls_title := UiFactory.label("CONTROLS", 15, UiTheme.ACCENT)
	box.add_child(controls_title)
	var controls := UiFactory.label(
		"Classic MOBA: Right-click move/attack • Q/W/E/R skills • D spell • F recall • B shop\n" +
		"WASD Action: WASD move • Left-click attack • 1/2/3/4 skills • Q spell • E recall\n" +
		"Team: G group • V retreat • X attack ping • Alt+Click target • Z quick-buy\n" +
		"Camera: Space recenter • Middle-mouse drag • Wheel zoom • Edge pan\n" +
		"F1 toggles control scheme at any time.",
		12,
		UiTheme.MUTED,
	)
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(controls)
	return panel


func _on_hero_card_pressed(hero_id: StringName) -> void:
	_selected_hero_id = hero_id
	_select_hero_card(hero_id)
	_refresh_hero_info()
	hero_selected.emit(hero_id)


func _select_hero_card(hero_id: StringName) -> void:
	for button: Button in _hero_cards:
		var selected := StringName(str(button.get_meta("hero_id"))) == hero_id
		button.modulate = Color(1.0, 1.0, 1.0, 1.0) if selected else Color(0.72, 0.76, 0.84, 0.82)
		button.add_theme_stylebox_override(
			"normal",
			UiTheme.style_box(
				Color(0.16, 0.27, 0.38, 0.98) if selected else UiTheme.PANEL_RAISED,
				UiTheme.ACCENT if selected else UiTheme.BORDER,
				2 if selected else 1,
				8,
				10,
				8,
			),
		)


func _refresh_hero_info() -> void:
	var hero := HeroCatalog.get_by_id(_selected_hero_id)
	if hero == null:
		return
	_selected_hero_label.text = "%s — %s" % [hero.display_name, HeroRoles.display_name(hero.role)]
	var skills: PackedStringArray = []
	for ability: AbilityDefinition in hero.abilities:
		var ultimate_tag := " [ULT]" if ability.is_ultimate else ""
		skills.append("%s%s" % [ability.display_name, ultimate_tag])
	_hero_info_label.text = (
		"%s\n\nPassive — %s: %s\nSkills — %s\nRole lane: %s  •  Difficulty: %s" % [
			hero.lore,
			hero.passive.display_name if hero.passive != null else "None",
			hero.passive.description if hero.passive != null else "",
			" / ".join(skills),
			LaneTypes.display_name(hero.ai_lane_preference),
			"★".repeat(clampi(hero.difficulty, 1, 3)),
		]
	)


func _refresh_status() -> void:
	_mode_label.text = "Control: %s" % ControlModes.display_name(GameSettings.control_mode)
	if GameSettings.ollama_enabled:
		_ollama_status_label.text = "Strategy AI: %s @ %s (non-blocking, 2 workers, deterministic fallback armed)" % [
			GameSettings.ollama_model,
			GameSettings.ollama_url,
		]
		_ollama_status_label.add_theme_color_override("font_color", UiTheme.SUCCESS)
	else:
		_ollama_status_label.text = "Strategy AI: Ollama disabled — deterministic heuristic planner active"
		_ollama_status_label.add_theme_color_override("font_color", UiTheme.GOLD)


func _on_settings_changed() -> void:
	_refresh_status()
