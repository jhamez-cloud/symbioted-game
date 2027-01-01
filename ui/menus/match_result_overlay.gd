class_name MatchResultOverlay
extends Control

signal rematch_requested
signal return_requested
signal next_stage_requested

var _summary: Dictionary = {}


func setup(summary: Dictionary, campaign_mode: bool) -> void:
	_summary = summary
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.74)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var winner := int(_summary.get("winner", TeamTypes.Team.BLUE))
	var victory := winner == TeamTypes.Team.BLUE
	var accent := UiTheme.SUCCESS if victory else UiTheme.DANGER
	var panel := UiFactory.panel(UiTheme.PANEL, accent, 24)
	panel.custom_minimum_size = Vector2(560.0, 0.0)
	center.add_child(panel)
	var box := UiFactory.vbox(12)
	panel.add_child(box)
	box.add_child(UiFactory.label("VICTORY" if victory else "DEFEAT", 38, accent, HORIZONTAL_ALIGNMENT_CENTER))
	var duration := float(_summary.get("duration", 0.0))
	var score := _summary.get("score", {}) as Dictionary
	var stats := _summary.get("player_stats", {}) as Dictionary
	box.add_child(UiFactory.label(
		"%s  •  Match time %02d:%02d" % [
			TeamTypes.display_name(winner),
			int(duration) / 60,
			int(duration) % 60,
		],
		16,
		UiTheme.TEXT,
		HORIZONTAL_ALIGNMENT_CENTER,
	))
	box.add_child(UiFactory.separator())
	var score_row := UiFactory.hbox(12)
	score_row.add_child(_stat_block("Kills", "%d — %d" % [int(score.get("blue_kills", 0)), int(score.get("red_kills", 0))]))
	score_row.add_child(_stat_block("Team Gold", "%d — %d" % [int(score.get("blue_gold", 0)), int(score.get("red_gold", 0))]))
	score_row.add_child(_stat_block("Your K / D / A", "%d / %d / %d" % [
		int(stats.get("kills", 0)),
		int(stats.get("deaths", 0)),
		int(stats.get("assists", 0)),
	]))
	box.add_child(score_row)
	if campaign_mode and victory:
		var stage_index := int(_summary.get("campaign_stage_index", -1))
		var stage := CampaignCatalog.get_stage(stage_index)
		if stage != null:
			box.add_child(UiFactory.label("Campaign reward: %s" % stage.reward_text, 14, UiTheme.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var buttons := UiFactory.hbox(10)
	if campaign_mode and victory:
		var next_button := UiFactory.button("Next Stage", UiTheme.GOLD, 46.0)
		next_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		next_button.pressed.connect(func() -> void: next_stage_requested.emit())
		buttons.add_child(next_button)
	var rematch := UiFactory.button("Rematch", UiTheme.ACCENT, 46.0)
	rematch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rematch.pressed.connect(func() -> void: rematch_requested.emit())
	buttons.add_child(rematch)
	var return_button := UiFactory.button("Campaign / Main Menu", UiTheme.MUTED, 46.0)
	return_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return_button.pressed.connect(func() -> void: return_requested.emit())
	buttons.add_child(return_button)
	box.add_child(buttons)


func _stat_block(title: String, value: String) -> Control:
	var panel := UiFactory.panel(UiTheme.PANEL_ALT, UiTheme.BORDER_SOFT, 10)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := UiFactory.vbox(3)
	box.add_child(UiFactory.label(title, 12, UiTheme.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	box.add_child(UiFactory.label(value, 17, UiTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	panel.add_child(box)
	return panel
