class_name UITheme
extends RefCounted

static var _cached_theme: Theme = null
static var _font_bold: FontVariation = null
static var _font_regular: FontVariation = null
static var _font_mono: FontVariation = null


static func _make_font(ttf_path: String) -> FontVariation:
	var fv := FontVariation.new()
	fv.base_font = load(ttf_path)
	fv.fallbacks = [
		load("res://assets/fonts/NotoSansSymbols2-Regular.ttf"),
		load("res://assets/fonts/NotoEmoji-Regular.ttf"),
	]
	return fv


static func get_bold_font() -> FontVariation:
	if _font_bold == null:
		_font_bold = _make_font("res://assets/fonts/Spectral-Bold.ttf")
	return _font_bold


static func get_regular_font() -> FontVariation:
	if _font_regular == null:
		_font_regular = _make_font("res://assets/fonts/Spectral-Regular.ttf")
	return _font_regular


static func get_mono_font() -> FontVariation:
	if _font_mono == null:
		_font_mono = _make_font("res://assets/fonts/SpaceMono-Regular.ttf")
	return _font_mono


static func get_theme() -> Theme:
	if _cached_theme != null:
		return _cached_theme

	var t := Theme.new()
	var reg := get_regular_font()
	var bold := get_bold_font()
	t.default_font = reg
	t.default_font_size = 16

	# Dark translucent field-HUD panel
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.06, 0.09, 0.07, 0.88)
	panel_sb.border_color = Color(0.82, 0.76, 0.58, 0.58)
	panel_sb.set_border_width_all(1)
	panel_sb.set_corner_radius_all(8)
	panel_sb.set_content_margin_all(12)
	t.set_stylebox("panel", "PanelContainer", panel_sb)

	# Warm parchment journal stylebox helper available via factory method
	# Buttons
	var btn_norm := StyleBoxFlat.new()
	btn_norm.bg_color = Color(0.18, 0.25, 0.19, 0.94)
	btn_norm.border_color = Color(0.80, 0.72, 0.48, 0.75)
	btn_norm.set_border_width_all(1)
	btn_norm.set_corner_radius_all(7)
	btn_norm.content_margin_left = 18
	btn_norm.content_margin_right = 18
	btn_norm.content_margin_top = 9
	btn_norm.content_margin_bottom = 9
	t.set_stylebox("normal", "Button", btn_norm)

	var btn_hover := btn_norm.duplicate()
	btn_hover.bg_color = Color(0.25, 0.35, 0.24, 0.98)
	btn_hover.border_color = Color(0.95, 0.84, 0.54, 0.95)
	t.set_stylebox("hover", "Button", btn_hover)

	var btn_pressed := btn_norm.duplicate()
	btn_pressed.bg_color = Color(0.14, 0.20, 0.15, 1.0)
	t.set_stylebox("pressed", "Button", btn_pressed)

	var btn_disabled := btn_norm.duplicate()
	btn_disabled.bg_color = Color(0.28, 0.29, 0.25, 0.65)
	btn_disabled.border_color = Color(0.45, 0.43, 0.36, 0.45)
	t.set_stylebox("disabled", "Button", btn_disabled)

	t.set_font("font", "Button", bold)
	t.set_font_size("font_size", "Button", 17)
	t.set_color("font_color", "Button", Color(0.96, 0.94, 0.88))
	t.set_color("font_hover_color", "Button", Color(1.0, 0.97, 0.86))
	t.set_color("font_disabled_color", "Button", Color(0.75, 0.74, 0.68, 0.88))

	# ProgressBars
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.05, 0.07, 0.06, 0.85)
	pb_bg.border_color = Color(0.65, 0.63, 0.52, 0.35)
	pb_bg.set_border_width_all(1)
	pb_bg.set_corner_radius_all(4)
	t.set_stylebox("background", "ProgressBar", pb_bg)

	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = Color(0.56, 0.76, 0.44, 0.95)
	pb_fill.set_corner_radius_all(3)
	t.set_stylebox("fill", "ProgressBar", pb_fill)

	t.set_color("font_color", "Label", Color(0.95, 0.94, 0.89))

	_cached_theme = t
	return t


static func make_parchment_style() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.93, 0.89, 0.79, 0.98)
	sb.border_color = Color(0.42, 0.31, 0.20, 0.90)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(22)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	sb.shadow_size = 14
	return sb


static func make_hud_card_style(bg_alpha: float = 0.78) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.11, 0.09, bg_alpha)
	sb.border_color = Color(0.80, 0.74, 0.56, 0.42)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb
