class_name HUDController
extends CanvasLayer

@onready var _root_margin: MarginContainer = $SafeMargin
@onready var _compass_needle: TextureRect = $SafeMargin/HudLayout/TopBar/LeftCluster/CompassCard/CompassRow/CompassHolder/CompassNeedle
@onready var _bearing_label: Label = $SafeMargin/HudLayout/TopBar/LeftCluster/CompassCard/CompassRow/CompassTextCol/BearingLabel
@onready var _map_hint_label: Label = $SafeMargin/HudLayout/TopBar/LeftCluster/CompassCard/CompassRow/CompassTextCol/MapHintLabel
@onready var _wind_arrow: TextureRect = $SafeMargin/HudLayout/TopBar/LeftCluster/WindCard/WindRow/WindArrowHolder/WindArrow
@onready var _wind_label: Label = $SafeMargin/HudLayout/TopBar/LeftCluster/WindCard/WindRow/WindTextCol/WindLabel
@onready var _scent_label: Label = $SafeMargin/HudLayout/TopBar/LeftCluster/WindCard/WindRow/WindTextCol/ScentLabel
@onready var _time_label: Label = $SafeMargin/HudLayout/TopBar/TimeCard/TimeCol/TimeLabel
@onready var _season_weather_label: Label = $SafeMargin/HudLayout/TopBar/TimeCard/TimeCol/SeasonWeatherLabel
@onready var _journal_badge: Label = $SafeMargin/HudLayout/TopBar/TimeCard/TimeCol/JournalCountLabel
@onready var _credits_badge: Label = $SafeMargin/HudLayout/TopBar/TimeCard/TimeCol/CreditsBadgeLabel
@onready var _lens_badge: Label = $SafeMargin/HudLayout/TopBar/TimeCard/TimeCol/LensBadgeLabel

@onready var _dispatch_card: PanelContainer = $SafeMargin/HudLayout/DispatchCard
@onready var _dispatch_pill: PanelContainer = $SafeMargin/HudLayout/DispatchPill
@onready var _dispatch_chapter_lbl: Label = $SafeMargin/HudLayout/DispatchCard/DispatchCol/DispatchHeaderRow/ChapterBadgeLabel
@onready var _dispatch_speaker_lbl: Label = $SafeMargin/HudLayout/DispatchCard/DispatchCol/DispatchSpeaker
@onready var _dispatch_msg_lbl: Label = $SafeMargin/HudLayout/DispatchCard/DispatchCol/DispatchMessage
@onready var _obj1_lbl: Label = $SafeMargin/HudLayout/DispatchCard/DispatchCol/Obj1Label
@onready var _obj2_lbl: Label = $SafeMargin/HudLayout/DispatchCard/DispatchCol/Obj2Label
@onready var _obj3_lbl: Label = $SafeMargin/HudLayout/DispatchCard/DispatchCol/Obj3Label

@onready var _stamina_bar: ProgressBar = $SafeMargin/HudLayout/BottomBar/StatusCard/StatusCol/StaminaRow/StaminaBar
@onready var _noise_bar: ProgressBar = $SafeMargin/HudLayout/BottomBar/StatusCard/StatusCol/NoiseRow/NoiseBar
@onready var _stealth_label: Label = $SafeMargin/HudLayout/BottomBar/StatusCard/StatusCol/StealthLabel
@onready var _controls_label: Label = $SafeMargin/HudLayout/BottomBar/ControlsCard/ControlsLabel

@onready var _interact_pill: PanelContainer = $SafeMargin/HudLayout/InteractPill
@onready var _interact_label: Label = $SafeMargin/HudLayout/InteractPill/InteractLabel
@onready var _crosshair_dot: CrosshairDot = $SafeMargin/HudLayout/CrosshairDot
@onready var _context_pill: PanelContainer = $SafeMargin/HudLayout/ContextPill
@onready var _context_label: Label = $SafeMargin/HudLayout/ContextPill/ContextRow/ContextLabel

