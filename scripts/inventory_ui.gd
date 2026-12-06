class_name InventoryUI
extends CanvasLayer

@onready var _panel: PanelContainer = $CenterWrap/InvPanel
@onready var _title_lbl: Label = $CenterWrap/InvPanel/RootCol/HeaderRow/TitleLabel
@onready var _credits_lbl: Label = $CenterWrap/InvPanel/RootCol/HeaderRow/CreditsPill/CreditsRow/CreditsLabel
@onready var _rep_lbl: Label = $CenterWrap/InvPanel/RootCol/HeaderRow/RepLabel
@onready var _gear_hdr: Label = $CenterWrap/InvPanel/RootCol/Columns/GearCol/GearHeader
@onready var _gear_list: VBoxContainer = $CenterWrap/InvPanel/RootCol/Columns/GearCol/GearScroll/GearList
@onready var _photos_hdr: Label = $CenterWrap/InvPanel/RootCol/Columns/PhotosCol/PhotosHeader
@onready var _photos_list: VBoxContainer = $CenterWrap/InvPanel/RootCol/Columns/PhotosCol/PhotosScroll/PhotosList
@onready var _close_btn: Button = $CenterWrap/InvPanel/RootCol/FooterRow/CloseButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	$CenterWrap.theme = UITheme.get_theme()
	_panel.add_theme_stylebox_override("panel", UITheme.make_parchment_style())

	var bold := UITheme.get_bold_font()
	var mono := UITheme.get_mono_font()
	var ink := Color(0.18, 0.14, 0.10)
	var muted := Color(0.35, 0.28, 0.21)

	_title_lbl.add_theme_font_override("font", bold)
	_title_lbl.add_theme_color_override("font_color", ink)
	_credits_lbl.add_theme_font_override("font", mono)
	_credits_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.48))
	_rep_lbl.add_theme_font_override("font", bold)
	_rep_lbl.add_theme_color_override("font_color", muted)
	_gear_hdr.add_theme_font_override("font", bold)
	_gear_hdr.add_theme_color_override("font_color", ink)
	_photos_hdr.add_theme_font_override("font", bold)
	_photos_hdr.add_theme_color_override("font_color", ink)

	var cr_sb := StyleBoxFlat.new()
	cr_sb.bg_color = Color(0.14, 0.19, 0.15, 0.96)
	cr_sb.border_color = Color(0.75, 0.60, 0.28, 0.9)
	cr_sb.set_border_width_all(1)
	cr_sb.set_corner_radius_all(6)
	cr_sb.content_margin_left = 10
	cr_sb.content_margin_right = 12
	cr_sb.content_margin_top = 5
	cr_sb.content_margin_bottom = 5
	$CenterWrap/InvPanel/RootCol/HeaderRow/CreditsPill.add_theme_stylebox_override("panel", cr_sb)

	_close_btn.focus_mode = Control.FOCUS_NONE
	_close_btn.pressed.connect(func(): GameState.set_inventory_open(false))

	GameState.inventory_toggled.connect(_on_toggled)
	GameState.inventory_updated.connect(_refresh)


func _on_toggled(is_open: bool) -> void:
	visible = is_open
	if is_open:
		_refresh()


func _refresh() -> void:
	if not visible:
		return
	_credits_lbl.text = "%d Cr" % GameState.research_credits
	_rep_lbl.text = "Rank: %s (%d Rep)" % [GameState.get_reputation_title(), GameState.reputation]

	_rebuild_gear_and_supplies()
	_rebuild_photos()


func _make_card_sb(highlight: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.95, 0.91, 0.82, 0.96) if highlight else Color(0.88, 0.83, 0.72, 0.92)
	sb.border_color = Color(0.28, 0.50, 0.24, 0.88) if highlight else Color(0.48, 0.38, 0.25, 0.55)
	sb.set_border_width_all(2 if highlight else 1)
	sb.set_corner_radius_all(7)
	sb.set_content_margin_all(10)
	return sb


