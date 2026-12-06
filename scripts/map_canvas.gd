class_name MapCanvas
extends Control

const WORLD_MIN := -68.0
const WORLD_MAX := 68.0
const MAP_PAD := 26.0

var _river_poly: PackedVector2Array = PackedVector2Array()
var _bank_left: PackedVector2Array = PackedVector2Array()
var _bank_right: PackedVector2Array = PackedVector2Array()
var _contour_segments: Array[PackedVector2Array] = []
var _last_size: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if visible and is_visible_in_tree():
		queue_redraw()


func _world_to_map(wx: float, wz: float) -> Vector2:
	var r := _get_draw_rect()
	var u := clampf((wx - WORLD_MIN) / (WORLD_MAX - WORLD_MIN), 0.0, 1.0)
	var v := clampf((wz - WORLD_MIN) / (WORLD_MAX - WORLD_MIN), 0.0, 1.0)
	return Vector2(r.position.x + u * r.size.x, r.position.y + v * r.size.y)


func _get_draw_rect() -> Rect2:
	return Rect2(Vector2(MAP_PAD, MAP_PAD), Vector2(maxf(40.0, size.x - MAP_PAD * 2.0), maxf(40.0, size.y - MAP_PAD * 2.0)))


func _rebuild_geometry() -> void:
	_last_size = size
	_river_poly.clear()
	_bank_left.clear()
	_bank_right.clear()
	_contour_segments.clear()

	var z := -62.0
	var left_pts: Array[Vector2] = []
	var right_pts: Array[Vector2] = []
	while z <= 62.0:
		var sx := ValleyTerrainData.get_stream_center_x(z)
		var sw := ValleyTerrainData.get_stream_half_width(z) * 0.92
		left_pts.append(_world_to_map(sx - sw, z))
		right_pts.append(_world_to_map(sx + sw, z))
		z += 2.5
	for p in left_pts:
		_bank_left.append(p)
		_river_poly.append(p)
	for i in range(right_pts.size() - 1, -1, -1):
		_bank_right.append(right_pts[i])
		_river_poly.append(right_pts[i])

	var grid_n := 26
	var step := (WORLD_MAX - WORLD_MIN) / float(grid_n)
	var heights := []
	for iy in range(grid_n + 1):
		var row := []
		var wz := WORLD_MIN + float(iy) * step
		for ix in range(grid_n + 1):
			var wx := WORLD_MIN + float(ix) * step
			row.append(ValleyTerrainData.get_height(wx, wz))
		heights.append(row)

	for level in [1.4, 3.2, 5.4]:
		for iy in range(grid_n):
			for ix in range(grid_n):
				var x0 := WORLD_MIN + float(ix) * step
				var z0 := WORLD_MIN + float(iy) * step
				var h00: float = heights[iy][ix]
				var h10: float = heights[iy][ix + 1]
				var h11: float = heights[iy + 1][ix + 1]
				var h01: float = heights[iy + 1][ix]
				var edges: Array[Vector2] = []
				_check_iso_edge(x0, z0, x0 + step, z0, h00, h10, level, edges)
				_check_iso_edge(x0 + step, z0, x0 + step, z0 + step, h10, h11, level, edges)
				_check_iso_edge(x0 + step, z0 + step, x0, z0 + step, h11, h01, level, edges)
				_check_iso_edge(x0, z0 + step, x0, z0, h01, h00, level, edges)
				if edges.size() >= 2:
					var seg := PackedVector2Array()
					seg.append(_world_to_map(edges[0].x, edges[0].y))
					seg.append(_world_to_map(edges[1].x, edges[1].y))
					_contour_segments.append(seg)


func _check_iso_edge(ax: float, az: float, bx: float, bz: float, ha: float, hb: float, level: float, out: Array[Vector2]) -> void:
	if (ha < level and hb >= level) or (hb < level and ha >= level):
		var t := (level - ha) / (hb - ha)
		out.append(Vector2(lerpf(ax, bx, t), lerpf(az, bz, t)))