@onready var _grade_card: PanelContainer = $SafeMargin/HudLayout/PhotoGradeCard
@onready var _grade_thumb: TextureRect = $SafeMargin/HudLayout/PhotoGradeCard/GradeCol/HeaderRow/ThumbFrame/GradeThumb
@onready var _grade_rank: Label = $SafeMargin/HudLayout/PhotoGradeCard/GradeCol/HeaderRow/TitleCol/RankScoreLabel
@onready var _grade_behavior: Label = $SafeMargin/HudLayout/PhotoGradeCard/GradeCol/HeaderRow/TitleCol/BehaviorLabel
@onready var _grade_unlock: Label = $SafeMargin/HudLayout/PhotoGradeCard/GradeCol/UnlockBanner
@onready var _grade_breakdown: Label = $SafeMargin/HudLayout/PhotoGradeCard/GradeCol/BreakdownLabel
@onready var _grade_feedback: Label = $SafeMargin/HudLayout/PhotoGradeCard/GradeCol/FeedbackLabel

@onready var _viewfinder_layer: CanvasLayer = $ViewfinderLayer
@onready var _lens_shader_rect: ColorRect = $ViewfinderLayer/LensShaderRect
@onready var _vf_focus_bracket: Control = $ViewfinderLayer/ViewfinderRoot/CenterReticle
@onready var _vf_zoom_label: Label = $ViewfinderLayer/ViewfinderRoot/TopTelemetry/ZoomLabel
@onready var _vf_focus_label: Label = $ViewfinderLayer/ViewfinderRoot/TopTelemetry/FocusLabel
@onready var _vf_light_label: Label = $ViewfinderLayer/ViewfinderRoot/TopTelemetry/LightLabel
@onready var _vf_hint_label: Label = $ViewfinderLayer/ViewfinderRoot/BottomTelemetry
@onready var _shutter_flash: ColorRect = $ViewfinderLayer/ShutterFlash

@onready var _top_bar: Control = $SafeMargin/HudLayout/TopBar
@onready var _bottom_bar: Control = $SafeMargin/HudLayout/BottomBar

var _grade_hide_timer: float = 0.0
var _flash_alpha: float = 0.0
var _context_clear_timer: float = 0.0
var _suppress_for_capture: bool = false
var _text_refresh_accum: float = 0.0
var _last_bearing_txt: String = ""
var _last_wind_txt: String = ""
var _last_scent_txt: String = ""
var _last_time_txt: String = ""
var _last_weather_txt: String = ""
var _last_stealth_txt: String = ""
var _last_vf_zoom_txt: String = ""
var _last_vf_focus_txt: String = ""
var _last_vf_light_txt: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("hud_controller")
	_root_margin.theme = UITheme.get_theme()
	_grade_card.visible = false
	_context_pill.visible = false
	_interact_pill.visible = false
	_viewfinder_layer.visible = false
	_shutter_flash.color = Color(1.0, 1.0, 1.0, 0.0)

	_apply_typography()

	if _lens_shader_rect != null:
		var lmat := ShaderMaterial.new()
		lmat.shader = load("res://shaders/viewfinder_lens.gdshader")
		_lens_shader_rect.material = lmat

	GameState.photo_graded.connect(_on_photo_graded)
	GameState.journal_updated.connect(_refresh_journal_badge)
	GameState.inventory_updated.connect(_refresh_credits_and_lens)
	GameState.context_hint_changed.connect(_on_context_hint)
	GameState.nearby_interactable_changed.connect(_on_interactable_changed)
	GameState.journal_toggled.connect(func(_o: bool): _update_hud_visibility())
	GameState.map_toggled.connect(func(_o: bool): _update_hud_visibility())
	GameState.story_toggled.connect(func(_o: bool): _update_hud_visibility())
	GameState.inventory_toggled.connect(func(_o: bool): _update_hud_visibility())
	GameState.npc_toggled.connect(func(_o: bool, _id: String): _update_hud_visibility())
	GameState.pause_toggled.connect(func(_p: bool): _update_hud_visibility())
	GameState.chapter_progress_updated.connect(_refresh_dispatch_tracker)
	GameState.upgrade_unlocked.connect(_on_upgrade_unlocked)
	GameState.game_started.connect(_update_hud_visibility)

	_refresh_journal_badge()
	_refresh_credits_and_lens()
	_refresh_dispatch_tracker()
	_update_hud_visibility()


