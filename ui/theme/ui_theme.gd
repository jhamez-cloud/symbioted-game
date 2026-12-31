class_name UiTheme
extends RefCounted

const BG := Color(0.025, 0.04, 0.065, 1.0)
const PANEL := Color(0.06, 0.09, 0.14, 0.96)
const PANEL_ALT := Color(0.09, 0.13, 0.19, 0.96)
const PANEL_RAISED := Color(0.12, 0.17, 0.24, 0.98)
const BORDER := Color(0.18, 0.29, 0.42, 1.0)
const BORDER_SOFT := Color(0.14, 0.22, 0.32, 1.0)
const TEXT := Color(0.91, 0.95, 1.0, 1.0)
const MUTED := Color(0.62, 0.72, 0.84, 1.0)
const ACCENT := Color(0.30, 0.78, 1.0, 1.0)
const GOLD := Color(1.0, 0.78, 0.32, 1.0)
const DANGER := Color(1.0, 0.34, 0.40, 1.0)
const SUCCESS := Color(0.40, 0.92, 0.64, 1.0)
const MAGIC := Color(0.66, 0.45, 1.0, 1.0)


static func make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 16
	theme.set_color("font_color", "Label", TEXT)
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_pressed_color", "Button", Color.WHITE)
	theme.set_color("font_disabled_color", "Button", Color(0.45, 0.52, 0.62, 0.7))
	theme.set_color("font_color", "CheckBox", TEXT)
	theme.set_color("font_color", "CheckButton", TEXT)
	theme.set_color("font_color", "OptionButton", TEXT)
	theme.set_stylebox("normal", "Button", style_box(PANEL_RAISED, BORDER, 1, 8, 14, 9))
	theme.set_stylebox("hover", "Button", style_box(Color(0.17, 0.25, 0.35, 0.98), ACCENT, 1, 8, 14, 9))
	theme.set_stylebox("pressed", "Button", style_box(Color(0.10, 0.20, 0.30, 1.0), ACCENT, 2, 8, 14, 9))
	theme.set_stylebox("disabled", "Button", style_box(Color(0.07, 0.10, 0.14, 0.8), BORDER_SOFT, 1, 8, 14, 9))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_stylebox("normal", "OptionButton", style_box(PANEL_RAISED, BORDER, 1, 7, 12, 8))
	theme.set_stylebox("hover", "OptionButton", style_box(Color(0.17, 0.25, 0.35, 0.98), ACCENT, 1, 7, 12, 8))
	theme.set_stylebox("pressed", "OptionButton", style_box(Color(0.10, 0.20, 0.30, 1.0), ACCENT, 1, 7, 12, 8))
	theme.set_stylebox("normal", "LineEdit", style_box(Color(0.04, 0.07, 0.11, 0.98), BORDER, 1, 6, 10, 8))
	theme.set_stylebox("focus", "LineEdit", style_box(Color(0.04, 0.07, 0.11, 0.98), ACCENT, 2, 6, 10, 8))
	theme.set_stylebox("panel", "PanelContainer", style_box(PANEL, BORDER_SOFT, 1, 10, 14, 14))
	theme.set_stylebox("panel", "Panel", style_box(PANEL, BORDER_SOFT, 1, 10, 14, 14))
	theme.set_stylebox("background", "ProgressBar", style_box(Color(0.04, 0.06, 0.09, 0.95), BORDER_SOFT, 1, 4, 0, 0))
	theme.set_stylebox("fill", "ProgressBar", style_box(ACCENT, Color.TRANSPARENT, 0, 4, 0, 0))
	theme.set_constant("separation", "VBoxContainer", 10)
	theme.set_constant("separation", "HBoxContainer", 10)
	return theme


static func style_box(
	bg: Color,
	border: Color = Color.TRANSPARENT,
	border_width: int = 1,
	radius: int = 8,
	padding_x: int = 12,
	padding_y: int = 8,
) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.border_width_left = border_width
	box.border_width_top = border_width
	box.border_width_right = border_width
	box.border_width_bottom = border_width
	box.corner_radius_top_left = radius
	box.corner_radius_top_right = radius
	box.corner_radius_bottom_left = radius
	box.corner_radius_bottom_right = radius
	box.content_margin_left = padding_x
	box.content_margin_right = padding_x
	box.content_margin_top = padding_y
	box.content_margin_bottom = padding_y
	return box


static func with_alpha(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, alpha)
