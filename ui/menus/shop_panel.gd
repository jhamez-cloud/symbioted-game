class_name ShopPanel
extends Control

signal closed
signal purchase_requested(item_id: StringName)
signal sell_requested(slot: int)

var hero: HeroUnit = null
var _category: int = ItemCategories.Category.PHYSICAL
var _category_buttons: Array[Button] = []
var _item_list: VBoxContainer = null
var _detail_name: Label = null
var _detail_description: Label = null
var _detail_bonuses: Label = null
var _detail_build: Label = null
var _detail_price: Label = null
var _buy_button: Button = null
var _slot_buttons: Array[Button] = []
var _gold_label: Label = null
var _selected_item_id: StringName = &""


func setup(hero_node: HeroUnit) -> void:
	hero = hero_node
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.62)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var outer := UiFactory.margin(_build_layout(), 48, 44, 48, 44)
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(outer)
	hero.gold_changed.connect(_on_gold_changed)
	hero.inventory_changed.connect(_on_inventory_changed)
	_refresh_all()
	var initial_items := ItemCatalog.get_by_category(_category)
	if not initial_items.is_empty():
		_select_item(initial_items[0].id)


func _build_layout() -> Control:
	var panel := UiFactory.panel(UiTheme.PANEL, UiTheme.BORDER, 18)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var root := UiFactory.vbox(12)
	panel.add_child(root)
	var header := UiFactory.hbox(10)
	header.add_child(UiFactory.label("ITEM SHOP", 26, UiTheme.TEXT))
	header.add_child(UiFactory.spacer(true))
	_gold_label = UiFactory.label("Gold: 0", 20, UiTheme.GOLD)
	header.add_child(_gold_label)
	var close_button := UiFactory.button("Close (B / Esc)", UiTheme.MUTED, 38.0)
	close_button.pressed.connect(_close)
	header.add_child(close_button)
	root.add_child(header)

	var categories := UiFactory.hbox(8)
	for category: int in ItemCategories.all():
		var button := UiFactory.button(ItemCategories.display_name(category), ItemCategories.accent_color(category), 38.0)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_category_pressed.bind(category))
		categories.add_child(button)
		_category_buttons.append(button)
	root.add_child(categories)

	var content := UiFactory.hbox(14)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(content)
	var list_panel := UiFactory.panel(UiTheme.PANEL_ALT, UiTheme.BORDER_SOFT, 10)
	list_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var scroll := UiFactory.scroll()
	_item_list = UiFactory.vbox(6)
	_item_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_item_list)
	list_panel.add_child(scroll)
	content.add_child(list_panel)
	content.add_child(_build_detail_panel())
	content.add_child(_build_inventory_panel())
	return panel


func _build_detail_panel() -> Control:
	var panel := UiFactory.panel(UiTheme.PANEL_ALT, UiTheme.BORDER_SOFT, 14)
	panel.custom_minimum_size = Vector2(310.0, 0.0)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box := UiFactory.vbox(8)
	panel.add_child(box)
	_detail_name = UiFactory.label("", 21, UiTheme.TEXT)
	_detail_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_detail_name)
	_detail_price = UiFactory.label("", 17, UiTheme.GOLD)
	box.add_child(_detail_price)
	_detail_description = UiFactory.label("", 13, UiTheme.MUTED)
	_detail_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_detail_description)
	box.add_child(UiFactory.separator())
	_detail_bonuses = UiFactory.label("", 13, UiTheme.SUCCESS)
	_detail_bonuses.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_detail_bonuses)
	_detail_build = UiFactory.label("", 12, UiTheme.ACCENT)
	_detail_build.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_detail_build)
	box.add_child(UiFactory.spacer(true))
	_buy_button = UiFactory.button("Buy", UiTheme.SUCCESS, 44.0)
	_buy_button.pressed.connect(_on_buy_pressed)
	box.add_child(_buy_button)
	return panel


func _build_inventory_panel() -> Control:
	var panel := UiFactory.panel(UiTheme.PANEL_ALT, UiTheme.BORDER_SOFT, 14)
	panel.custom_minimum_size = Vector2(250.0, 0.0)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var box := UiFactory.vbox(8)
	panel.add_child(box)
	box.add_child(UiFactory.label("YOUR 6 SLOTS", 15, UiTheme.ACCENT))
	box.add_child(UiFactory.label("Click a filled slot to sell it for 70% value.", 12, UiTheme.MUTED))
	for index in range(InventoryModel.MAX_SLOTS):
		var button := UiFactory.button("Empty", UiTheme.MUTED, 42.0)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_on_slot_pressed.bind(index))
		box.add_child(button)
		_slot_buttons.append(button)
	return panel


