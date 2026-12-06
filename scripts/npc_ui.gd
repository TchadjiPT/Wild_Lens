class_name NPCUI
extends CanvasLayer

@onready var _panel: PanelContainer = $CenterWrap/NPCPanel
@onready var _name_lbl: Label = $CenterWrap/NPCPanel/RootCol/HeaderRow/NameCol/NPCNameLabel
@onready var _role_lbl: Label = $CenterWrap/NPCPanel/RootCol/HeaderRow/NameCol/NPCRoleLabel
@onready var _credits_lbl: Label = $CenterWrap/NPCPanel/RootCol/HeaderRow/CreditsLabel
@onready var _dialogue_lbl: Label = $CenterWrap/NPCPanel/RootCol/DialogueBox/DialogueLabel
@onready var _left_hdr: Label = $CenterWrap/NPCPanel/RootCol/BodyColumns/LeftCol/LeftHeader
@onready var _left_list: VBoxContainer = $CenterWrap/NPCPanel/RootCol/BodyColumns/LeftCol/LeftScroll/LeftList
@onready var _right_hdr: Label = $CenterWrap/NPCPanel/RootCol/BodyColumns/RightCol/RightHeader
@onready var _right_list: VBoxContainer = $CenterWrap/NPCPanel/RootCol/BodyColumns/RightCol/RightScroll/RightList
@onready var _primary_btn: Button = $CenterWrap/NPCPanel/RootCol/FooterRow/PrimaryActionButton
@onready var _close_btn: Button = $CenterWrap/NPCPanel/RootCol/FooterRow/CloseButton

var _current_npc_id: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	$CenterWrap.theme = UITheme.get_theme()
	_panel.add_theme_stylebox_override("panel", UITheme.make_parchment_style())

	var bold := UITheme.get_bold_font()
	var reg := UITheme.get_regular_font()
	var mono := UITheme.get_mono_font()
	var ink := Color(0.18, 0.14, 0.10)
	var muted := Color(0.36, 0.28, 0.20)

	_name_lbl.add_theme_font_override("font", bold)
	_name_lbl.add_theme_color_override("font_color", ink)
	_role_lbl.add_theme_font_override("font", reg)
	_role_lbl.add_theme_color_override("font_color", muted)
	_credits_lbl.add_theme_font_override("font", mono)
	_credits_lbl.add_theme_color_override("font_color", Color(0.45, 0.30, 0.06))
	_dialogue_lbl.add_theme_font_override("font", reg)
	_dialogue_lbl.add_theme_color_override("font_color", ink)
	_left_hdr.add_theme_font_override("font", bold)
	_left_hdr.add_theme_color_override("font_color", ink)
	_right_hdr.add_theme_font_override("font", bold)
	_right_hdr.add_theme_color_override("font_color", ink)

	var d_sb := StyleBoxFlat.new()
	d_sb.bg_color = Color(0.97, 0.94, 0.87, 0.96)
	d_sb.border_color = Color(0.48, 0.38, 0.25, 0.65)
	d_sb.set_border_width_all(1)
	d_sb.set_corner_radius_all(8)
	d_sb.set_content_margin_all(12)
	$CenterWrap/NPCPanel/RootCol/DialogueBox.add_theme_stylebox_override("panel", d_sb)

	_primary_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.pressed.connect(func(): GameState.set_npc_open(false))
	_primary_btn.pressed.connect(_on_primary_action)

	GameState.npc_toggled.connect(_on_npc_toggled)
	GameState.inventory_updated.connect(_refresh)


func _on_npc_toggled(is_open: bool, npc_id: String) -> void:
	visible = is_open
	_current_npc_id = npc_id
	if is_open:
		_refresh()


func _make_card_sb(highlight: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.95, 0.91, 0.82, 0.96) if highlight else Color(0.87, 0.82, 0.72, 0.90)
	sb.border_color = Color(0.28, 0.50, 0.24, 0.88) if highlight else Color(0.48, 0.38, 0.25, 0.50)
	sb.set_border_width_all(2 if highlight else 1)
	sb.set_corner_radius_all(7)
	sb.set_content_margin_all(10)
	return sb


