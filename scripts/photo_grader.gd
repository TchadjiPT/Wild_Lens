class_name PhotoGrader
extends RefCounted


static func grade_shot(
	cam: Camera3D,
	subject_nodes: Array,
	focus_quality: float,
	lighting_mult: float,
	lighting_label: String,
	space_state: PhysicsDirectSpaceState3D,
	exclude_rids: Array[RID],
	herd_spooked: bool = false,
	has_telephoto_200mm: bool = false,
	has_telephoto_300mm: bool = false
) -> Dictionary:
	var best_result := {
		"has_subject": false,
		"total": 0,
		"rank": "-",
		"species_key": "",
		"species_name": "",
		"behavior_key": "",
		"behavior_label": "Empty Frame",
		"clarity": 0,
		"behavior": 0,
		"composition": 0,
		"ethics": 0,
		"distance_m": 0.0,
		"herd_count": 0,
		"herd_spooked": herd_spooked,
		"lighting": lighting_label,
		"credit_value": 0,
		"feedback": "No wildlife clearly framed. Raise your lens, wait for an unobstructed view, and focus with [Q].",
	}

	var vp_size := cam.get_viewport().get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		vp_size = Vector2(1280.0, 720.0)

	var candidates: Array[Dictionary] = []
	var clear_count := 0

	for d in subject_nodes:
		if not is_instance_valid(d) or not d.has_method("get_photo_anchor"):
			continue
		var body_pos: Vector3 = d.get_photo_anchor()
		var head_pos: Vector3 = d.get_head_anchor()
		if cam.is_position_behind(body_pos):
			continue

		var dist := cam.global_position.distance_to(body_pos)
		if dist > 135.0 or dist < 1.2:
			continue

		var screen_pos := cam.unproject_position(body_pos)
		var uv := Vector2(screen_pos.x / vp_size.x, screen_pos.y / vp_size.y)
		if uv.x < 0.04 or uv.x > 0.96 or uv.y < 0.06 or uv.y > 0.94:
			continue

		var d_rid: RID = d.get_rid() if d is CollisionObject3D else RID()
		var body_clear := _has_line_of_sight(space_state, cam.global_position, body_pos, d_rid, exclude_rids)
		var head_clear := _has_line_of_sight(space_state, cam.global_position, head_pos, d_rid, exclude_rids)
		if not body_clear and not head_clear:
			continue

		clear_count += 1
		candidates.append({
			"subject": d,
			"dist": dist,
			"uv": uv,
			"body_clear": body_clear,
			"head_clear": head_clear,
		})

	if candidates.is_empty():
		return best_result

	var chosen: Dictionary = candidates[0]
	var chosen_metric := -1e9
	for c in candidates:
		var uv_c: Vector2 = c["uv"]
		var center_pen := uv_c.distance_to(Vector2(0.5, 0.5)) * 2.0
		var vis_bonus := 1.0 if (c["body_clear"] and c["head_clear"]) else 0.4
		var m := vis_bonus * 2.0 - center_pen - float(c["dist"]) * 0.015
		if m > chosen_metric:
			chosen_metric = m
			chosen = c

	var subj: Node3D = chosen["subject"]
	var dist: float = chosen["dist"]
	var uv: Vector2 = chosen["uv"]
	var both_clear: bool = chosen["body_clear"] and chosen["head_clear"]

	var species_key: String = subj.get_species_key() if subj.has_method("get_species_key") else "axis_deer"
	var species_name: String = subj.get_species_name() if subj.has_method("get_species_name") else "Jungle Axis Deer"

	# 1. SUBJECT CLARITY (0 - 35)
	var focus_pts := clampf(focus_quality, 0.0, 1.0) * 15.0
	var vis_pts := 10.0 if both_clear else 5.5
	var half_fov_rad := deg_to_rad(cam.fov * 0.5)
	var span_m := maxf(0.1, 2.0 * dist * tan(half_fov_rad))
	var target_span := 1.35
	if species_key == "peafowl":
		target_span = 0.85
	elif species_key == "sambar":
		target_span = 1.75
	elif species_key == "leopard":
		target_span = 1.45
	var fill_ratio := target_span / span_m
	var size_score := 0.0
	if fill_ratio >= 0.12 and fill_ratio <= 0.62:
		size_score = 10.0
	elif fill_ratio < 0.12:
		size_score = clampf(fill_ratio / 0.12, 0.22, 1.0) * 10.0
	else:
		size_score = clampf(1.0 - (fill_ratio - 0.62) * 1.3, 0.48, 1.0) * 10.0

	var lens_clarity_bonus := 0.0
	if has_telephoto_300mm and dist >= 18.0:
		lens_clarity_bonus = 4.0
	elif has_telephoto_200mm and dist >= 22.0:
		lens_clarity_bonus = 3.0
	var clarity_score := int(round(clampf(focus_pts + vis_pts + size_score + lens_clarity_bonus, 0.0, 35.0)))

	# 2. BEHAVIOR (0 - 25)
	var bkey: String = subj.get_behavior_key() if subj.has_method("get_behavior_key") else "grazing"
	var blabel: String = subj.get_behavior_label() if subj.has_method("get_behavior_label") else "Observing"
	var beh_pts := 17.0
	if bkey == "drinking":
		beh_pts = 24.0
		if subj.get("is_buck"):
			beh_pts += 1.0
	elif bkey == "grazing":
		beh_pts = 22.0
		if subj.has_method("is_head_down") and subj.is_head_down():
			beh_pts += 2.0
		if subj.get("is_buck"):
			beh_pts += 1.0
	elif bkey == "peafowl" or bkey == "sambar" or bkey == "leopard":
		beh_pts = 24.0 if bkey == "leopard" else 23.0
	elif bkey == "alert":
		beh_pts = 18.0
	elif bkey == "fleeing":
		beh_pts = 14.0
	var behavior_score := int(round(clampf(beh_pts, 0.0, 25.0)))

	# 3. COMPOSITION (0 - 25)
	var thirds_pts := [
		Vector2(0.333, 0.333),
		Vector2(0.667, 0.333),
		Vector2(0.333, 0.667),
		Vector2(0.667, 0.667),
		Vector2(0.500, 0.480),
	]
	var min_comp_dist := 1.0
	for tp in thirds_pts:
		min_comp_dist = minf(min_comp_dist, uv.distance_to(tp))
	var placement_pts := clampf(1.0 - min_comp_dist / 0.35, 0.15, 1.0) * 13.0

	var subj_fwd: Vector3 = -subj.global_transform.basis.z
	subj_fwd.y = 0.0
	subj_fwd = subj_fwd.normalized()
	var to_cam: Vector3 = cam.global_position - subj.global_position
	to_cam.y = 0.0
	to_cam = to_cam.normalized()
	var angle_dot := subj_fwd.dot(to_cam)
	var angle_pts := 8.0 if angle_dot >= -0.25 else lerpf(8.0, 3.0, clampf((-angle_dot - 0.25) / 0.75, 0.0, 1.0))

	var herd_bonus := 4.0 if clear_count >= 2 else 0.0
	var comp_score := int(round(clampf((placement_pts + angle_pts + herd_bonus) * lighting_mult, 0.0, 25.0)))

	# 4. ETHICS (0 - 15)
	var ethics_score := 15
	var feedback := "Peaceful field observation. Clean lighting and natural framing."
	var is_subj_spooked := bkey == "fleeing" or (species_key == "axis_deer" and bkey == "drinking" and herd_spooked)
	if bkey == "drinking":
		if herd_spooked:
			ethics_score = 7
			feedback = "Riverbank drinking captured, though part of the herd was spooked nearby."
		else:
			ethics_score = 15
			feedback = "Rare riverbank drinking pose captured peacefully without disturbing the herd!"
	elif bkey == "grazing":
		ethics_score = 15
		if clear_count >= 2:
			feedback = "Lovely herd composition! Undisturbed wildlife in natural light."
		elif focus_quality < 0.72:
			feedback = "Calm subject—hold [Q] or crouch to sharpen focus even further."
	elif bkey == "peafowl":
		ethics_score = 15
		feedback = "Vivid Bamboo Grove Peafowl frame! Trade with Tariq or log with Dr. Maya Lin."
	elif bkey == "sambar":
		ethics_score = 15
		feedback = "Majestic Great Sambar Stag documented beneath the northern canopy!"
	elif bkey == "leopard":
		ethics_score = 15
		feedback = "Extraordinary ethical encounter with the elusive Ghost Leopard!"
	elif bkey == "alert":
		ethics_score = 10
		feedback = "Tense alert posture captured! Back off or crouch to let the animal settle."
	elif bkey == "fleeing":
		ethics_score = 2
		feedback = "Ethics penalty: Wildlife was spooked. Approach crouched, downwind, and quieter."

	var total := clampi(clarity_score + behavior_score + comp_score + ethics_score, 0, 100)
	var rank := "D"
	if total >= 88:
		rank = "S"
	elif total >= 74:
		rank = "A"
	elif total >= 58:
		rank = "B"
	elif total >= 40:
		rank = "C"

	var rarity_mult := 1.0
	if species_key == "peafowl":
		rarity_mult = 1.45
	elif species_key == "sambar":
		rarity_mult = 1.80
	elif species_key == "leopard":
		rarity_mult = 2.60
	elif bkey == "drinking":
		rarity_mult = 1.35
	if is_subj_spooked:
		rarity_mult *= 0.65
	var credit_value := int(round(maxf(12.0, (float(total) * 0.45) * rarity_mult)))

	return {
		"has_subject": true,
		"total": total,
		"rank": rank,
		"species_key": species_key,
		"species_name": species_name,
		"behavior_key": bkey,
		"behavior_label": blabel,
		"clarity": clarity_score,
		"behavior": behavior_score,
		"composition": comp_score,
		"ethics": ethics_score,
		"distance_m": snappedf(dist, 0.1),
		"herd_count": clear_count,
		"herd_spooked": herd_spooked,
		"lighting": lighting_label,
		"credit_value": credit_value,
		"feedback": feedback,
	}


static func _has_line_of_sight(
	space_state: PhysicsDirectSpaceState3D,
	from_pos: Vector3,
	to_pos: Vector3,
	target_rid: RID,
	exclude_rids: Array[RID]
) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from_pos, to_pos)
	query.exclude = exclude_rids
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit := space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	var hit_rid: RID = hit.get("rid", RID())
	return hit_rid == target_rid
