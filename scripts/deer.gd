class_name Deer
extends CharacterBody3D

enum State {
	GRAZING,
	ALERT,
	FLEEING,
	DRINKING,
}

@export var is_buck: bool = false
@export var model_scale: float = 1.0
@export var walk_speed: float = 1.45
@export var flee_speed: float = 8.6

var herd: Node = null
var state: State = State.GRAZING
var awareness: float = 0.0  # 0.0 = calm, 0.42+ = Alert, 1.0+ = Flee

var _home_pos: Vector3 = Vector3.ZERO
var _move_target: Vector3 = Vector3.ZERO
var _drink_look_target: Vector3 = Vector3.ZERO
var _graze_pause_timer: float = 2.0
var _is_head_down_grazing: bool = true
var _drink_thirst_timer: float = 18.0
var _drink_duration_timer: float = 0.0
var _drink_at_water: bool = false
var _alert_timer: float = 0.0
var _flee_recover_timer: float = 0.0
var _last_threat_pos: Vector3 = Vector3.ZERO
var _anim_phase: float = 0.0
var _snort_cooldown: float = 0.0
var _hoof_cooldown: float = 0.0

# Articulated visual nodes
var _visual_root: Node3D
var _body: Node3D
var _neck: Node3D
var _head: Node3D
var _ear_l: Node3D
var _ear_r: Node3D
var _tail: Node3D
var _leg_fl: Node3D
var _leg_fr: Node3D
var _leg_bl: Node3D
var _leg_br: Node3D
var _shin_fl: Node3D
var _shin_fr: Node3D
var _shin_bl: Node3D
var _shin_br: Node3D

var _sfx_player: AudioStreamPlayer3D
var _snort_stream: AudioStream
var _hooves_stream: AudioStream

# Smooth animation channels
var _neck_pitch: float = -0.75
var _head_pitch: float = 0.35
var _tail_lift: float = 0.0
var _body_base_y: float = 0.88
var _sense_accum: float = 0.0
var _far_sim_accum: float = 0.0
var _player_ref: Node3D = null
var _vis_notifier: VisibleOnScreenNotifier3D


func _ready() -> void:
	add_to_group("photo_subject")
	_anim_phase = randf() * TAU
	_sense_accum = randf_range(0.0, 0.12)
	_home_pos = global_position
	_move_target = _home_pos
	_graze_pause_timer = randf_range(1.5, 5.5)
	_is_head_down_grazing = randf() > 0.25
	# Stagger thirst timers; deer positioned closer to eastern riverbank get thirsty sooner
	if global_position.x > 4.0:
		_drink_thirst_timer = randf_range(6.0, 11.0)
	else:
		_drink_thirst_timer = randf_range(18.0, 34.0)

	_snort_stream = load("res://assets/audio/sfx/deer_alert_snort.wav")
	_hooves_stream = load("res://assets/audio/sfx/deer_hooves_flee.wav")

	_vis_notifier = VisibleOnScreenNotifier3D.new()
	_vis_notifier.aabb = AABB(Vector3(-0.9, 0.0, -1.2), Vector3(1.8, 2.1, 2.4))
	add_child(_vis_notifier)

	_setup_visual_model()
	_setup_audio()


