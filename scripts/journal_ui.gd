class_name JournalUI
extends CanvasLayer

@onready var _book_panel: PanelContainer = $CenterWrap/BookPanel
@onready var _title_lbl: Label = $CenterWrap/BookPanel/BookColumns/LeftPage/SpeciesTitle
@onready var _latin_lbl: Label = $CenterWrap/BookPanel/BookColumns/LeftPage/LatinName
@onready var _stats_lbl: Label = $CenterWrap/BookPanel/BookColumns/LeftPage/StatsSummary
@onready var _habitat_lbl: Label = $CenterWrap/BookPanel/BookColumns/LeftPage/HabitatNotes
@onready var _right_hdr: Label = $CenterWrap/BookPanel/BookColumns/RightPage/BehaviorsHeader
@onready var _beh_list: VBoxContainer = $CenterWrap/BookPanel/BookColumns/RightPage/BehaviorScroll/BehaviorList
@onready var _notes_hdr: Label = $CenterWrap/BookPanel/BookColumns/RightPage/NotesHeader
@onready var _notes_edit: TextEdit = $CenterWrap/BookPanel/BookColumns/RightPage/NotesEdit
@onready var _close_btn: Button = $CenterWrap/BookPanel/BookColumns/RightPage/FooterRow/CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	$CenterWrap.theme = UITheme.get_theme()
	_book_panel.add_theme_stylebox_override("panel", UITheme.make_parchment_style())

	var bold := UITheme.get_bold_font()
	var reg := UITheme.get_regular_font()
	var ink := Color(0.18, 0.14, 0.10)
	var muted_ink := Color(0.36, 0.29, 0.22)

	_title_lbl.add_theme_font_override("font", bold)
	_title_lbl.add_theme_color_override("font_color", ink)
	_latin_lbl.add_theme_font_override("font", reg)
	_latin_lbl.add_theme_color_override("font_color", muted_ink)
	_stats_lbl.add_theme_font_override("font", bold)
	_stats_lbl.add_theme_color_override("font_color", Color(0.22, 0.34, 0.20))
	_habitat_lbl.add_theme_font_override("font", reg)
	_habitat_lbl.add_theme_color_override("font_color", ink)
	_right_hdr.add_theme_font_override("font", bold)
	_right_hdr.add_theme_color_override("font_color", ink)
	_notes_hdr.add_theme_font_override("font", bold)
	_notes_hdr.add_theme_color_override("font_color", ink)

	var notes_sb := StyleBoxFlat.new()
	notes_sb.bg_color = Color(0.97, 0.94, 0.87, 0.95)
	notes_sb.border_color = Color(0.55, 0.45, 0.32, 0.55)
	notes_sb.set_border_width_all(1)
	notes_sb.set_corner_radius_all(6)
	notes_sb.set_content_margin_all(8)
	_notes_edit.add_theme_stylebox_override("normal", notes_sb)
	_notes_edit.add_theme_color_override("font_color", ink)
	_notes_edit.add_theme_font_override("font", reg)
	_notes_edit.text = GameState.personal_notes
	_notes_edit.text_changed.connect(_on_notes_changed)

	_close_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.pressed.connect(func(): GameState.set_journal_open(false))

	GameState.journal_toggled.connect(_on_journal_toggled)
	GameState.journal_updated.connect(_refresh_contents)
	_refresh_contents()


func _on_journal_toggled(is_open: bool) -> void:
	visible = is_open
	if is_open:
		_notes_edit.text = GameState.personal_notes
		_refresh_contents()


func _on_notes_changed() -> void:
	GameState.personal_notes = _notes_edit.text


func _refresh_contents() -> void:
	var unlocked := GameState.get_unlocked_behavior_count()
	var total := GameState.get_total_journal_count()
	_stats_lbl.text = "Logged: %d / %d  ·  Best: %d  ·  Shots: %d" % [
		unlocked, total, GameState.best_overall_score, GameState.total_photos_taken
	]

	for c in _beh_list.get_children():
		c.queue_free()

	var bold := UITheme.get_bold_font()
	var reg := UITheme.get_regular_font()

	for bkey in GameState.journal_behaviors.keys():
		var entry: Dictionary = GameState.journal_behaviors.get(bkey, {})
		var is_unlocked: bool = bool(entry.get("unlocked", false))

		var card := PanelContainer.new()
		var card_sb := StyleBoxFlat.new()
		card_sb.bg_color = Color(0.90, 0.85, 0.74, 0.96) if is_unlocked else Color(0.84, 0.79, 0.69, 0.68)
		card_sb.border_color = Color(0.28, 0.46, 0.22, 0.88) if is_unlocked else Color(0.55, 0.48, 0.36, 0.45)
		card_sb.set_border_width_all(1)
		card_sb.set_corner_radius_all(6)
		card_sb.set_content_margin_all(8)
		card.add_theme_stylebox_override("panel", card_sb)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var thumb := TextureRect.new()
		thumb.custom_minimum_size = Vector2(78, 44)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var tex: Texture2D = entry.get("texture")
		if tex != null:
			thumb.texture = tex
			thumb.modulate = Color(1, 1, 1, 1)
		else:
			thumb.texture = load("res://assets/ui/deer_sketch.png")
			thumb.modulate = Color(0.45, 0.40, 0.32, 0.45) if not is_unlocked else Color(1, 1, 1, 0.85)
		row.add_child(thumb)

		var text_col := VBoxContainer.new()
		text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_col.add_theme_constant_override("separation", 2)
		row.add_child(text_col)

		var title := Label.new()
		title.add_theme_font_override("font", bold)
		title.add_theme_font_size_override("font_size", 14)
		title.add_theme_color_override("font_color", Color(0.18, 0.14, 0.10))
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if is_unlocked:
			title.text = "✓ %s — Grade %s (%d pts)" % [
				str(entry.get("title", bkey)),
				str(entry.get("best_rank", "-")),
				int(entry.get("best_score", 0)),
			]
		else:
			title.text = "○ %s (Undocumented)" % str(entry.get("title", bkey))
		text_col.add_child(title)

		var detail := Label.new()
		detail.add_theme_font_override("font", reg)
		detail.add_theme_font_size_override("font_size", 12)
		detail.add_theme_color_override("font_color", Color(0.32, 0.26, 0.20))
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if is_unlocked:
			detail.text = "Logged %d time(s). %s" % [int(entry.get("count", 0)), str(entry.get("hint", ""))]
		else:
			detail.text = str(entry.get("hint", ""))
		text_col.add_child(detail)

		_beh_list.add_child(card)