func _rebuild_gear_and_supplies() -> void:
	for c in _gear_list.get_children():
		c.queue_free()

	var bold := UITheme.get_bold_font()
	var reg := UITheme.get_regular_font()
	var ink := Color(0.18, 0.14, 0.10)
	var muted := Color(0.35, 0.28, 0.20)

	# 1. Camera Lenses
	var lenses := [
		{"id": "lens_110mm", "name": "35-110mm Field Zoom", "desc": "Standard expedition lens."},
		{"id": "lens_200mm", "name": "200mm Telephoto Lens", "desc": "Long reach & reduced sway."},
		{"id": "lens_300mm", "name": "300mm Prime Telephoto", "desc": "Maximum optical reach & precision."},
	]
	for l in lenses:
		var lid: String = str(l["id"])
		var owned := bool(GameState.gear_owned.get(lid, false))
		var equipped := (GameState.equipped_lens_id == lid)

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_card_sb(equipped))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		row.add_child(col)

		var nl := Label.new()
		nl.add_theme_font_override("font", bold)
		nl.add_theme_font_size_override("font_size", 14)
		nl.add_theme_color_override("font_color", ink if owned else muted)
		nl.text = str(l["name"]) + (" [EQUIPPED]" if equipped else (" (Locked)" if not owned else ""))
		col.add_child(nl)

		var dl := Label.new()
		dl.add_theme_font_override("font", reg)
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", muted)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.text = str(l["desc"])
		col.add_child(dl)

		if owned and not equipped:
			var btn := Button.new()
			btn.focus_mode = Control.FOCUS_NONE
			btn.text = "Equip"
			btn.pressed.connect(func(): GameState.equip_lens(lid))
			row.add_child(btn)

		_gear_list.add_child(card)

	# 2. Passive Field Gear
	var passive_gear := [
		{"id": "scent_poncho", "name": "Scent-Mask Camo Poncho", "desc": "Reduces wildlife scent detection range by 35%."},
		{"id": "parabolic_mic", "name": "Parabolic Acoustic Mic", "desc": "Boosts autofocus lock speed by 22%."},
		{"id": "carbon_monopod", "name": "Carbon Field Monopod", "desc": "Cuts viewfinder hand-sway by 45%."},
	]
	for g in passive_gear:
		var gid: String = str(g["id"])
		var owned := bool(GameState.gear_owned.get(gid, false))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_card_sb(owned))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		card.add_child(col)

		var nl := Label.new()
		nl.add_theme_font_override("font", bold)
		nl.add_theme_font_size_override("font_size", 14)
		nl.add_theme_color_override("font_color", Color(0.18, 0.38, 0.18) if owned else muted)
		nl.text = ("✓ " if owned else "○ ") + str(g["name"]) + ("" if owned else " (Not Acquired)")
		col.add_child(nl)

		var dl := Label.new()
		dl.add_theme_font_override("font", reg)
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", muted)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.text = str(g["desc"])
		col.add_child(dl)
		_gear_list.add_child(card)

	# 3. Consumable Supplies
	var sup_items := [
		{"id": "trail_ration", "name": "Trail Ration", "desc": "Restores 100% Stamina immediately."},
		{"id": "scent_spray", "name": "Scent Neutralizer Spray", "desc": "Masks scent completely for 45 seconds."},
	]
	for s in sup_items:
		var sid: String = str(s["id"])
		var qty := int(GameState.supplies.get(sid, 0))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_card_sb(qty > 0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		row.add_child(col)

		var nl := Label.new()
		nl.add_theme_font_override("font", bold)
		nl.add_theme_font_size_override("font_size", 14)
		nl.add_theme_color_override("font_color", ink)
		nl.text = "%s (x%d)" % [str(s["name"]), qty]
		col.add_child(nl)

		var dl := Label.new()
		dl.add_theme_font_override("font", reg)
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", muted)
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.text = str(s["desc"])
		col.add_child(dl)

		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = "Use"
		btn.disabled = qty <= 0
		btn.pressed.connect(func(): GameState.use_supply(sid))
		row.add_child(btn)
		_gear_list.add_child(card)


func _rebuild_photos() -> void:
	for c in _photos_list.get_children():
		c.queue_free()

	var bold := UITheme.get_bold_font()
	var reg := UITheme.get_regular_font()
	var ink := Color(0.18, 0.14, 0.10)
	var muted := Color(0.35, 0.28, 0.20)

	if GameState.captured_photos.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.add_theme_font_override("font", reg)
		empty_lbl.add_theme_font_size_override("font_size", 14)
		empty_lbl.add_theme_color_override("font_color", muted)
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.text = "No wildlife photos on your film roll yet.\nAim [RMB / F] at wildlife, focus [Q], and snap [LMB] — then trade photos with Tariq or submit data to Dr. Maya Lin!"
		_photos_list.add_child(empty_lbl)
		return

	for p in GameState.captured_photos:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_card_sb(not bool(p.get("sold", false))))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var thumb := TextureRect.new()
		thumb.custom_minimum_size = Vector2(96, 54)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var tex: Texture2D = p.get("texture")
		thumb.texture = tex if tex != null else load("res://assets/ui/deer_sketch.png")
		row.add_child(thumb)

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		row.add_child(col)

		var title := Label.new()
		title.add_theme_font_override("font", bold)
		title.add_theme_font_size_override("font_size", 14)
		title.add_theme_color_override("font_color", ink)
		title.text = "%s · Grade %s (%d pts)" % [
			str(p.get("species_name", "Wildlife")),
			str(p.get("rank", "B")),
			int(p.get("score", 0)),
		]
		col.add_child(title)

		var sub := Label.new()
		sub.add_theme_font_override("font", reg)
		sub.add_theme_font_size_override("font_size", 12)
		sub.add_theme_color_override("font_color", muted)
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var trade_tag := "Sold to Tariq" if bool(p.get("sold", false)) else ("Value: %d Cr" % int(p.get("credit_value", 20)))
		var maya_tag := " · Logged with Maya" if bool(p.get("submitted", false)) else ""
		sub.text = "%s (%.0fm) · %s%s" % [
			str(p.get("behavior_label", "")),
			float(p.get("distance_m", 0.0)),
			trade_tag,
			maya_tag,
		]
		col.add_child(sub)
		_photos_list.add_child(card)