func _setup_visual_model() -> void:
	var model_path := "res://assets/models/deer_buck.glb" if is_buck else "res://assets/models/deer_doe.glb"
	var packed: PackedScene = load(model_path)
	if packed != null:
		_visual_root = packed.instantiate()
		_visual_root.scale = Vector3.ONE * model_scale
		add_child(_visual_root)
		JungleMaterials.apply_materials_recursive(_visual_root)

		_body = _visual_root.find_child("Body", true, false) as Node3D
		_neck = _visual_root.find_child("Neck", true, false) as Node3D
		_head = _visual_root.find_child("Head", true, false) as Node3D
		_ear_l = _visual_root.find_child("EarL", true, false) as Node3D
		_ear_r = _visual_root.find_child("EarR", true, false) as Node3D
		_tail = _visual_root.find_child("Tail", true, false) as Node3D
		_leg_fl = _visual_root.find_child("LegFL", true, false) as Node3D
		_leg_fr = _visual_root.find_child("LegFR", true, false) as Node3D
		_leg_bl = _visual_root.find_child("LegBL", true, false) as Node3D
		_leg_br = _visual_root.find_child("LegBR", true, false) as Node3D
		_shin_fl = _visual_root.find_child("ShinFL", true, false) as Node3D
		_shin_fr = _visual_root.find_child("ShinFR", true, false) as Node3D
		_shin_bl = _visual_root.find_child("ShinBL", true, false) as Node3D
		_shin_br = _visual_root.find_child("ShinBR", true, false) as Node3D

		if _body != null:
			_body_base_y = _body.position.y


func _setup_audio() -> void:
	_sfx_player = AudioStreamPlayer3D.new()
	_sfx_player.max_distance = 75.0
	_sfx_player.unit_size = 10.0
	_sfx_player.volume_db = -2.0
	add_child(_sfx_player)


func _physics_process(delta: float) -> void:
	_snort_cooldown = maxf(0.0, _snort_cooldown - delta)
	_hoof_cooldown = maxf(0.0, _hoof_cooldown - delta)

	var dist_sq := global_position.distance_squared_to(GameState.player_pos)
	var on_screen := (_vis_notifier == null or _vis_notifier.is_on_screen())

	# Far & off-screen calm deer tick at ~12Hz to save physics/AI overhead
	if dist_sq > 3364.0 and not on_screen and state == State.GRAZING:  # > 58m
		_far_sim_accum += delta
		if _far_sim_accum < 0.08:
			return
		var step_dt := _far_sim_accum
		_far_sim_accum = 0.0
		_evaluate_senses(step_dt)
		_run_state_machine(step_dt)
		_apply_gravity_and_move(step_dt)
		return

	_sense_accum += delta
	if _sense_accum >= 0.12:
		var sense_dt := _sense_accum
		_sense_accum = 0.0
		_evaluate_senses(sense_dt)

	_run_state_machine(delta)
	_apply_gravity_and_move(delta)
	if on_screen and dist_sq < 3600.0:  # < 60m
		_animate_procedural(delta)


