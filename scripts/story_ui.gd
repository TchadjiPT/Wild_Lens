class_name StoryUI
extends CanvasLayer

@onready var _story_wrap: CenterContainer = $StoryWrap
@onready var _story_panel: PanelContainer = $StoryWrap/StoryPanel
@onready var _story_title: Label = $StoryWrap/StoryPanel/RootCol/HeaderRow/TitleLabel
@onready var _story_sub: Label = $StoryWrap/StoryPanel/RootCol/HeaderRow/SubtitleLabel
@onready var _dispatch_banner: Label = $StoryWrap/StoryPanel/RootCol/DispatchBanner
@onready var _chapter_grid: GridContainer = $StoryWrap/StoryPanel/RootCol/ScrollBox/ChapterGrid
@onready var _story_map_btn: Button = $StoryWrap/StoryPanel/RootCol/FooterRow/OpenMapButton
@onready var _story_close_btn: Button = $StoryWrap/StoryPanel/RootCol/FooterRow/CloseStoryButton

@onready var _cel_wrap: CenterContainer = $CelebrationWrap
@onready var _cel_panel: PanelContainer = $CelebrationWrap/CelebrationPanel
@onready var _cel_title: Label = $CelebrationWrap/CelebrationPanel/Col/TitleLabel
@onready var _cel_sub: Label = $CelebrationWrap/CelebrationPanel/Col/SubLabel
@onready var _cel_debrief: Label = $CelebrationWrap/CelebrationPanel/Col/DebriefLabel
@onready var _cel_reward_title: Label = $CelebrationWrap/CelebrationPanel/Col/RewardBox/Row/TextCol/RewardTitle
@onready var _cel_reward_desc: Label = $CelebrationWrap/CelebrationPanel/Col/RewardBox/Row/TextCol/RewardDesc
@onready var _cel_stats: Label = $CelebrationWrap/CelebrationPanel/Col/StatsLabel
@onready var _cel_continue_btn: Button = $CelebrationWrap/CelebrationPanel/Col/BtnRow/ContinueButton
@onready var _cel_story_btn: Button = $CelebrationWrap/CelebrationPanel/Col/BtnRow/ViewStoryButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_story_wrap.visible = false
	_cel_wrap.visible = false

	_story_wrap.theme = UITheme.get_theme()
	_cel_wrap.theme = UITheme.get_theme()
	_story_panel.add_theme_stylebox_override("panel", UITheme.make_parchment_style())
	_cel_panel.add_theme_stylebox_override("panel", UITheme.make_parchment_style())

	var bold := UITheme.get_bold_font()
	var reg := UITheme.get_regular_font()
	var ink := Color(0.18, 0.14, 0.10)
	var muted := Color(0.34, 0.27, 0.19)

	_story_title.add_theme_font_override("font", bold)
	_story_title.add_theme_color_override("font_color", ink)
	_story_sub.add_theme_font_override("font", reg)
	_story_sub.add_theme_color_override("font_color", muted)
	_dispatch_banner.add_theme_font_override("font", reg)
	_dispatch_banner.add_theme_color_override("font_color", Color(0.20, 0.34, 0.18))

	_cel_title.add_theme_font_override("font", bold)
	_cel_title.add_theme_color_override("font_color", Color(0.20, 0.36, 0.18))
	_cel_sub.add_theme_font_override("font", bold)
	_cel_sub.add_theme_color_override("font_color", ink)
	_cel_debrief.add_theme_font_override("font", reg)
	_cel_debrief.add_theme_color_override("font_color", ink)
	_cel_reward_title.add_theme_font_override("font", bold)
	_cel_reward_title.add_theme_color_override("font_color", Color(0.54, 0.34, 0.08))
	_cel_reward_desc.add_theme_font_override("font", reg)
	_cel_reward_desc.add_theme_color_override("font_color", ink)
	_cel_stats.add_theme_font_override("font", bold)
	_cel_stats.add_theme_color_override("font_color", muted)

	var rew_sb := StyleBoxFlat.new()
	rew_sb.bg_color = Color(0.97, 0.93, 0.80, 0.96)
	rew_sb.border_color = Color(0.72, 0.54, 0.20, 0.85)
	rew_sb.set_border_width_all(2)
	rew_sb.set_corner_radius_all(8)
	rew_sb.set_content_margin_all(12)
	$CelebrationWrap/CelebrationPanel/Col/RewardBox.add_theme_stylebox_override("panel", rew_sb)

	_story_map_btn.focus_mode = Control.FOCUS_NONE
	_story_close_btn.focus_mode = Control.FOCUS_NONE
	_cel_continue_btn.focus_mode = Control.FOCUS_NONE
	_cel_story_btn.focus_mode = Control.FOCUS_NONE

	_story_map_btn.pressed.connect(func(): GameState.set_map_open(true))
	_story_close_btn.pressed.connect(func(): GameState.set_story_open(false))
	_cel_continue_btn.pressed.connect(func(): GameState.set_chapter_celebration_open(false))
	_cel_story_btn.pressed.connect(func(): GameState.set_story_open(true))

	GameState.story_toggled.connect(_on_story_toggled)
	GameState.chapter_progress_updated.connect(_sync_visibility_and_content)
	_rebuild_chapters()