func _update_hud_visibility() -> void:
	var active := GameState.has_entered_valley and not GameState.is_any_modal_open()
	visible = active
	_root_margin.visible = active
	if not active:
		_viewfinder_layer.visible = false
		if _crosshair_dot != null:
			_crosshair_dot.visible = false
	else:
		_refresh_dispatch_tracker()
		_refresh_credits_and_lens()


func set_capture_suppression(suppress: bool) -> void:
	_suppress_for_capture = suppress
	if suppress:
		_top_bar.visible = false
		_bottom_bar.visible = false
		_dispatch_card.visible = false
		_dispatch_pill.visible = false
		_context_pill.visible = false
		_interact_pill.visible = false
		if _crosshair_dot != null:
			_crosshair_dot.visible = false
		_grade_card.visible = false
		_viewfinder_layer.visible = false
	else:
		_update_hud_visibility()


func _apply_typography() -> void:
	var bold := UITheme.get_bold_font()
	var reg := UITheme.get_regular_font()
	var mono := UITheme.get_mono_font()
	_bearing_label.add_theme_font_override("font", mono)
	_map_hint_label.add_theme_font_override("font", bold)
	_wind_label.add_theme_font_override("font", bold)
	_time_label.add_theme_font_override("font", mono)
	_season_weather_label.add_theme_font_override("font", bold)
	_journal_badge.add_theme_font_override("font", bold)
	_credits_badge.add_theme_font_override("font", mono)
	_lens_badge.add_theme_font_override("font", mono)
	_dispatch_chapter_lbl.add_theme_font_override("font", bold)
	_dispatch_speaker_lbl.add_theme_font_override("font", bold)
	_dispatch_msg_lbl.add_theme_font_override("font", reg)
	_obj1_lbl.add_theme_font_override("font", bold)
	_obj2_lbl.add_theme_font_override("font", bold)
	_obj3_lbl.add_theme_font_override("font", bold)
	_stealth_label.add_theme_font_override("font", bold)
	_interact_label.add_theme_font_override("font", bold)
	_grade_rank.add_theme_font_override("font", bold)
	_grade_behavior.add_theme_font_override("font", bold)
	_grade_unlock.add_theme_font_override("font", bold)
	_vf_zoom_label.add_theme_font_override("font", mono)
	_vf_focus_label.add_theme_font_override("font", mono)
	_vf_light_label.add_theme_font_override("font", mono)
	_vf_hint_label.add_theme_font_override("font", mono)

	for lbl in [
		_bearing_label, _map_hint_label, _wind_label, _scent_label,
		_time_label, _season_weather_label, _credits_badge, _lens_badge,
		_dispatch_chapter_lbl, _dispatch_speaker_lbl, _dispatch_msg_lbl,
		_obj1_lbl, _obj2_lbl, _obj3_lbl, _interact_label,
		_stealth_label, _vf_zoom_label, _vf_focus_label, _vf_light_label, _vf_hint_label
	]:
		lbl.add_theme_constant_override("outline_size", 2)
		lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.88))