func _evaluate_senses(delta: float) -> void:
	if not GameState.has_entered_valley:
		return

	if _player_ref == null or not is_instance_valid(_player_ref):
		_player_ref = get_tree().get_first_node_in_group("player") as Node3D
	var player := _player_ref
	if player == null:
		return

	var p_pos: Vector3 = player.global_position
	var to_player := p_pos - global_position
	var dist := Vector2(to_player.x, to_player.z).length()

	var p_vis: float = float(player.get("current_visibility")) if player.get("current_visibility") != null else 1.0
	var p_noise: float = float(player.get("current_noise")) if player.get("current_noise") != null else 0.0

	var gain := 0.0

	# 1. Sight check (attenuated by mist, rain, and night darkness)
	var is_dark := GameState.time_of_day < 0.21 or GameState.time_of_day >= 0.80
	var weather_vis := lerpf(1.0, 0.72, clampf(GameState.mist_intensity * 0.5 + GameState.rain_intensity * 0.45, 0.0, 1.0))
	if is_dark:
		weather_vis *= 0.82
	var max_sight := (46.0 if state == State.ALERT else 38.0) * p_vis * weather_vis
	if dist < max_sight:
		var fwd := -global_transform.basis.z
		fwd.y = 0.0
		var dir_xz := Vector3(to_player.x, 0.0, to_player.z).normalized()
		var cos_half_fov := cos(deg_to_rad(105.0 if state == State.ALERT else 72.0))
		if fwd.normalized().dot(dir_xz) >= cos_half_fov or dist < 6.5:
			if _can_see_player(player):
				var closeness := clampf(1.0 - dist / maxf(max_sight, 1.0), 0.05, 1.0)
				gain += closeness * (0.95 if p_vis > 0.6 else 0.42)
				_last_threat_pos = p_pos

	# 2. Hearing check (continuous footsteps / grass rustle)
	var hear_range := p_noise * 26.0
	if dist < hear_range and p_noise > 0.12:
		var hear_strength := clampf(1.0 - dist / maxf(hear_range, 1.0), 0.1, 1.0)
		gain += hear_strength * (0.85 if p_noise > 0.65 else 0.45)
		_last_threat_pos = p_pos

	# 3. Wind / Scent check (stronger wind carries scent farther, heavy rain washes scent down slightly)
	if GameState.scent_mask_timer <= 0.0:
		var poncho_mult := 0.65 if bool(GameState.gear_owned.get("scent_poncho", false)) else 1.0
		var to_deer_from_player := Vector3(global_position.x - p_pos.x, 0.0, global_position.z - p_pos.z)
		if to_deer_from_player.length() > 0.5:
			var scent_align := to_deer_from_player.normalized().dot(GameState.wind_dir)
			if scent_align > 0.22:
				var wind_carry := clampf(GameState.wind_speed_kts / 8.0, 0.78, 1.32) * lerpf(1.0, 0.76, GameState.rain_intensity)
				var scent_range := (36.0 if not GameState.player_crouched else 26.0) * (0.55 + 0.45 * scent_align) * wind_carry * poncho_mult
				if dist < scent_range:
					var scent_str := clampf(1.0 - dist / scent_range, 0.05, 1.0)
					gain += scent_str * 0.55
					_last_threat_pos = p_pos
			elif dist < 5.0 * poncho_mult:
				gain += 0.35
				_last_threat_pos = p_pos

	if gain > 0.0:
		awareness = minf(1.25, awareness + gain * delta)
	else:
		var decay := 0.18 if state == State.ALERT else 0.25
		awareness = maxf(0.0, awareness - decay * delta)


func _can_see_player(player: Node) -> bool:
	var eye_pos := global_position + Vector3(0, 1.25 * model_scale, 0)
	var p_height := 0.65 if GameState.player_crouched else 1.25
	var target_pos: Vector3 = player.global_position + Vector3(0, p_height, 0)
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(eye_pos, target_pos)
	var excl: Array[RID] = [get_rid()]
	if player is CollisionObject3D:
		excl.append(player.get_rid())
	q.exclude = excl
	q.collide_with_areas = false
	q.collide_with_bodies = true
	var hit := space.intersect_ray(q)
	return hit.is_empty()


func receive_noise_impulse(source_pos: Vector3, max_radius: float, strength: float) -> void:
	var dist := global_position.distance_to(source_pos)
	if dist > max_radius:
		return
	var falloff := clampf(1.0 - dist / max_radius, 0.15, 1.0)
	awareness = minf(1.25, awareness + strength * falloff)
	_last_threat_pos = source_pos
	if awareness >= 1.0 and state != State.FLEEING:
		_enter_flee(source_pos)
	elif awareness >= 0.42 and (state == State.GRAZING or state == State.DRINKING):
		_enter_alert(source_pos)


func notify_herd_alert(source_pos: Vector3) -> void:
	if state == State.GRAZING or state == State.DRINKING:
		awareness = maxf(awareness, 0.48)
		_enter_alert(source_pos)


func notify_herd_flee(source_pos: Vector3) -> void:
	if state != State.FLEEING:
		awareness = 1.05
		_enter_flee(source_pos)


func _enter_alert(threat_pos: Vector3) -> void:
	state = State.ALERT
	_alert_timer = 0.0
	_last_threat_pos = threat_pos
	_is_head_down_grazing = false
	_drink_at_water = false
	if _snort_cooldown <= 0.0 and _sfx_player != null and _snort_stream != null:
		_sfx_player.stream = _snort_stream
		_sfx_player.pitch_scale = randf_range(0.92, 1.08)
		_sfx_player.play()
		_snort_cooldown = 4.0
	if herd != null and herd.has_method("broadcast_alert"):
		herd.broadcast_alert(self, threat_pos)