func _refresh_all() -> void:
	if hero == null:
		return
	_gold_label.text = "Gold: %d" % hero.inventory.gold
	_refresh_categories()
	_refresh_item_list()
	_refresh_inventory()
	if _selected_item_id != &"":
		_refresh_detail()


func _refresh_categories() -> void:
	for index in range(_category_buttons.size()):
		var category: int = ItemCategories.all()[index]
		var active := category == _category
		_category_buttons[index].modulate = Color.WHITE if active else Color(0.72, 0.76, 0.84, 0.85)


func _refresh_item_list() -> void:
	for child: Node in _item_list.get_children():
		_item_list.remove_child(child)
		child.queue_free()
	for item: ItemDefinition in ItemCatalog.get_by_category(_category):
		var summary := "%s  •  %d gold" % [item.get_bonus_summary(), hero.inventory.get_craft_plan(item.id).get("cost", item.cost)]
		var button := UiFactory.button("%s\n%s" % [item.display_name, summary], item.accent_color, 54.0)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 12)
		button.set_meta("item_id", item.id)
		button.pressed.connect(_on_item_pressed.bind(item.id))
		_item_list.add_child(button)
		if item.id == _selected_item_id:
			button.modulate = Color(1.0, 1.0, 1.0, 1.0)
		else:
			button.modulate = Color(0.88, 0.91, 0.96, 0.92)


func _refresh_detail() -> void:
	var item := ItemCatalog.get_by_id(_selected_item_id)
	if item == null:
		return
	var plan := hero.inventory.get_craft_plan(item.id)
	var cost := int(plan.get("cost", item.cost))
	_detail_name.text = item.display_name
	_detail_price.text = "%d gold" % cost
	_detail_description.text = item.description
	_detail_bonuses.text = item.get_bonus_summary()
	var build_parts: PackedStringArray = []
	for component_id: StringName in item.build_paths:
		var component := ItemCatalog.get_by_id(component_id)
		build_parts.append(component.display_name if component != null else String(component_id))
	if build_parts.is_empty():
		_detail_build.text = "Tier %d  •  No components required" % item.tier
	else:
		var uses_components := bool(plan.get("uses_components", false))
		_detail_build.text = "Builds from: %s\n%s" % [
			", ".join(build_parts),
			"Components owned — upgrade discount applied." if uses_components else "Components not owned — buying standalone price.",
		]
	_buy_button.text = "Upgrade — %d gold" % cost if bool(plan.get("uses_components", false)) else "Buy — %d gold" % cost
	_buy_button.disabled = not hero.inventory.can_buy(item.id)


func _refresh_inventory() -> void:
	var ids := hero.inventory.get_item_ids()
	for index in range(_slot_buttons.size()):
		var item_id := ids[index] if index < ids.size() else &""
		var button := _slot_buttons[index]
		if item_id == &"":
			button.text = "%d  Empty" % (index + 1)
			button.disabled = true
			button.modulate = Color(0.65, 0.70, 0.78, 0.8)
		else:
			var item := ItemCatalog.get_by_id(item_id)
			var sell_price := int(floor(float(item.cost) * 0.7)) if item != null else 0
			button.text = "%d  %s  (+%d)" % [index + 1, item.display_name if item != null else String(item_id), sell_price]
			button.disabled = false
			button.modulate = Color.WHITE


func _on_category_pressed(category: int) -> void:
	_category = category
	_refresh_categories()
	_refresh_item_list()
	var items := ItemCatalog.get_by_category(_category)
	if not items.is_empty():
		_select_item(items[0].id)


func _on_item_pressed(item_id: StringName) -> void:
	_select_item(item_id)


func _select_item(item_id: StringName) -> void:
	_selected_item_id = item_id
	_refresh_item_list()
	_refresh_detail()


func _on_buy_pressed() -> void:
	if _selected_item_id == &"":
		return
	if hero.inventory.buy_item(_selected_item_id):
		purchase_requested.emit(_selected_item_id)
		_refresh_all()


func _on_slot_pressed(slot: int) -> void:
	if hero.inventory.sell_item(slot):
		sell_requested.emit(slot)
		_refresh_all()


func _on_gold_changed(_amount: int) -> void:
	_refresh_all()


func _on_inventory_changed() -> void:
	_refresh_all()


func _close() -> void:
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_shop") or event.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()