func _draw() -> void:
	if size.x < 40.0 or size.y < 40.0:
		return
	if _last_size != size or _river_poly.is_empty():
		_rebuild_geometry()

	var ink := Color(0.20, 0.14, 0.09, 0.90)
	var soft_ink := Color(0.32, 0.23, 0.15, 0.52)
	var active_ink := Color(0.18, 0.34, 0.16, 0.88)
	var font_bold := UITheme.get_bold_font()
	var font_reg := UITheme.get_regular_font()

	for seg in _contour_segments:
		draw_line(seg[0], seg[1], Color(0.36, 0.26, 0.16, 0.22), 1.1, true)

	if _river_poly.size() >= 3:
		draw_colored_polygon(_river_poly, Color(0.34, 0.56, 0.62, 0.32))
	if _bank_left.size() >= 2:
		draw_polyline(_bank_left, Color(0.22, 0.32, 0.36, 0.75), 1.8, true)
	if _bank_right.size() >= 2:
		draw_polyline(_bank_right, Color(0.22, 0.32, 0.36, 0.75), 1.8, true)

	# Meadow Clearing
	var meadow_pt := _world_to_map(2.0, 2.0)
	var meadow_rx := (_world_to_map(22.0, 2.0).x - meadow_pt.x)
	_draw_dashed_ellipse(meadow_pt, Vector2(meadow_rx, meadow_rx * 0.92), Color(0.25, 0.38, 0.18, 0.58), 1.6, 26)
	for offset in [Vector2(-18, -10), Vector2(14, 18), Vector2(-10, 24), Vector2(22, -16)]:
		_draw_grass_tuft(meadow_pt + offset, Color(0.26, 0.38, 0.18, 0.62))

	# Main Stone Trail from Base Camp north to Meadow
	var trail_pts: Array[Vector2] = []
	var tz := 46.0
	while tz >= 16.0:
		var tx := 2.4 * sin((tz - 22.0) * 0.09)
		trail_pts.append(_world_to_map(tx, tz))
		tz -= 2.2
	for i in range(0, trail_pts.size() - 1, 2):
		draw_line(trail_pts[i], trail_pts[i + 1], Color(0.34, 0.22, 0.12, 0.80), 2.2, true)

	# Trail branches to Bridge, Bamboo Grove, Banyan, Lookout
	var branch_pairs := [
		[_world_to_map(6.0, 8.0), _world_to_map(22.2, 6.0)],
		[_world_to_map(-6.0, 4.0), _world_to_map(-28.0, -14.0)],
		[_world_to_map(0.0, -6.0), _world_to_map(-4.0, -34.0)],
		[_world_to_map(25.0, 2.0), _world_to_map(38.0, -26.0)],
	]
	for bp in branch_pairs:
		draw_line(bp[0], bp[1], Color(0.36, 0.26, 0.16, 0.36), 1.4, true)

	# Wooden Footbridge symbol across stream at (22.2, 6.0)
	var bridge_pt := _world_to_map(22.2, 6.0)
	draw_line(bridge_pt + Vector2(-11, -3), bridge_pt + Vector2(11, -3), Color(0.42, 0.26, 0.12, 0.95), 2.5, true)
	draw_line(bridge_pt + Vector2(-11, 3), bridge_pt + Vector2(11, 3), Color(0.42, 0.26, 0.12, 0.95), 2.5, true)
	_draw_map_label_centered(font_bold, bridge_pt + Vector2(0, 16), "WOODEN BRIDGE", 10, Color(0.18, 0.28, 0.34, 0.95))

	# Bamboo Grove (NW)
	var bamboo_pt := _world_to_map(-28.0, -14.0)
	_draw_dashed_ellipse(bamboo_pt, Vector2(56.0, 34.0), active_ink, 1.5, 22)
	_draw_bamboo_glyph(bamboo_pt + Vector2(-48, 2), active_ink)
	_draw_map_label_centered(font_bold, bamboo_pt + Vector2(6, -3), "BAMBOO GROVE", 11, active_ink)
	_draw_map_label_centered(font_reg, bamboo_pt + Vector2(6, 11), "Peafowl (Ch. 3)", 10, soft_ink)

	# Ancient Banyan Sanctuary (Far North)
	var banyan_pt := _world_to_map(-4.0, -34.0)
	_draw_dashed_ellipse(banyan_pt, Vector2(56.0, 28.0), active_ink, 1.5, 22)
	_draw_map_label_centered(font_bold, banyan_pt + Vector2(0, -3), "ANCIENT BANYAN", 11, active_ink)
	_draw_map_label_centered(font_reg, banyan_pt + Vector2(0, 11), "Sambar Stag (Ch. 4)", 10, soft_ink)

	# Lookout Ridge Tower (NE)
	var lookout_pt := _world_to_map(38.0, -26.0)
	_draw_dashed_ellipse(lookout_pt, Vector2(54.0, 32.0), Color(0.48, 0.26, 0.18, 0.85), 1.5, 22)
	_draw_map_label_centered(font_bold, lookout_pt + Vector2(0, -3), "LOOKOUT RIDGE", 11, Color(0.46, 0.24, 0.16, 0.95))
	_draw_map_label_centered(font_reg, lookout_pt + Vector2(0, 11), "Ghost Leopard (Ch. 5)", 10, soft_ink)

	# Base Camp (South)
	var camp_pt := _world_to_map(0.0, 48.0)
	_draw_tent_icon(camp_pt, ink)
	_draw_map_label_centered(font_bold, camp_pt + Vector2(0, 20), "BASE CAMP (Maya · Tariq · Kavi)", 11, ink)

	_draw_map_label_centered(font_bold, meadow_pt + Vector2(-8, -2), "MEADOW CLEARING", 11, Color(0.18, 0.28, 0.14, 0.95))
	_draw_map_label_centered(font_reg, meadow_pt + Vector2(-8, 12), "Axis Deer Herd", 10, soft_ink)

	# Kavi's Tracker Intel Ping
	if GameState.kavi_intel_zone != "":
		var kpos := meadow_pt
		match GameState.kavi_intel_zone:
			"wooden_bridge": kpos = bridge_pt
			"bamboo_grove": kpos = bamboo_pt
			"banyan_sanctuary": kpos = banyan_pt
			"lookout_ridge": kpos = lookout_pt
		draw_arc(kpos, 26.0, 0.0, TAU, 28, Color(0.84, 0.50, 0.10, 0.92), 2.4, true)
		_draw_map_label_centered(font_bold, kpos + Vector2(0, -28), "★ KAVI SIGHTING", 10, Color(0.68, 0.34, 0.06, 1.0))

	var rose_c := Vector2(MAP_PAD + 44.0, size.y - MAP_PAD - 44.0)
	_draw_compass_rose(rose_c, font_bold, ink)

	var wind_c := Vector2(size.x - MAP_PAD - 48.0, size.y - MAP_PAD - 42.0)
	_draw_wind_indicator(wind_c, font_reg, ink)

	# Player Arrow
	var p_map := _world_to_map(GameState.player_pos.x, GameState.player_pos.z)
	var fwd_2d := Vector2(-sin(GameState.player_yaw), -cos(GameState.player_yaw)).normalized()
	var side_2d := Vector2(-fwd_2d.y, fwd_2d.x)
	var cone := PackedVector2Array([
		p_map,
		p_map + (fwd_2d * 24.0 + side_2d * 11.0),
		p_map + (fwd_2d * 24.0 - side_2d * 11.0),
	])
	draw_colored_polygon(cone, Color(0.75, 0.22, 0.16, 0.22))
	var tip := p_map + fwd_2d * 12.5
	var left_w := p_map - fwd_2d * 5.0 + side_2d * 6.5
	var right_w := p_map - fwd_2d * 5.0 - side_2d * 6.5
	var arrow_poly := PackedVector2Array([tip, left_w, p_map - fwd_2d * 2.0, right_w])
	draw_colored_polygon(arrow_poly, Color(0.76, 0.16, 0.12, 0.96))
	draw_polyline(PackedVector2Array([tip, left_w, p_map - fwd_2d * 2.0, right_w, tip]), Color(0.14, 0.08, 0.06, 0.95), 1.4, true)
	draw_circle(p_map, 3.5, Color(0.98, 0.94, 0.84, 1.0))
	_draw_map_label(font_bold, p_map + Vector2(10, -6), "YOU", 11, Color(0.72, 0.14, 0.10, 1.0))


