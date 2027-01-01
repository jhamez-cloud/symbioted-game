class_name TeamSlotRow
extends PanelContainer

var slot: TeamSlotConfig = null
var model: TeamBuilderModel = null
var is_ally: bool = false
var _on_changed: Callable = Callable()
var _hero_option: OptionButton = null
var _lane_option: OptionButton = null
var _persona_option: OptionButton = null
var _difficulty_option: OptionButton = null


func setup(
	slot_index: int,
	slot_config: TeamSlotConfig,
	ally: bool,
	builder_model: TeamBuilderModel,
	on_changed: Callable,
) -> void:
	slot = slot_config
	model = builder_model
	is_ally = ally
	_on_changed = on_changed
	add_theme_stylebox_override("panel", UiTheme.style_box(UiTheme.PANEL_ALT, UiTheme.BORDER_SOFT, 1, 8, 10, 8))
	var row := UiFactory.hbox(8)
	add_child(row)
	var label_text := ("Ally %d" % (slot_index + 1)) if is_ally else ("Enemy %d" % (slot_index + 1))
	var label := UiFactory.label(label_text, 14, UiTheme.GOLD if not is_ally else UiTheme.ACCENT)
	label.custom_minimum_size = Vector2(74.0, 0.0)
	row.add_child(label)
	_hero_option = UiFactory.option_button(model.get_hero_options(), slot.hero_id)
	_hero_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_option.tooltip_text = "Choose this slot's hero."
	_hero_option.item_selected.connect(_on_hero_selected)
	row.add_child(_hero_option)
	_lane_option = UiFactory.option_button(model.get_lane_options(), slot.lane)
	_lane_option.custom_minimum_size = Vector2(150.0, 36.0)
	_lane_option.tooltip_text = "Assign a starting lane."
	_lane_option.item_selected.connect(_on_lane_selected)
	row.add_child(_lane_option)
	_persona_option = UiFactory.option_button(model.get_persona_options(is_ally), slot.persona_id)
	_persona_option.custom_minimum_size = Vector2(185.0, 36.0)
	_persona_option.tooltip_text = "AI persona and macro preference."
	_persona_option.item_selected.connect(_on_persona_selected)
	row.add_child(_persona_option)
	_difficulty_option = UiFactory.option_button(model.get_difficulty_options(), slot.difficulty)
	_difficulty_option.custom_minimum_size = Vector2(118.0, 36.0)
	_difficulty_option.tooltip_text = "AI reaction speed and decision quality."
	_difficulty_option.item_selected.connect(_on_difficulty_selected)
	row.add_child(_difficulty_option)
	_refresh_selected_values()


func refresh_options() -> void:
	if model == null or slot == null:
		return
	_rebuild_option(_hero_option, model.get_hero_options(), slot.hero_id)
	_rebuild_option(_lane_option, model.get_lane_options(), slot.lane)
	_rebuild_option(_persona_option, model.get_persona_options(is_ally), slot.persona_id)
	_rebuild_option(_difficulty_option, model.get_difficulty_options(), slot.difficulty)


func _refresh_selected_values() -> void:
	_select_by_metadata(_hero_option, slot.hero_id)
	_select_by_metadata(_lane_option, slot.lane)
	_select_by_metadata(_persona_option, slot.persona_id)
	_select_by_metadata(_difficulty_option, slot.difficulty)


func _rebuild_option(option: OptionButton, items: Array[Dictionary], selected: Variant) -> void:
	if option == null:
		return
	option.clear()
	for item: Dictionary in items:
		var index := option.item_count
		option.add_item(str(item.get("label", "")))
		option.set_item_metadata(index, item.get("id"))
	_select_by_metadata(option, selected)


func _select_by_metadata(option: OptionButton, selected: Variant) -> void:
	if option == null or option.item_count == 0:
		return
	for index in range(option.item_count):
		if option.get_item_metadata(index) == selected:
			option.select(index)
			return
	option.select(0)


func _on_hero_selected(index: int) -> void:
	if slot == null or _hero_option == null:
		return
	slot.hero_id = StringName(str(_hero_option.get_item_metadata(index)))
	_notify_changed()


func _on_lane_selected(index: int) -> void:
	if slot == null or _lane_option == null:
		return
	slot.lane = int(_lane_option.get_item_metadata(index))
	_notify_changed()


func _on_persona_selected(index: int) -> void:
	if slot == null or _persona_option == null:
		return
	slot.persona_id = StringName(str(_persona_option.get_item_metadata(index)))
	_notify_changed()


func _on_difficulty_selected(index: int) -> void:
	if slot == null or _difficulty_option == null:
		return
	slot.difficulty = int(_difficulty_option.get_item_metadata(index))
	_notify_changed()


func _notify_changed() -> void:
	if _on_changed.is_valid():
		_on_changed.call()
