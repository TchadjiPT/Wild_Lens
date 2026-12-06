class_name MapOverlay
extends CanvasLayer

@onready var _map_panel: PanelContainer = $CenterWrap/MapPanel
@onready var _title_lbl: Label = $CenterWrap/MapPanel/RootCol/HeaderRow/TitleLabel
@onready var _subtitle_lbl: Label = $CenterWrap/MapPanel/RootCol/HeaderRow/SubtitleLabel
@onready var _bearing_lbl: Label = $CenterWrap/MapPanel/RootCol/BodyRow/SideCol/StatusBox/StatusVBox/BearingLabel
@onready var _region_lbl: Label = $CenterWrap/MapPanel/RootCol/BodyRow/SideCol/StatusBox/StatusVBox/RegionLabel
@onready var _legend_hdr: Label = $CenterWrap/MapPanel/RootCol/BodyRow/SideCol/LegendHeader
@onready var _legend_body: Label = $CenterWrap/MapPanel/RootCol/BodyRow/SideCol/LegendBody
@onready var _story_btn: Button = $CenterWrap/MapPanel/RootCol/BodyRow/SideCol/StoryButton
@onready var _close_btn: Button = $CenterWrap/MapPanel/RootCol/BodyRow/SideCol/CloseButton
@onready var _map_canvas: MapCanvas = $CenterWrap/MapPanel/RootCol/BodyRow/ParchmentFrame/MapCanvas

var _flip_player: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	$CenterWrap.theme = UITheme.get_theme()
	_map_panel.add_theme_stylebox_override("panel", UITheme.make_parchment_style())

	var bold := UITheme.get_bold_font()
	var reg := UITheme.get_regular_font()
	var mono := UITheme.get_mono_font()
	var ink := Color(0.18, 0.14, 0.10)
	var muted := Color(0.36, 0.28, 0.20)

	_title_lbl.add_theme_font_override("font", bold)
	_title_lbl.add_theme_color_override("font_color", ink)
	_subtitle_lbl.add_theme_font_override("font", reg)
	_subtitle_lbl.add_theme_color_override("font_color", muted)
	_bearing_lbl.add_theme_font_override("font", mono)
	_bearing_lbl.add_theme_color_override("font_color", ink)
	_region_lbl.add_theme_font_override("font", bold)
	_region_lbl.add_theme_color_override("font_color", Color(0.20, 0.34, 0.18))
	_legend_hdr.add_theme_font_override("font", bold)
	_legend_hdr.add_theme_color_override("font_color", ink)
	_legend_body.add_theme_font_override("font", reg)
	_legend_body.add_theme_color_override("font_color", ink)

	var box_sb := StyleBoxFlat.new()
	box_sb.bg_color = Color(0.88, 0.82, 0.70, 0.92)
	box_sb.border_color = Color(0.45, 0.35, 0.22, 0.65)
	box_sb.set_border_width_all(1)
	box_sb.set_corner_radius_all(6)
	box_sb.set_content_margin_all(10)
	$CenterWrap/MapPanel/RootCol/BodyRow/SideCol/StatusBox.add_theme_stylebox_override("panel", box_sb)

	_close_btn.focus_mode = Control.FOCUS_NONE
	_story_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.pressed.connect(func(): GameState.set_map_open(false))
	_story_btn.pressed.connect(func(): GameState.set_story_open(true))

	_flip_player = AudioStreamPlayer.new()
	_flip_player.stream = load("res://assets/audio/sfx/journal_flip.wav")
	_flip_player.volume_db = -4.0
	add_child(_flip_player)

	GameState.map_toggled.connect(_on_map_toggled)


func _on_map_toggled(is_open: bool) -> void:
	visible = is_open
	if _flip_player != null and _flip_player.stream != null:
		_flip_player.play()
	if is_open:
		_refresh_readout()
		if _map_canvas != null:
			_map_canvas.queue_redraw()


func _refresh_readout() -> void:
	var deg := GameState.get_player_bearing_degrees()
	var card := GameState.get_player_cardinal()
	_bearing_lbl.text = "Bearing: %s (%03d°)\nWind: %s · %.0f kt" % [
		card, deg, GameState.get_wind_cardinal(), GameState.wind_speed_kts
	]

	var p := GameState.player_pos
	var zone := "Southern Camp Trail"
	if p.z > 40.0:
		zone = "Base Camp Ridge"
	elif Vector2(p.x - 19.5, p.z - 6.0).length() < 9.5:
		zone = "Wooden Footbridge"
	elif Vector2(p.x + 28.0, p.z + 14.0).length() < 16.0:
		zone = "Misty Bamboo Grove"
	elif Vector2(p.x + 4.0, p.z + 34.0).length() < 15.0:
		zone = "Ancient Banyan Sanctuary"
	elif Vector2(p.x - 38.0, p.z + 26.0).length() < 14.0:
		zone = "Lookout Ridge Tower"
	elif absf(p.x - ValleyTerrainData.get_stream_center_x(p.z)) < 11.0:
		zone = "Eastern Riverbank"
	elif Vector2(p.x - 2.0, p.z - 2.0).length() < 24.0:
		zone = "Sunlit Meadow"
	elif p.z < -25.0:
		zone = "Northern Deep Forest"
	_region_lbl.text = "Region: %s" % zone