func _enter_flee(threat_pos: Vector3) -> void:
	state = State.FLEEING
	_last_threat_pos = threat_pos
	_flee_recover_timer = 0.0
	_is_head_down_grazing = false
	_drink_at_water = false
	if herd != null and herd.has_method("get_refuge_point"):
		_move_target = herd.get_refuge_point(global_position, threat_pos)
	else:
		var away := (global_position - threat_pos)
		away.y = 0.0
		_move_target = global_position + away.normalized() * 52.0
	if _hoof_cooldown <= 0.0 and _sfx_player != null and _hooves_stream != null:
		_sfx_player.stream = _hooves_stream
		_sfx_player.pitch_scale = randf_range(0.94, 1.06)
		_sfx_player.play()
		_hoof_cooldown = 2.6
	if herd != null and herd.has_method("broadcast_flee"):
		herd.broadcast_flee(self, threat_pos)


func _enter_drinking() -> void:
	state = State.DRINKING
	_drink_at_water = false
	_drink_duration_timer = randf_range(12.0, 19.0)
	_pick_riverbank_drink_spot()


func _run_state_machine(delta: float) -> void:
	if state == State.GRAZING:
		if awareness >= 1.0:
			_enter_flee(_last_threat_pos)
			return
		elif awareness >= 0.44:
			_enter_alert(_last_threat_pos)
			return

		if GameState.has_entered_valley:
			_drink_thirst_timer -= delta
			if _drink_thirst_timer <= 0.0:
				var drinking_now := 0
				if herd != null and herd.has_method("get_drinking_count"):
					drinking_now = int(herd.get_drinking_count())
				if drinking_now < 2 and awareness < 0.25:
					_enter_drinking()
					return
				_drink_thirst_timer = randf_range(8.0, 15.0)

		var dist_to_target := Vector2(_move_target.x - global_position.x, _move_target.z - global_position.z).length()
		if dist_to_target < 1.0:
			velocity.x = lerpf(velocity.x, 0.0, delta * 5.0)
			velocity.z = lerpf(velocity.z, 0.0, delta * 5.0)
			_graze_pause_timer -= delta
			if _graze_pause_timer <= 0.0:
				if randf() < 0.55:
					_is_head_down_grazing = not _is_head_down_grazing
					_graze_pause_timer = randf_range(2.5, 6.0)
				else:
					_pick_new_graze_spot()
					_is_head_down_grazing = false
					_graze_pause_timer = randf_range(3.0, 6.5)
		else:
			_steer_toward(_move_target, walk_speed, delta)

	elif state == State.DRINKING:
		if awareness >= 1.0:
			_enter_flee(_last_threat_pos)
			return
		elif awareness >= 0.44:
			_enter_alert(_last_threat_pos)
			return

		var dist_to_water := Vector2(_move_target.x - global_position.x, _move_target.z - global_position.z).length()
		if not _drink_at_water:
			if dist_to_water < 1.05:
				_drink_at_water = true
			else:
				_steer_toward(_move_target, walk_speed * 1.08, delta)
		else:
			velocity.x = lerpf(velocity.x, 0.0, delta * 6.0)
			velocity.z = lerpf(velocity.z, 0.0, delta * 6.0)
			_face_point(_drink_look_target, delta * 3.5)
			_drink_duration_timer -= delta
			if _drink_duration_timer <= 0.0:
				state = State.GRAZING
				_drink_at_water = false
				_drink_thirst_timer = randf_range(24.0, 42.0)
				_is_head_down_grazing = false
				_pick_new_graze_spot()

	elif state == State.ALERT:
		_alert_timer += delta
		velocity.x = lerpf(velocity.x, 0.0, delta * 7.0)
		velocity.z = lerpf(velocity.z, 0.0, delta * 7.0)
		_face_point(_last_threat_pos, delta * 4.2)

		if awareness >= 1.0:
			_enter_flee(_last_threat_pos)
			return
		elif awareness < 0.20 and _alert_timer > 3.0:
			state = State.GRAZING
			_is_head_down_grazing = true
			_graze_pause_timer = randf_range(2.0, 4.5)

	elif state == State.FLEEING:
		var dist_refuge := Vector2(_move_target.x - global_position.x, _move_target.z - global_position.z).length()
		if dist_refuge > 3.2:
			_steer_toward(_move_target, flee_speed, delta)
			if _hoof_cooldown <= 0.0 and _sfx_player != null and _hooves_stream != null:
				_sfx_player.stream = _hooves_stream
				_sfx_player.pitch_scale = randf_range(0.95, 1.08)
				_sfx_player.play()
				_hoof_cooldown = 0.85
		else:
			velocity.x = lerpf(velocity.x, 0.0, delta * 4.0)
			velocity.z = lerpf(velocity.z, 0.0, delta * 4.0)
			_flee_recover_timer += delta
			var player_dist := global_position.distance_to(GameState.player_pos)
			if _flee_recover_timer > 16.0 and player_dist > 34.0 and awareness < 0.25:
				state = State.GRAZING
				_drink_thirst_timer = randf_range(16.0, 28.0)
				_pick_new_graze_spot()