func _process(delta: float) -> void:
	if _suppress_for_capture or not visible:
		return

	var aiming := GameState.is_aiming
	_top_bar.visible = not aiming
	_bottom_bar.visible = not aiming
	_dispatch_card.visible = not aiming and GameState.is_tracker_visible
	_dispatch_pill.visible = not aiming and not GameState.is_tracker_visible

	var prompt := GameState.get_current_interact_prompt()
	_interact_pill.visible = not aiming and (prompt != "")
	if prompt != "" and _interact_label.text != prompt:
		_interact_label.text = prompt

	if _crosshair_dot != null:
		_crosshair_dot.visible = not aiming
		_crosshair_dot.set_highlighted(GameState.is_aiming_at_interactable)

	if not aiming:
		if _compass_needle != null:
			_compass_needle.pivot_offset = _compass_needle.size * 0.5
			_compass_needle.rotation = GameState.player_yaw
		var wind_world_angle := atan2(GameState.wind_dir.x, -GameState.wind_dir.z)
		_wind_arrow.pivot_offset = _wind_arrow.size * 0.5
		_wind_arrow.rotation = wind_world_angle + GameState.player_yaw

		_stamina_bar.value = GameState.player_stamina
		_stamina_bar.modulate = Color(0.95, 0.48, 0.35) if GameState.player_exhausted else Color(1, 1, 1)
		_noise_bar.value = GameState.player_noise * 100.0

		_text_refresh_accum += delta
		if _text_refresh_accum >= 0.08:
			_text_refresh_accum = 0.0
			_refresh_hud_text_labels()

	_viewfinder_layer.visible = aiming
	if aiming:
		var focus_pct := int(round(GameState.camera_focus * 100.0))
		var max_mm := int(round(GameState.get_max_zoom_mm()))
		var tele_tag := " [300mm PRIME]" if max_mm >= 300 else (" [200mm TELEPHOTO]" if max_mm >= 200 else "")
		var z_txt := "LENS %dmm / %dmm%s" % [int(round(GameState.camera_zoom_mm)), max_mm, tele_tag]
		if z_txt != _last_vf_zoom_txt:
			_last_vf_zoom_txt = z_txt
			_vf_zoom_label.text = z_txt
		var f_txt := "FOCUS %d%%%s" % [focus_pct, " [LOCKED]" if focus_pct >= 85 else ""]
		if f_txt != _last_vf_focus_txt:
			_last_vf_focus_txt = f_txt
			_vf_focus_label.text = f_txt
		var l_txt := GameState.get_lighting_label().to_upper()
		if l_txt != _last_vf_light_txt:
			_last_vf_light_txt = l_txt
			_vf_light_label.text = l_txt
		if _lens_shader_rect != null and _lens_shader_rect.material is ShaderMaterial:
			var lmat := _lens_shader_rect.material as ShaderMaterial
			lmat.set_shader_parameter("focus_quality", GameState.camera_focus)
			lmat.set_shader_parameter("zoom_norm", clampf((GameState.camera_zoom_mm - 35.0) / 265.0, 0.0, 1.0))
		if focus_pct >= 85:
			_vf_focus_label.modulate = Color(0.55, 0.96, 0.62)
			_vf_focus_bracket.modulate = Color(0.55, 0.96, 0.62, 0.92)
		else:
			_vf_focus_label.modulate = Color(0.96, 0.88, 0.62)
			_vf_focus_bracket.modulate = Color(1.0, 1.0, 1.0, 0.72)

	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 5.2)
		_shutter_flash.color = Color(1.0, 0.99, 0.95, _flash_alpha)

	if _grade_hide_timer > 0.0:
		_grade_hide_timer -= delta
		if _grade_hide_timer <= 0.0:
			_grade_card.visible = false

	if _context_clear_timer > 0.0:
		_context_clear_timer -= delta
		if _context_clear_timer <= 0.0:
			_context_pill.visible = false