func _clear_lists() -> void:
	for c in _left_list.get_children():
		c.queue_free()
	for c in _right_list.get_children():
		c.queue_free()


func _refresh() -> void:
	if not visible:
		return
	_clear_lists()
	_credits_lbl.text = "Credits: %d Cr · Rep: %d" % [GameState.research_credits, GameState.reputation]

	match _current_npc_id:
		"maya":
			_populate_maya()
		"tariq":
			_populate_tariq()
		"kavi":
			_populate_kavi()


func _populate_maya() -> void:
	_name_lbl.text = "Dr. Maya Lin"
	_role_lbl.text = "Lead Ecologist · Valley Research Station"
	var disp := GameState.get_current_dispatch()
	_dialogue_lbl.text = "\"%s\" — Bring me documented field behaviors and high-clarity photos so we can map seasonal herd health and unlock new expedition optics." % str(disp.get("message", ""))

	_left_hdr.text = "Chapter %d Field Objectives" % GameState.current_chapter_id
	_right_hdr.text = "Journal Data Ready to Submit"
	_primary_btn.visible = true
	_primary_btn.text = "Submit Journal Data"

	var bold := UITheme.get_bold_font()
	var reg := UITheme.get_regular_font()
	var ink := Color(0.18, 0.14, 0.10)
	var muted := Color(0.35, 0.28, 0.20)

	for obj in GameState.get_chapter_objectives_list(GameState.current_chapter_id):
		var done := bool(obj.get("done", false))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_card_sb(done))
		var lbl := Label.new()
		lbl.add_theme_font_override("font", bold if done else reg)
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(0.18, 0.42, 0.16) if done else ink)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text = ("%s " % ("✓" if done else "○")) + str(obj.get("text", ""))
		card.add_child(lbl)
		_left_list.add_child(card)

	var pending_count := 0
	for bkey in GameState.journal_behaviors.keys():
		var e: Dictionary = GameState.journal_behaviors[bkey]
		var unlocked := bool(e.get("unlocked", false))
		var submitted := bool(GameState.submitted_behaviors.get(bkey, false))
		if unlocked:
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", _make_card_sb(not submitted))
			var col := VBoxContainer.new()
			card.add_child(col)
			var tl := Label.new()
			tl.add_theme_font_override("font", bold)
			tl.add_theme_font_size_override("font_size", 14)
			tl.add_theme_color_override("font_color", ink)
			tl.text = str(e.get("title", bkey))
			col.add_child(tl)
			var sl := Label.new()
			sl.add_theme_font_override("font", reg)
			sl.add_theme_font_size_override("font_size", 12)
			sl.add_theme_color_override("font_color", Color(0.18, 0.42, 0.16) if submitted else Color(0.55, 0.34, 0.08))
			sl.text = "Archived in Ecology Report" if submitted else "Ready to Submit (+35 Cr, +12 Rep)"
			col.add_child(sl)
			_right_list.add_child(card)
			if not submitted:
				pending_count += 1

	var unsub_photos := 0
	for p in GameState.captured_photos:
		if not bool(p.get("submitted", false)):
			unsub_photos += 1

	if _right_list.get_child_count() == 0:
		var empty := Label.new()
		empty.add_theme_font_override("font", reg)
		empty.add_theme_font_size_override("font_size", 13)
		empty.add_theme_color_override("font_color", muted)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.text = "Capture wildlife photos in the valley to unlock journal behavior entries for Dr. Maya Lin."
		_right_list.add_child(empty)

	_primary_btn.disabled = (pending_count == 0 and unsub_photos == 0)
	if not _primary_btn.disabled:
		_primary_btn.text = "Submit (%d Data, %d Photos)" % [pending_count, unsub_photos]