func _on_story_toggled(is_open: bool) -> void:
	_sync_visibility_and_content()
	if is_open:
		_rebuild_chapters()


func _sync_visibility_and_content() -> void:
	var show_story := GameState.is_story_open
	var show_cel := GameState.is_chapter_celebration_open and not show_story
	visible = show_story or show_cel
	_story_wrap.visible = show_story
	_cel_wrap.visible = show_cel
	if show_story:
		_rebuild_chapters()
	if show_cel:
		_populate_celebration()


func _populate_celebration() -> void:
	var cid := GameState.last_completed_chapter_id
	_cel_title.text = "Chapter %d Complete!" % cid
	var ch_idx := clampi(cid - 1, 0, maxi(0, GameState.chapters.size() - 1))
	if GameState.chapters.size() > ch_idx:
		_cel_sub.text = str(GameState.chapters[ch_idx].get("title", ""))

	match cid:
		1:
			_cel_debrief.text = "Dr. Maya Lin: \"Outstanding patience in the meadow! Your grazing data gives us a baseline for the valley herd. I've mounted your 200mm Telephoto Lens and cleared you for Chapter 2 along the Eastern Riverbank!\""
			_cel_reward_title.text = "★ Unlocked: 200mm Telephoto Lens & +150 Cr"
			_cel_reward_desc.text = "Extends zoom to 200mm, dampens sway, and boosts distant focus clarity. Chapter 2: Currents of the Wetland is now active!"
		2:
			_cel_debrief.text = "Tariq: \"Top-notch riverbank work! Those drinking plates fetched a tidy sum at camp. Take this Scent-Mask Camo Poncho—you'll need it in the Bamboo Grove for Chapter 3.\""
			_cel_reward_title.text = "★ Unlocked: Scent-Mask Camo Poncho & +200 Cr"
			_cel_reward_desc.text = "Reduces wildlife scent detection range by 35%. Chapter 3: Shadows of the Bamboo Grove is now active!"
		3:
			_cel_debrief.text = "Kavi: \"The Bamboo Grove peafowl rarely let anyone that close! Take Maya's Parabolic Acoustic Mic as we push deeper north toward the Ancient Banyan Sanctuary.\""
			_cel_reward_title.text = "★ Unlocked: Parabolic Acoustic Mic & +250 Cr"
			_cel_reward_desc.text = "Sharpens autofocus speed by 22%. Chapter 4: Beneath the Ancient Banyan is now active!"
		4:
			_cel_debrief.text = "Dr. Maya Lin: \"Extraordinary plates of the Great Sambar Stag! You've earned our Expedition 300mm Prime Telephoto for the final ascent to Lookout Ridge.\""
			_cel_reward_title.text = "★ Unlocked: 300mm Prime Telephoto & +350 Cr"
			_cel_reward_desc.text = "Maximum 300mm optical reach and near-zero sway. Chapter 5: Watchers on Lookout Ridge is now active!"
		5:
			_cel_debrief.text = "Dr. Maya Lin: \"You captured the Ghost Leopard without disturbing a single ridge trail! Wild Lens Valley's entire ecological survey is now preserved for generations.\""
			_cel_reward_title.text = "★ Master Naturalist Credential & +500 Cr"
			_cel_reward_desc.text = "All 5 Chapters of Wild Lens Valley completed! Continue exploring, trading photos, and completing your Field Journal."

	_cel_stats.text = "Journal: %d / %d   ·   Best Score: %d / 100   ·   Credits: %d Cr" % [
		GameState.get_unlocked_behavior_count(),
		GameState.get_total_journal_count(),
		GameState.best_overall_score,
		GameState.research_credits,
	]