func _pick_riverbank_drink_spot() -> void:
	for _attempt in range(10):
		var z := randf_range(-10.5, 10.5)
		var sx := ValleyTerrainData.get_stream_center_x(z)
		var sw := ValleyTerrainData.get_stream_half_width(z)
		# Scan from western bank inward toward water's edge to find exact shoreline height
		var best_x := sx - sw * 1.02
		var best_diff := 999.0
		var x := sx - sw * 1.38
		while x <= sx - sw * 0.58:
			var h := ValleyTerrainData.get_height(x, z)
			var diff := absf(h - (ValleyTerrainData.WATER_LEVEL + 0.14))
			if diff < best_diff:
				best_diff = diff
				best_x = x
			x += 0.45
		_move_target = Vector3(best_x, 0.0, z)
		_drink_look_target = Vector3(sx, 0.0, z)
		return
	_move_target = Vector3(13.5, 0.0, 1.0)
	_drink_look_target = Vector3(21.0, 0.0, 1.0)


func _pick_new_graze_spot() -> void:
	var center := _home_pos
	if herd != null and herd.has_method("get_graze_center"):
		center = herd.get_graze_center()
	for _attempt in range(8):
		var ang := randf() * TAU
		var rad := randf_range(2.5, 11.5)
		var cx := clampf(center.x + cos(ang) * rad, -34.0, 26.0)
		var cz := clampf(center.z + sin(ang) * rad, -24.0, 22.0)
		if ValleyTerrainData.get_height(cx, cz) >= ValleyTerrainData.WATER_LEVEL + 0.05:
			_move_target = Vector3(cx, 0.0, cz)
			return
	_move_target = Vector3(center.x, 0.0, center.z)


func _steer_toward(target: Vector3, spd: float, delta: float) -> void:
	var dir := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	if dir.length() < 0.05:
		return
	dir = dir.normalized()
	_face_point(target, delta * (7.5 if state == State.FLEEING else 3.2))
	velocity.x = lerpf(velocity.x, dir.x * spd, delta * 6.0)
	velocity.z = lerpf(velocity.z, dir.z * spd, delta * 6.0)


func _face_point(pt: Vector3, weight: float) -> void:
	var to_pt := Vector3(pt.x - global_position.x, 0.0, pt.z - global_position.z)
	if to_pt.length() < 0.1:
		return
	# Deer forward is -Z
	var target_yaw := atan2(-to_pt.x, -to_pt.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, clampf(weight, 0.0, 1.0))