func _populate_tariq() -> void:
	_name_lbl.text = "Tariq"
	_role_lbl.text = "Veteran Wildlife Photographer & Gear Outfitter"
	_dialogue_lbl.text = "\"Sharp light out there today! Show me your sharpest wildlife plates—I pay top credits for calm, unspooked subjects, and I stock lenses and field supplies.\""

	_left_hdr.text = "Trade Captured Photos"
	_right_hdr.text = "Field Outfitter Shop"
	_primary_btn.visible = true
	_primary_btn.text = "Sell All Unsold Photos"

	var bold := UITheme.get_bold_font()
	var reg := UITheme.get_regular_font()
	var ink := Color(0.18, 0.14, 0.10)
	var muted := Color(0.35, 0.28, 0.20)

	var unsold_count := 0
	var unsold_total := 0
	for p in GameState.captured_photos:
		var sold := bool(p.get("sold", false))
		var val := int(p.get("credit_value", 20))
		if not sold:
			unsold_count += 1
			unsold_total += val
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_card_sb(not sold))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var thumb := TextureRect.new()
		thumb.custom_minimum_size = Vector2(72, 42)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var tex: Texture2D = p.get("texture")
		thumb.texture = tex if tex != null else load("res://assets/ui/deer_sketch.png")
		row.add_child(thumb)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var tl := Label.new()
		tl.add_theme_font_override("font", bold)
		tl.add_theme_font_size_override("font_size", 13)
		tl.add_theme_color_override("font_color", ink)
		tl.text = "%s · %s (%d)" % [str(p.get("species_name", "")), str(p.get("rank", "C")), int(p.get("score", 0))]
		col.add_child(tl)
		var sl := Label.new()
		sl.add_theme_font_override("font", reg)
		sl.add_theme_font_size_override("font_size", 12)
		sl.add_theme_color_override("font_color", muted)
		sl.text = str(p.get("behavior_label", "")) + (" · Sold" if sold else (" · +%d Cr" % val))
		col.add_child(sl)

		if not sold:
			var pid := int(p.get("id", -1))
			var btn := Button.new()
			btn.focus_mode = Control.FOCUS_NONE
			btn.text = "+%d Cr" % val
			btn.pressed.connect(func(): GameState.sell_photo_to_tariq(pid))
			row.add_child(btn)
		_left_list.add_child(card)

	if GameState.captured_photos.is_empty():
		var empty := Label.new()
		empty.add_theme_font_override("font", reg)
		empty.add_theme_font_size_override("font_size", 13)
		empty.add_theme_color_override("font_color", muted)
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.text = "No captured photos yet. Photograph deer or valley wildlife, then return to trade!"
		_left_list.add_child(empty)

	_primary_btn.disabled = unsold_count == 0
	if unsold_count > 0:
		_primary_btn.text = "Sell All (%d · +%d Cr)" % [unsold_count, unsold_total]

	for item in GameState.get_shop_catalog():
		var iid := str(item["id"])
		var itype := str(item["type"])
		var cost := int(item["cost"])
		var already_owned := (itype != "supply" and bool(GameState.gear_owned.get(iid, false)))

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_card_sb(not already_owned and GameState.research_credits >= cost))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var tl := Label.new()
		tl.add_theme_font_override("font", bold)
		tl.add_theme_font_size_override("font_size", 13)
		tl.add_theme_color_override("font_color", ink)
		tl.text = str(item["name"])
		col.add_child(tl)
		var dl := Label.new()
		dl.add_theme_font_override("font", reg)
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", muted)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.text = str(item["desc"])
		col.add_child(dl)

		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		if already_owned:
			btn.text = "Owned"
			btn.disabled = true
		else:
			btn.text = "Buy %d Cr" % cost
			btn.disabled = GameState.research_credits < cost
			btn.pressed.connect(func(): GameState.buy_item(iid))
		row.add_child(btn)
		_right_list.add_child(card)


