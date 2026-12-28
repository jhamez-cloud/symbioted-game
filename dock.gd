# Bottom-centre inventory dock. Keys 1-9 and 0, or the mouse wheel, select a slot.
extends CanvasLayer

const Actions := preload("res://actions.gd")
var inventory
var other # the fairy's inventory
var selected := 0
var row := HBoxContainer.new()
var info := Label.new()
var panels: Array[Panel] = []

func _ready() -> void:
	row.add_theme_constant_override("separation", 6)
	for i in 10:
		var panel := Panel.new()
		panel.custom_minimum_size = Vector2(52, 52)
		var icon := ColorRect.new()
		icon.position = Vector2(12, 10)
		icon.size = Vector2(28, 28)
		panel.add_child(icon)
		var text := Label.new()
		text.position = Vector2(5, 28)
		text.add_theme_font_size_override("font_size", 14)
		text.add_theme_constant_override("outline_size", 4)
		text.add_theme_color_override("font_outline_color", Color.BLACK)
		panel.add_child(text)
		row.add_child(panel)
		panels.append(panel)
	add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 16)
	info.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
	info.position.y -= 68
	add_child(info)

func held() -> String:
	var s = inventory.slots[selected]
	return "" if s == null else s.item

func _process(_delta: float) -> void:
	for i in 10:
		var s = inventory.slots[i]
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.05, 0.07, 0.12, 0.75)
		style.set_corner_radius_all(8)
		style.set_border_width_all(3 if i == selected else 1)
		style.border_color = Color("e8b53c") if i == selected else Color("1f4fb8")
		panels[i].add_theme_stylebox_override("panel", style)
		panels[i].get_child(0).visible = s != null
		panels[i].get_child(1).text = "" if s == null else str(s.count)
		if s != null:
			panels[i].get_child(0).color = Color(Actions.ITEMS[s.item])
	var mine: Array[String] = []
	for s in other.slots:
		if s != null:
			mine.append("%s x%d" % [s.item, s.count])
	info.text = "Holding: %s   [C] craft planks\nFairy: %s" % [held(), ", ".join(mine) if mine else "empty"]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode >= KEY_0 and event.keycode <= KEY_9:
		selected = posmod(event.keycode - KEY_1, 10)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			selected = posmod(selected - 1, 10)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			selected = posmod(selected + 1, 10)