func _apply_gravity_and_move(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = minf(velocity.y, 0.0)
	move_and_slide()
	# Keep softly inside valley outer boundary
	global_position.x = clampf(global_position.x, -76.0, 76.0)
	global_position.z = clampf(global_position.z, -76.0, 76.0)


func _animate_procedural(delta: float) -> void:
	if _body == null:
		return
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	var cycle_rate := 1.6
	if state == State.FLEEING and horiz_speed > 1.5:
		cycle_rate = 10.5
	elif horiz_speed > 0.25:
		cycle_rate = 4.6
	_anim_phase += delta * cycle_rate

	var target_neck := 0.0
	var target_head := 0.0
	var target_head_yaw := 0.0
	var target_tail := 0.0
	var hop_y := 0.0
	var body_pitch := 0.0
	var body_roll := 0.0

	var breath := sin(_anim_phase * 1.15) * 0.012
	if state == State.GRAZING:
		if horiz_speed > 0.25:
			target_neck = -0.24 + 0.07 * sin(_anim_phase * 2.0)
			target_head = 0.16 + 0.04 * cos(_anim_phase * 2.0)
			body_roll = 0.025 * sin(_anim_phase)
		elif _is_head_down_grazing:
			target_neck = -1.22 + 0.08 * sin(_anim_phase * 1.35)
			target_head = 0.48 + 0.09 * cos(_anim_phase * 2.6)
			target_head_yaw = 0.11 * sin(_anim_phase * 0.65)
		else:
			target_neck = -0.06 + 0.03 * sin(_anim_phase * 0.6)
			target_head = 0.04 * sin(_anim_phase * 0.7)
			target_head_yaw = 0.18 * sin(_anim_phase * 0.42)
		target_tail = 0.06 * sin(_anim_phase * 1.1)
	elif state == State.DRINKING:
		if horiz_speed > 0.25 or not _drink_at_water:
			target_neck = -0.32 + 0.06 * sin(_anim_phase * 2.0)
			target_head = 0.20 + 0.04 * cos(_anim_phase * 2.0)
			body_roll = 0.02 * sin(_anim_phase)
		else:
			# Deep graceful dip toward water surface with gentle sipping motion
			target_neck = -1.36 + 0.05 * sin(_anim_phase * 2.1)
			target_head = 0.56 + 0.08 * cos(_anim_phase * 3.2)
			target_head_yaw = 0.05 * sin(_anim_phase * 0.55)
			body_pitch = -0.05
		target_tail = 0.05 * sin(_anim_phase * 1.3)
	elif state == State.ALERT:
		target_neck = 0.14
		target_head = -0.06
		target_head_yaw = 0.14 * sin(_anim_phase * 0.85)
		target_tail = 0.52
	elif state == State.FLEEING:
		target_neck = -0.16 + 0.14 * sin(_anim_phase)
		target_head = 0.12
		target_tail = 1.15
		if horiz_speed > 1.5:
			hop_y = maxf(0.0, sin(_anim_phase)) * 0.28
			body_pitch = 0.18 * cos(_anim_phase)

	_neck_pitch = lerpf(_neck_pitch, target_neck, delta * 6.5)
	_head_pitch = lerpf(_head_pitch, target_head, delta * 7.5)
	_tail_lift = lerpf(_tail_lift, target_tail, delta * 8.0)

	_body.position.y = _body_base_y + hop_y + breath * 0.4
	_body.rotation.x = lerpf(_body.rotation.x, body_pitch, delta * 10.0)
	_body.rotation.z = lerpf(_body.rotation.z, body_roll, delta * 8.0)
	if _neck != null:
		_neck.rotation.x = _neck_pitch
	if _head != null:
		_head.rotation.x = _head_pitch
		_head.rotation.y = lerpf(_head.rotation.y, target_head_yaw, delta * 4.5)
	if _tail != null:
		_tail.rotation.x = _tail_lift

	# Ears perked and swiveling independently when scanning
	var ear_perk := 0.34 if state == State.ALERT else 0.0
	if _ear_l != null:
		_ear_l.rotation.x = lerpf(_ear_l.rotation.x, ear_perk + 0.12 * sin(_anim_phase * 1.9), delta * 8.0)
		_ear_l.rotation.z = lerpf(_ear_l.rotation.z, 0.15 * sin(_anim_phase * 1.3) if state == State.ALERT else 0.0, delta * 6.0)
	if _ear_r != null:
		_ear_r.rotation.x = lerpf(_ear_r.rotation.x, ear_perk - 0.12 * cos(_anim_phase * 1.6), delta * 8.0)
		_ear_r.rotation.z = lerpf(_ear_r.rotation.z, -0.15 * cos(_anim_phase * 1.2) if state == State.ALERT else 0.0, delta * 6.0)

	# Articulated quadruped legs + knee/hock joints
	var amp := clampf(horiz_speed / 2.2, 0.0, 1.0) * (0.68 if state == State.FLEEING else 0.40)
	if state == State.FLEEING and horiz_speed > 1.5:
		var fore_p := _anim_phase
		var hind_p := _anim_phase + 2.2
		var fore := sin(fore_p) * amp
		var hind := sin(hind_p) * amp
		if _leg_fl: _leg_fl.rotation.x = fore
		if _leg_fr: _leg_fr.rotation.x = fore * 0.90
		if _leg_bl: _leg_bl.rotation.x = hind
		if _leg_br: _leg_br.rotation.x = hind * 0.90
		if _shin_fl: _shin_fl.rotation.x = -maxf(0.0, cos(fore_p)) * 0.85
		if _shin_fr: _shin_fr.rotation.x = -maxf(0.0, cos(fore_p)) * 0.78
		if _shin_bl: _shin_bl.rotation.x = maxf(0.0, cos(hind_p)) * 0.72
		if _shin_br: _shin_br.rotation.x = maxf(0.0, cos(hind_p)) * 0.68
	else:
		var p1 := _anim_phase
		var p2 := _anim_phase + PI
		var s1 := sin(p1) * amp
		var s2 := sin(p2) * amp
		if _leg_fl: _leg_fl.rotation.x = s1
		if _leg_br: _leg_br.rotation.x = s1
		if _leg_fr: _leg_fr.rotation.x = s2
		if _leg_bl: _leg_bl.rotation.x = s2
		var walk_blend := clampf(horiz_speed / 0.8, 0.0, 1.0)
		if _shin_fl: _shin_fl.rotation.x = -maxf(0.0, cos(p1)) * 0.42 * walk_blend
		if _shin_fr: _shin_fr.rotation.x = -maxf(0.0, cos(p2)) * 0.42 * walk_blend
		if _shin_bl: _shin_bl.rotation.x = maxf(0.0, cos(p2)) * 0.36 * walk_blend
		if _shin_br: _shin_br.rotation.x = maxf(0.0, cos(p1)) * 0.36 * walk_blend


func get_photo_anchor() -> Vector3:
	return global_position + Vector3(0.0, 0.92 * model_scale, 0.0)


func get_head_anchor() -> Vector3:
	if _head != null:
		return _head.global_position
	return global_position + Vector3(0.0, 1.32 * model_scale, 0.0)


func get_behavior_key() -> String:
	match state:
		State.GRAZING:
			return "grazing"
		State.DRINKING:
			return "drinking" if _drink_at_water else "grazing"
		State.ALERT:
			return "alert"
		State.FLEEING:
			return "fleeing"
	return "grazing"


func get_behavior_label() -> String:
	match state:
		State.GRAZING:
			return "Grazing Peacefully"
		State.DRINKING:
			return "Drinking at Riverbank" if _drink_at_water else "Approaching Riverbank"
		State.ALERT:
			return "Alert & Scanning"
		State.FLEEING:
			return "Bounding in Flight"
	return "Grazing"


func is_head_down() -> bool:
	return (state == State.GRAZING and _is_head_down_grazing) or (state == State.DRINKING and _drink_at_water)


func get_species_key() -> String:
	return "axis_deer"


func get_species_name() -> String:
	return "Jungle Axis Deer (Buck)" if is_buck else "Jungle Axis Deer"
