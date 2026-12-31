class_name CalloutFeed
extends VBoxContainer

const MAX_ENTRIES := 6


func setup() -> void:
	add_theme_constant_override("separation", 4)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(360.0, 0.0)


func add_callout(speaker: String, message: String) -> void:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", UiTheme.style_box(Color(0.035, 0.055, 0.085, 0.82), UiTheme.BORDER_SOFT, 1, 6, 9, 5))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var text := UiFactory.label("%s: %s" % [speaker, message], 12, UiTheme.TEXT)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text)
	add_child(row)
	while get_child_count() > MAX_ENTRIES:
		var oldest := get_child(0)
		remove_child(oldest)
		oldest.queue_free()
	get_tree().create_timer(7.0).timeout.connect(func() -> void:
		if is_instance_valid(row) and row.is_inside_tree():
			row.queue_free()
	)