func _draw_map_label(f: Font, pos: Vector2, txt: String, sz: int, col: Color) -> void:
	draw_string(f, pos, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)


func _draw_map_label_centered(f: Font, center_pos: Vector2, txt: String, sz: int, col: Color) -> void:
	var w := 180.0
	draw_string(f, center_pos - Vector2(w * 0.5, 0.0), txt, HORIZONTAL_ALIGNMENT_CENTER, w, sz, col)


func _draw_dashed_ellipse(center: Vector2, radii: Vector2, col: Color, width: float, segs: int) -> void:
	for i in range(0, segs, 2):
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var p0 := center + Vector2(cos(a0) * radii.x, sin(a0) * radii.y)
		var p1 := center + Vector2(cos(a1) * radii.x, sin(a1) * radii.y)
		draw_line(p0, p1, col, width, true)


func _draw_tent_icon(pos: Vector2, col: Color) -> void:
	var pts := PackedVector2Array([
		pos + Vector2(-9, 6),
		pos + Vector2(0, -8),
		pos + Vector2(9, 6),
		pos + Vector2(-9, 6),
	])
	draw_colored_polygon(pts, Color(0.68, 0.52, 0.32, 0.55))
	draw_polyline(pts, col, 1.6, true)
	draw_line(pos + Vector2(0, -8), pos + Vector2(0, 6), col, 1.2, true)