func _rebuild_chapters() -> void:
	var d := GameState.get_current_dispatch()
	_dispatch_banner.text = "%s: \"%s\"" % [str(d.get("speaker", "Dr. Maya Lin")), str(d.get("message", ""))]

	for c in _chapter_grid.get_children():
		c.queue_free()

	var bold := UITheme.get_bold_font()
	var reg := UITheme.get_regular_font()
	var ink := Color(0.18, 0.14, 0.10)
	var muted := Color(0.36, 0.29, 0.22)

	for ch in GameState.chapters:
		var cid := int(ch.get("id", 1))
		var status := str(ch.get("status", "locked"))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sb := StyleBoxFlat.new()
		if status == "completed":
			sb.bg_color = Color(0.87, 0.90, 0.79, 0.95)
			sb.border_color = Color(0.28, 0.50, 0.24, 0.88)
		elif status == "active":
			sb.bg_color = Color(0.95, 0.91, 0.80, 0.96)
			sb.border_color = Color(0.64, 0.48, 0.22, 0.90)
		else:
			sb.bg_color = Color(0.83, 0.79, 0.71, 0.75)
			sb.border_color = Color(0.52, 0.45, 0.36, 0.45)
		sb.set_border_width_all(2 if (status == "active" or status == "completed") else 1)
		sb.set_corner_radius_all(8)
		sb.set_content_margin_all(11)
		card.add_theme_stylebox_override("panel", sb)

		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		card.add_child(col)

		var badge_lbl := Label.new()
		badge_lbl.add_theme_font_override("font", bold)
		badge_lbl.add_theme_font_size_override("font_size", 12)
		if status == "completed":
			badge_lbl.text = "✓ COMPLETED · SURVEY LOGGED"
			badge_lbl.add_theme_color_override("font_color", Color(0.18, 0.42, 0.16))
		elif status == "active":
			badge_lbl.text = "● ACTIVE CHAPTER · PLAYABLE NOW"
			badge_lbl.add_theme_color_override("font_color", Color(0.58, 0.36, 0.08))
		else:
			badge_lbl.text = "◆ UNLOCKS AFTER CHAPTER %d" % (cid - 1)
			badge_lbl.add_theme_color_override("font_color", muted)
		col.add_child(badge_lbl)

		var title_lbl := Label.new()
		title_lbl.add_theme_font_override("font", bold)
		title_lbl.add_theme_font_size_override("font_size", 16)
		title_lbl.add_theme_color_override("font_color", ink if status != "locked" else muted)
		title_lbl.text = str(ch.get("title", ""))
		title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(title_lbl)

		var meta_lbl := Label.new()
		meta_lbl.add_theme_font_override("font", reg)
		meta_lbl.add_theme_font_size_override("font_size", 13)
		meta_lbl.add_theme_color_override("font_color", muted)
		meta_lbl.text = "Region: %s · Target: %s" % [str(ch.get("region", "")), str(ch.get("species", ""))]
		meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(meta_lbl)

		var sum_lbl := Label.new()
		sum_lbl.add_theme_font_override("font", reg)
		sum_lbl.add_theme_font_size_override("font_size", 13)
		sum_lbl.add_theme_color_override("font_color", ink if status != "locked" else Color(0.38, 0.33, 0.27))
		sum_lbl.text = str(ch.get("summary", ""))
		sum_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(sum_lbl)

		var objs := GameState.get_chapter_objectives_list(cid)
		if objs.size() > 0:
			var parts: PackedStringArray = []
			for o in objs:
				parts.append(("%s " % ("✓" if bool(o.get("done", false)) else "○")) + str(o.get("text", "")))
			var obj_lbl := Label.new()
			obj_lbl.add_theme_font_override("font", bold)
			obj_lbl.add_theme_font_size_override("font_size", 12)
			obj_lbl.add_theme_color_override("font_color", Color(0.18, 0.34, 0.18) if status != "locked" else muted)
			obj_lbl.text = "\n".join(parts)
			obj_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			col.add_child(obj_lbl)

		var rew_lbl := Label.new()
		rew_lbl.add_theme_font_override("font", bold)
		rew_lbl.add_theme_font_size_override("font_size", 12)
		rew_lbl.add_theme_color_override("font_color", Color(0.50, 0.32, 0.10) if status != "locked" else muted)
		rew_lbl.text = "Reward: %s · %s" % [str(ch.get("reward", "")), str(ch.get("new_aspects", ""))]
		rew_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(rew_lbl)

		_chapter_grid.add_child(card)