func _populate_kavi() -> void:
	_name_lbl.text = "Kavi"
	_role_lbl.text = "Local Valley Tracker & Guide"
	_dialogue_lbl.text = "\"The wind shifts up the river every morning. Step lightly, watch the stone cairns I stacked along the trails, and ask me whenever you need fresh wildlife bearings!\""

	_left_hdr.text = "Active Wildlife Sightings"
	_right_hdr.text = "Tracker Field Craft"
	_primary_btn.visible = true
	_primary_btn.disabled = false
	_primary_btn.text = "Pin Sighting on Map"

	var bold := UITheme.get_bold_font()
	var reg := UITheme.get_regular_font()
	var ink := Color(0.18, 0.14, 0.10)
	var muted := Color(0.35, 0.28, 0.20)

	var sightings := [
		{"zone": "meadow_clearing", "title": "Axis Deer Herd · Sunlit Meadow", "desc": "Feeding calmly around the central sedge patches (North of camp). Stay downwind!"},
		{"zone": "wooden_bridge", "title": "Riverbank Drinking · East Stream", "desc": "Deer wade to drink just north and south of the Wooden Footbridge."},
		{"zone": "bamboo_grove", "title": "Crested Jungle Peafowl · NW Bamboo Grove", "desc": "Follow the stone cairns north-west; listen for sharp morning calls among the bamboo."},
		{"zone": "banyan_sanctuary", "title": "Great Sambar Stag · Ancient Banyan", "desc": "Massive dark stag shelters beneath the sprawling banyan roots in the far north glade."},
		{"zone": "lookout_ridge", "title": "Ghost Leopard · NE Lookout Ridge", "desc": "Melanistic panther stalks the mossy boulders below the timber Lookout Tower."},
	]
	for s in sightings:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_card_sb(str(s["zone"]) == GameState.kavi_intel_zone))
		var col := VBoxContainer.new()
		card.add_child(col)
		var tl := Label.new()
		tl.add_theme_font_override("font", bold)
		tl.add_theme_font_size_override("font_size", 13)
		tl.add_theme_color_override("font_color", ink)
		tl.text = str(s["title"])
		col.add_child(tl)
		var dl := Label.new()
		dl.add_theme_font_override("font", reg)
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", muted)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.text = str(s["desc"])
		col.add_child(dl)
		_left_list.add_child(card)

	var tips := [
		"Wind Direction: Keep the wind arrow pointing AWAY from wildlife so your scent blows behind you.",
		"Tall Grass + Crouch [C]: Drops your visual profile by 80% — ideal for approaching Axis Deer.",
		"Rain Cover: Natural rainstorms muffle your footsteps and help conceal movement.",
		"Stone Cairns: Stacked mossy stones mark forks to the Wooden Bridge, Bamboo Grove, Banyan, and Lookout Tower.",
	]
	for tp in tips:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_card_sb(false))
		var lbl := Label.new()
		lbl.add_theme_font_override("font", reg)
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", ink)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text = "• " + tp
		card.add_child(lbl)
		_right_list.add_child(card)


func _on_primary_action() -> void:
	if _current_npc_id == "maya":
		var res := GameState.submit_data_to_maya()
		_refresh()
		if int(res.get("credits", 0)) > 0 or bool(res.get("quest_advanced", false)):
			_dialogue_lbl.text = "\"Wonderful field work! Logged %d behaviors and %d photo plates (+%d Cr, +%d Rep). Check your Chapter progress [N] or Inventory [E]!\"" % [
				int(res.get("behaviors", 0)),
				int(res.get("photos", 0)),
				int(res.get("credits", 0)),
				int(res.get("rep", 0)),
			]
	elif _current_npc_id == "tariq":
		var res := GameState.sell_all_photos_to_tariq()
		_refresh()
		if int(res.get("count", 0)) > 0:
			_dialogue_lbl.text = "\"Pleasure doing business! Purchased %d photo(s) for +%d Credits. Take a look at my outfitter gear whenever you're ready.\"" % [
				int(res.get("count", 0)),
				int(res.get("credits", 0)),
			]
	elif _current_npc_id == "kavi":
		var zone_map := {
			1: "meadow_clearing",
			2: "wooden_bridge",
			3: "bamboo_grove",
			4: "banyan_sanctuary",
			5: "lookout_ridge",
		}
		GameState.kavi_intel_zone = str(zone_map.get(GameState.current_chapter_id, "meadow_clearing"))
		AudioManager.play_ui_click()
		_refresh()
		GameState.context_hint_changed.emit("Kavi marked the active wildlife zone on your Map [M]!")
		_dialogue_lbl.text = "\"Done! Check your Hand-Drawn Map [M]—I've circled the freshest tracks for your current survey.\""
