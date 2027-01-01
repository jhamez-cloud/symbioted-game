class_name UiFactory
extends RefCounted


static func panel(bg: Color = UiTheme.PANEL, border: Color = UiTheme.BORDER_SOFT, padding: int = 14) -> PanelContainer:
	var container := PanelContainer.new()
	container.add_theme_stylebox_override("panel", UiTheme.style_box(bg, border, 1, 10, padding, padding))
	return container


static func label(text: String, font_size: int = 16, color: Color = UiTheme.TEXT, alignment: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var node := Label.new()
	node.text = text
	node.horizontal_alignment = alignment
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	return node


static func button(text: String, accent: Color = UiTheme.ACCENT, min_height: float = 40.0) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(0.0, min_height)
	node.add_theme_stylebox_override("hover", UiTheme.style_box(Color(accent.r * 0.18, accent.g * 0.22, accent.b * 0.28, 0.98), accent, 1, 8, 14, 9))
	node.add_theme_stylebox_override("pressed", UiTheme.style_box(Color(accent.r * 0.14, accent.g * 0.18, accent.b * 0.24, 1.0), accent, 2, 8, 14, 9))
	return node


static func vbox(separation: int = 10) -> VBoxContainer:
	var node := VBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	return node


static func hbox(separation: int = 10) -> HBoxContainer:
	var node := HBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	return node


static func margin(child: Control, left: int = 24, top: int = 24, right: int = 24, bottom: int = 24) -> MarginContainer:
	var container := MarginContainer.new()
	container.add_theme_constant_override("margin_left", left)
	container.add_theme_constant_override("margin_top", top)
	container.add_theme_constant_override("margin_right", right)
	container.add_theme_constant_override("margin_bottom", bottom)
	container.add_child(child)
	return container


static func spacer(expand: bool = true) -> Control:
	var node := Control.new()
	if expand:
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return node


static func scroll(min_height: float = 0.0) -> ScrollContainer:
	var node := ScrollContainer.new()
	node.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	node.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	if min_height > 0.0:
		node.custom_minimum_size = Vector2(0.0, min_height)
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return node


static func progress_bar(fill_color: Color, height: float = 14.0) -> ProgressBar:
	var node := ProgressBar.new()
	node.show_percentage = false
	node.custom_minimum_size = Vector2(0.0, height)
	node.max_value = 100.0
	node.add_theme_stylebox_override("background", UiTheme.style_box(Color(0.035, 0.055, 0.08, 0.96), UiTheme.BORDER_SOFT, 1, 4, 0, 0))
	node.add_theme_stylebox_override("fill", UiTheme.style_box(fill_color, Color.TRANSPARENT, 0, 4, 0, 0))
	return node


static func option_button(items: Array[Dictionary], selected_id: Variant = null) -> OptionButton:
	var node := OptionButton.new()
	node.custom_minimum_size = Vector2(0.0, 36.0)
	var selected_index := 0
	for index in range(items.size()):
		var item: Dictionary = items[index]
		node.add_item(str(item.get("label", "")))
		node.set_item_metadata(index, item.get("id"))
		if selected_id != null and item.get("id") == selected_id:
			selected_index = index
	if node.item_count > 0:
		node.select(selected_index)
	return node


static func separator() -> HSeparator:
	var line := HSeparator.new()
	line.add_theme_constant_override("separation", 8)
	return line