func _refresh_hud_text_labels() -> void:
	var b_txt := "Heading: %s · %03d°" % [GameState.get_player_cardinal(), GameState.get_player_bearing_degrees()]
	if b_txt != _last_bearing_txt:
		_last_bearing_txt = b_txt
		_bearing_label.text = b_txt

	var w_txt := "Wind: %s · %.0f kt" % [GameState.get_wind_cardinal(), GameState.wind_speed_kts]
	if w_txt != _last_wind_txt:
		_last_wind_txt = w_txt
		_wind_label.text = w_txt

	var scent_rel := GameState.get_player_wind_relation_to_meadow()
	var s_txt := "Scent: %s" % scent_rel
	if s_txt != _last_scent_txt:
		_last_scent_txt = s_txt
		_scent_label.text = s_txt
		if scent_rel.begins_with("UPWIND"):
			_scent_label.modulate = Color(0.98, 0.62, 0.42)
		elif scent_rel.begins_with("DOWNWIND") or scent_rel.begins_with("MASKED"):
			_scent_label.modulate = Color(0.62, 0.94, 0.64)
		else:
			_scent_label.modulate = Color(0.92, 0.88, 0.68)

	var t_txt := "Day %d · %s · %s" % [GameState.day_count, GameState.get_time_string(), GameState.get_time_phase_label()]
	if t_txt != _last_time_txt:
		_last_time_txt = t_txt
		_time_label.text = t_txt

	var sw_txt := "%s · %s" % [GameState.get_season_label(), GameState.get_weather_label()]
	if sw_txt != _last_weather_txt:
		_last_weather_txt = sw_txt
		_season_weather_label.text = sw_txt
		if GameState.rain_intensity > 0.25:
			_season_weather_label.modulate = Color(0.68, 0.88, 0.98)
		elif GameState.current_weather == GameState.WeatherState.MIST:
			_season_weather_label.modulate = Color(0.84, 0.92, 0.88)
		elif GameState.current_season == GameState.Season.DRY:
			_season_weather_label.modulate = Color(0.98, 0.88, 0.64)
		else:
			_season_weather_label.modulate = Color(0.82, 0.94, 0.78)

	var stance := "Standing"
	var st_col := Color(0.95, 0.92, 0.84)
	if GameState.player_crouched and GameState.player_in_grass:
		stance = "Hidden in Tall Grass"
		st_col = Color(0.58, 0.95, 0.62)
	elif GameState.player_crouched:
		stance = "Crouched (Low Profile)"
		st_col = Color(0.84, 0.94, 0.66)
	elif GameState.player_in_grass:
		stance = "In Tall Grass (Crouch to Hide)"
		st_col = Color(0.95, 0.88, 0.56)
	var cam_view := "3rd-Person" if GameState.is_third_person else "1st-Person"
	var st_txt := "%s · %s" % [stance, cam_view]
	if st_txt != _last_stealth_txt:
		_last_stealth_txt = st_txt
		_stealth_label.text = st_txt
		_stealth_label.modulate = st_col


func trigger_shutter_flash() -> void:
	_flash_alpha = 0.75


func _on_interactable_changed(prompt: String) -> void:
	_interact_label.text = prompt
	_interact_pill.visible = prompt != "" and not GameState.is_aiming and GameState.has_entered_valley