func _draw_grass_tuft(pos: Vector2, col: Color) -> void:
	draw_line(pos, pos + Vector2(-4, -7), col, 1.2, true)
	draw_line(pos, pos + Vector2(0, -9), col, 1.2, true)
	draw_line(pos, pos + Vector2(4, -7), col, 1.2, true)


func _draw_bamboo_glyph(pos: Vector2, col: Color) -> void:
	for dx in [-4.0, 2.0]:
		draw_line(pos + Vector2(dx, 6), pos + Vector2(dx, -10), col, 1.4, true)
		draw_line(pos + Vector2(dx - 2, -2), pos + Vector2(dx + 2, -2), col, 1.2, true)


func _draw_compass_rose(center: Vector2, f: Font, col: Color) -> void:
	draw_arc(center, 22.0, 0.0, TAU, 32, col, 1.3, true)
	draw_line(center + Vector2(0, -25), center + Vector2(0, 25), col, 1.1, true)
	draw_line(center + Vector2(-25, 0), center + Vector2(25, 0), col, 1.1, true)
	var n_tri := PackedVector2Array([center + Vector2(0, -22), center + Vector2(-4, -6), center + Vector2(4, -6)])
	draw_colored_polygon(n_tri, Color(0.74, 0.18, 0.14, 0.9))
	draw_string(f, center + Vector2(-4, -27), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.74, 0.18, 0.14, 1.0))
	draw_string(f, center + Vector2(26, 4), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
	draw_string(f, center + Vector2(-4, 36), "S", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)
	draw_string(f, center + Vector2(-36, 4), "W", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, col)


func _draw_wind_indicator(center: Vector2, f: Font, col: Color) -> void:
	var w2d := Vector2(GameState.wind_dir.x, GameState.wind_dir.z).normalized()
	draw_arc(center, 18.0, 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.45), 1.0, true)
	var p0 := center - w2d * 13.0
	var p1 := center + w2d * 13.0
	draw_line(p0, p1, Color(0.20, 0.42, 0.46, 0.90), 2.0, true)
	var side := Vector2(-w2d.y, w2d.x)
	draw_line(p1, p1 - w2d * 5.0 + side * 4.0, Color(0.20, 0.42, 0.46, 0.90), 1.8, true)
	draw_line(p1, p1 - w2d * 5.0 - side * 4.0, Color(0.20, 0.42, 0.46, 0.90), 1.8, true)
	draw_string(f, center + Vector2(-28, 30), "Wind: %s" % GameState.get_wind_cardinal(), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, col)