func _on_photo_graded(result: Dictionary) -> void:
	_grade_card.visible = true
	_grade_hide_timer = 6.0

	var bkey := str(result.get("behavior_key", ""))
	var thumb_tex: Texture2D = null
	if bkey != "" and GameState.journal_behaviors.has(bkey):
		thumb_tex = GameState.journal_behaviors[bkey].get("texture")
	_grade_thumb.texture = thumb_tex if thumb_tex != null else load("res://assets/ui/deer_sketch.png")

	if not result.get("has_subject", false):
		_grade_rank.text = "No Subject"
		_grade_behavior.text = "Empty Frame"
		_grade_unlock.visible = false
		_grade_breakdown.text = "Clarity 0 · Behavior 0 · Comp 0 · Ethics 0"
		_grade_feedback.text = str(result.get("feedback", ""))
		return

	_grade_rank.text = "Grade %s · %d / 100" % [str(result.get("rank", "C")), int(result.get("total", 0))]
	_grade_behavior.text = "%s · %s (%.0fm)" % [str(result.get("species_name", "")), str(result.get("behavior_label", "")), float(result.get("distance_m", 0.0))]

	if result.get("newly_unlocked", false):
		_grade_unlock.visible = true
		_grade_unlock.text = "★ NEW JOURNAL ENTRY! (+%d Cr Value)" % int(result.get("credit_value", 20))
	elif result.get("new_best", false):
		_grade_unlock.visible = true
		_grade_unlock.text = "★ NEW BEST SHOT! (+%d Cr Value)" % int(result.get("credit_value", 20))
	else:
		_grade_unlock.visible = true
		_grade_unlock.text = "Film Saved · Trade Value: %d Cr" % int(result.get("credit_value", 20))

	_grade_breakdown.text = "Clarity %d/35 · Behavior %d/25 · Comp %d/25 · Ethics %d/15" % [
		int(result.get("clarity", 0)),
		int(result.get("behavior", 0)),
		int(result.get("composition", 0)),
		int(result.get("ethics", 0)),
	]
	_grade_feedback.text = str(result.get("feedback", ""))


func _refresh_journal_badge() -> void:
	var unlocked := GameState.get_unlocked_behavior_count()
	var total := GameState.get_total_journal_count()
	_journal_badge.text = "Journal: %d / %d Entries · [J]" % [unlocked, total]


func _refresh_credits_and_lens() -> void:
	_credits_badge.text = "Credits: %d Cr · Bag [E]" % GameState.research_credits
	var max_mm := int(round(GameState.get_max_zoom_mm()))
	if max_mm >= 300:
		_lens_badge.text = "Lens: 300mm Prime ★"
		_lens_badge.modulate = Color(0.98, 0.86, 0.44, 1.0)
	elif max_mm >= 200:
		_lens_badge.text = "Lens: 200mm Telephoto ★"
		_lens_badge.modulate = Color(0.98, 0.86, 0.44, 1.0)
	else:
		_lens_badge.text = "Lens: 35–110mm Standard"
		_lens_badge.modulate = Color(0.80, 0.90, 0.82, 0.96)


func _refresh_dispatch_tracker() -> void:
	var disp := GameState.get_current_dispatch()
	var ch_idx := clampi(GameState.current_chapter_id - 1, 0, maxi(0, GameState.chapters.size() - 1))
	var ch_title := "CH. %d" % GameState.current_chapter_id
	if GameState.chapters.size() > ch_idx:
		ch_title = str(GameState.chapters[ch_idx].get("title", ch_title)).to_upper()
	if bool(GameState.ch_flags.get("ch5_completed", false)):
		ch_title = "EXPEDITION COMPLETE ★"
	_dispatch_chapter_lbl.text = ch_title
	_dispatch_speaker_lbl.text = str(disp.get("speaker", "Dr. Maya Lin"))
	_dispatch_msg_lbl.text = str(disp.get("message", ""))

	var done_col := Color(0.60, 0.95, 0.64, 1.0)
	var todo_col := Color(0.94, 0.92, 0.85, 0.98)
	var objs := GameState.get_chapter_objectives_list(GameState.current_chapter_id)
	var lbls := [_obj1_lbl, _obj2_lbl, _obj3_lbl]
	for i in range(3):
		if i < objs.size():
			lbls[i].visible = true
			var done := bool(objs[i].get("done", false))
			lbls[i].text = "%s %d. %s" % ["✓" if done else "○", i + 1, str(objs[i].get("text", ""))]
			lbls[i].modulate = done_col if done else todo_col
		else:
			lbls[i].visible = false

	_refresh_credits_and_lens()


func _on_upgrade_unlocked(_upgrade_id: String) -> void:
	_refresh_dispatch_tracker()


func _on_context_hint(text: String) -> void:
	if text == "":
		_context_pill.visible = false
		_context_clear_timer = 0.0
	else:
		_context_label.text = text
		_context_pill.visible = true
		_context_clear_timer = 5.5
