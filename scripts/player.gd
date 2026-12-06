class_name PlayerController
extends CharacterBody3D

signal photo_captured_flash

@export var walk_speed: float = 4.4
@export var sprint_speed: float = 7.4
@export var crouch_speed: float = 2.35
@export var jump_velocity: float = 7.2
@export var jump_stamina_cost: float = 10.0
@export var mouse_sensitivity: float = 0.0022
@export var max_stamina: float = 100.0

var stamina: float = 100.0
var is_exhausted: bool = false
var is_crouched: bool = false
var is_third_person: bool = false
var is_aiming: bool = false
var zoom_mm: float = 70.0
var focus_quality: float = 0.72

var current_noise: float = 0.0
var current_visibility: float = 1.0
var in_tall_grass: bool = false

var _yaw: float = 0.0
var _pitch: float = -0.08
var _grass_patches: Array[Node] = []
var _shutter_cooldown: float = 0.0
var _shutter_noise_pulse: float = 0.0
var _jump_noise_pulse: float = 0.0
var _footstep_dist: float = 0.0
var _step_toggle: bool = false
var _walk_bob_phase: float = 0.0
var _idle_phase: float = 0.0
var _focus_beep_played: bool = false
var _capture_pending: bool = false
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _was_on_floor: bool = true
var _land_bob: float = 0.0
var _aim_interact_accum: float = 0.0

# Smooth third-person animation blends
var _crouch_blend: float = 0.0
var _sprint_blend: float = 0.0
var _move_blend: float = 0.0
var _aim_blend: float = 0.0
var _air_blend: float = 0.0

@onready var _head_pivot: Node3D = $HeadPivot
@onready var _spring_arm: SpringArm3D = $HeadPivot/SpringArm3D
@onready var _camera: Camera3D = $HeadPivot/SpringArm3D/Camera3D
@onready var _collision: CollisionShape3D = $CollisionShape3D
@onready var _visual_rig: Node3D = $PhotographerVisual

var _sfx_player: AudioStreamPlayer
var _shutter_stream: AudioStream
var _step1_stream: AudioStream
var _step2_stream: AudioStream
var _mud1_stream: AudioStream
var _mud2_stream: AudioStream
var _wood1_stream: AudioStream
var _wood2_stream: AudioStream
var _stone1_stream: AudioStream
var _stone2_stream: AudioStream
var _grass_stream: AudioStream
var _focus_stream: AudioStream
var _zoom_stream: AudioStream

# Realistic articulated third-person parts
var _tp_pelvis: Node3D
var _tp_torso: Node3D
var _tp_head: Node3D
var _tp_leg_l: Node3D
var _tp_leg_r: Node3D
var _tp_shin_l: Node3D
var _tp_shin_r: Node3D
var _tp_foot_l: Node3D
var _tp_foot_r: Node3D
var _tp_arm_l: Node3D
var _tp_arm_r: Node3D
var _tp_forearm_l: Node3D
var _tp_forearm_r: Node3D
var _tp_cam_prop: Node3D

var _pelvis_base_y: float = 0.90
var _cam_rest_pos: Vector3 = Vector3(0.02, 0.25, -0.21)


func _ready() -> void:
	add_to_group("player")
	_yaw = rotation.y
	stamina = max_stamina
	zoom_mm = clampf(zoom_mm, 35.0, GameState.get_max_zoom_mm())

	_shutter_stream = load("res://assets/audio/sfx/shutter_click.wav")
	_step1_stream = load("res://assets/audio/sfx/footstep_grass_1.wav")
	_step2_stream = load("res://assets/audio/sfx/footstep_grass_2.wav")
	_mud1_stream = load("res://assets/audio/sfx/footstep_mud_1.wav")
	_mud2_stream = load("res://assets/audio/sfx/footstep_mud_2.wav")
	_wood1_stream = load("res://assets/audio/sfx/footstep_wood_1.wav")
	_wood2_stream = load("res://assets/audio/sfx/footstep_wood_2.wav")
	_stone1_stream = load("res://assets/audio/sfx/footstep_stone_1.wav")
	_stone2_stream = load("res://assets/audio/sfx/footstep_stone_2.wav")
	_grass_stream = load("res://assets/audio/sfx/grass_rustle.wav")
	_focus_stream = load("res://assets/audio/sfx/focus_beep.wav")
	_zoom_stream = load("res://assets/audio/sfx/zoom_tick.wav")

	_sfx_player = AudioStreamPlayer.new()
	_sfx_player.volume_db = -3.0
	add_child(_sfx_player)

	if _visual_rig != null:
		JungleMaterials.apply_materials_recursive(_visual_rig)
		_tp_pelvis = _visual_rig.find_child("Pelvis", true, false) as Node3D
		_tp_torso = _visual_rig.find_child("Torso", true, false) as Node3D
		_tp_head = _visual_rig.find_child("Head", true, false) as Node3D
		_tp_leg_l = _visual_rig.find_child("LegL", true, false) as Node3D
		_tp_leg_r = _visual_rig.find_child("LegR", true, false) as Node3D
		_tp_shin_l = _visual_rig.find_child("ShinL", true, false) as Node3D
		_tp_shin_r = _visual_rig.find_child("ShinR", true, false) as Node3D
		_tp_foot_l = _visual_rig.find_child("FootL", true, false) as Node3D
		_tp_foot_r = _visual_rig.find_child("FootR", true, false) as Node3D
		_tp_arm_l = _visual_rig.find_child("ArmL", true, false) as Node3D
		_tp_arm_r = _visual_rig.find_child("ArmR", true, false) as Node3D
		_tp_forearm_l = _visual_rig.find_child("ForearmL", true, false) as Node3D
		_tp_forearm_r = _visual_rig.find_child("ForearmR", true, false) as Node3D
		_tp_cam_prop = _visual_rig.find_child("CameraProp", true, false) as Node3D
		if _tp_pelvis != null:
			_pelvis_base_y = _tp_pelvis.position.y
		if _tp_cam_prop != null:
			_cam_rest_pos = _tp_cam_prop.position
		_visual_rig.visible = false

	_apply_camera_rig(1.0)


func _unhandled_input(event: InputEvent) -> void:
	if not GameState.has_entered_valley or GameState.is_any_modal_open():
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens := mouse_sensitivity * (clampf(_camera.fov / 68.0, 0.22, 1.0) if is_aiming else 1.0)
		_yaw -= event.relative.x * sens
		_pitch = clampf(_pitch - event.relative.y * sens, -1.25, 1.25)

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed:
			if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			if is_aiming:
				if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
					_adjust_zoom(18.0)
				elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
					_adjust_zoom(-18.0)
				elif mb.button_index == MOUSE_BUTTON_LEFT:
					_try_take_photo()

	if event.is_action_pressed("toggle_camera_view"):
		is_third_person = not is_third_person
		GameState.is_third_person = is_third_person
		_update_visual_rig_visibility()

	if event.is_action_pressed("crouch"):
		is_crouched = not is_crouched

	if not is_aiming and event.is_action_pressed("jump"):
		_jump_buffer_timer = 0.14

	if event.is_action_pressed("aim_camera"):
		is_aiming = not is_aiming if event is InputEventKey else true
		_update_visual_rig_visibility()
	elif event.is_action_released("aim_camera") and event is InputEventMouseButton:
		is_aiming = false
		_update_visual_rig_visibility()

	if is_aiming and not (event is InputEventMouseButton) and event.is_action_pressed("take_photo"):
		_try_take_photo()
	if is_aiming and event is InputEventKey and event.pressed:
		if event.keycode == KEY_SPACE:
			_try_take_photo()
		elif event.keycode == KEY_EQUAL or event.keycode == KEY_BRACKETRIGHT:
			_adjust_zoom(18.0)
		elif event.keycode == KEY_MINUS or event.keycode == KEY_BRACKETLEFT:
			_adjust_zoom(-18.0)


func _update_visual_rig_visibility() -> void:
	if _visual_rig == null:
		return
	_visual_rig.visible = is_third_person and (_spring_arm.spring_length > 0.45 or not is_aiming)


func _adjust_zoom(delta_mm: float) -> void:
	var prev := zoom_mm
	var max_zoom := GameState.get_max_zoom_mm()
	zoom_mm = clampf(zoom_mm + delta_mm, 35.0, max_zoom)
	if absf(zoom_mm - prev) > 0.5 and _zoom_stream != null:
		_play_sfx(_zoom_stream, -10.0, randf_range(0.95, 1.05))


func _physics_process(delta: float) -> void:
	if not GameState.has_entered_valley:
		return

	_shutter_cooldown = maxf(0.0, _shutter_cooldown - delta)
	_shutter_noise_pulse = maxf(0.0, _shutter_noise_pulse - delta * 1.4)
	_jump_noise_pulse = maxf(0.0, _jump_noise_pulse - delta * 1.9)
	_land_bob = lerpf(_land_bob, 0.0, clampf(delta * 11.0, 0.0, 1.0))

	var look_x := Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var look_y := Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(look_x) > 0.18:
		_yaw -= look_x * 2.0 * delta
	if absf(look_y) > 0.18:
		_pitch = clampf(_pitch - look_y * 1.6 * delta, -1.25, 1.25)

	rotation.y = _yaw
	_head_pivot.rotation.x = _pitch

	if GameState.consume_stamina_restore_flag():
		stamina = max_stamina
		is_exhausted = false

	var grounded_now := is_on_floor()
	if grounded_now:
		_coyote_timer = 0.14
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
	_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	var move_in := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wants_sprint := Input.is_action_pressed("sprint") and move_in.y < -0.1 and not is_crouched and not is_aiming and not is_exhausted
	if wants_sprint and stamina > 0.0:
		stamina = maxf(0.0, stamina - 22.0 * delta)
		if stamina <= 0.0:
			is_exhausted = true
	elif grounded_now:
		stamina = minf(max_stamina, stamina + 16.0 * delta)
		if is_exhausted and stamina >= 25.0:
			is_exhausted = false

	if not grounded_now:
		velocity.y -= 20.0 * delta
	else:
		velocity.y = minf(velocity.y, 0.0)

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and not is_aiming and not is_exhausted and stamina >= jump_stamina_cost:
		velocity.y = jump_velocity
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
		is_crouched = false
		stamina = maxf(0.0, stamina - jump_stamina_cost)
		if stamina <= 0.0:
			is_exhausted = true
		_jump_noise_pulse = 0.40
		_play_surface_step(-8.0, randf_range(1.06, 1.15), false, false)

	var target_speed := walk_speed
	if is_crouched:
		target_speed = crouch_speed
	elif wants_sprint:
		target_speed = sprint_speed
	elif is_aiming:
		target_speed = walk_speed * 0.62

	var dir := (transform.basis * Vector3(move_in.x, 0.0, move_in.y))
	dir.y = 0.0
	if dir.length() > 1.0:
		dir = dir.normalized()

	var accel_rate := 10.0 if grounded_now else 4.8
	velocity.x = lerpf(velocity.x, dir.x * target_speed, delta * accel_rate)
	velocity.z = lerpf(velocity.z, dir.z * target_speed, delta * accel_rate)

	var prev_vy := velocity.y
	move_and_slide()
	global_position.x = clampf(global_position.x, -76.0, 76.0)
	global_position.z = clampf(global_position.z, -76.0, 76.0)

	var landed := (not _was_on_floor) and is_on_floor()
	_was_on_floor = is_on_floor()
	if landed and prev_vy < -3.0:
		var impact := clampf((-prev_vy - 3.0) / 8.5, 0.15, 1.0)
		var land_vol := lerpf(-10.5, -1.8, impact)
		_play_surface_step(land_vol, randf_range(0.80, 0.89), false, false)
		_jump_noise_pulse = maxf(_jump_noise_pulse, lerpf(0.28, 0.72, impact))
		_land_bob = lerpf(0.03, 0.10, impact)

	var horiz_speed := Vector2(velocity.x, velocity.z).length()

	if is_on_floor() and horiz_speed > 0.4:
		_footstep_dist += horiz_speed * delta
		var stride := 1.45 if is_crouched else (2.25 if wants_sprint else 1.85)
		if _footstep_dist >= stride:
			_footstep_dist = 0.0
			_step_toggle = not _step_toggle
			_play_surface_step(0.0, 1.0, wants_sprint, true)
		_walk_bob_phase += delta * (10.5 if wants_sprint else (5.2 if is_crouched else 7.2))
	else:
		_footstep_dist = 0.6

	var move_noise := 0.0
	if horiz_speed > 0.3 and is_on_floor():
		if wants_sprint:
			move_noise = 0.92
		elif is_crouched:
			move_noise = 0.14
		else:
			move_noise = 0.42
		if in_tall_grass:
			move_noise += 0.04 if is_crouched else 0.18
		move_noise *= lerpf(1.0, 0.78, GameState.rain_intensity)
	current_noise = clampf(maxf(lerpf(current_noise, move_noise, delta * 8.0), maxf(_shutter_noise_pulse, _jump_noise_pulse)), 0.0, 1.0)

	var vis := 1.0
	if is_crouched and in_tall_grass:
		vis = 0.20
	elif is_crouched:
		vis = 0.54
	elif in_tall_grass:
		vis = 0.68
	current_visibility = lerpf(current_visibility, vis, delta * 7.0)

	_update_focus_and_camera(delta, horiz_speed)
	_animate_third_person(delta, horiz_speed, wants_sprint)

	_aim_interact_accum += delta
	if _aim_interact_accum >= 0.04:
		_aim_interact_accum = 0.0
		_update_aim_interactable()

	GameState.is_aiming = is_aiming
	GameState.player_stamina = stamina
	GameState.player_exhausted = is_exhausted
	GameState.player_crouched = is_crouched
	GameState.player_in_grass = in_tall_grass
	GameState.player_noise = current_noise
	GameState.player_visibility = current_visibility
	GameState.player_yaw = _yaw
	GameState.player_pos = global_position
	GameState.camera_zoom_mm = zoom_mm
	GameState.camera_focus = focus_quality


func _play_surface_step(override_vol: float, override_pitch: float, wants_sprint: bool, auto_vol: bool) -> void:
	var surf := _detect_floor_surface()
	var s: AudioStream = null
	var vol := override_vol
	var pitch := override_pitch
	if surf == "wood":
		s = _wood1_stream if _step_toggle else _wood2_stream
		if auto_vol:
			vol = -10.0 if is_crouched else (-2.5 if wants_sprint else -6.0)
			pitch = randf_range(0.94, 1.06)
	elif surf == "stone":
		s = _stone1_stream if _step_toggle else _stone2_stream
		if auto_vol:
			vol = -11.0 if is_crouched else (-3.0 if wants_sprint else -7.0)
			pitch = randf_range(0.93, 1.07)
	elif surf == "mud" or (GameState.wetness > 0.60 and not in_tall_grass):
		s = _mud1_stream if _step_toggle else _mud2_stream
		if auto_vol:
			vol = -11.0 if is_crouched else (-2.5 if wants_sprint else -6.5)
			pitch = randf_range(0.92, 1.08)
	elif in_tall_grass:
		s = _grass_stream
		if auto_vol:
			vol = -8.0 if is_crouched else -3.0
			pitch = randf_range(0.92, 1.08)
	else:
		s = _step1_stream if _step_toggle else _step2_stream
		if auto_vol:
			vol = -12.0 if is_crouched else (-2.0 if wants_sprint else -7.0)
			pitch = randf_range(0.94, 1.06)
	_play_sfx(s, vol, pitch)


func _update_aim_interactable() -> void:
	if is_aiming or GameState.is_any_modal_open() or _camera == null:
		GameState.set_aimed_interactable(null)
		return

	var cam_pos := _camera.global_position
	var cam_fwd := -_camera.global_transform.basis.z
	var max_ray_dist := _spring_arm.spring_length + 7.5
	var ray_end := cam_pos + cam_fwd * max_ray_dist
	var space := get_world_3d().direct_space_state
	var excl: Array[RID] = [get_rid()]

	# 1. Body raycast (terrain, boulders, NPC StaticBody, bridge/tower StaticBody)
	var q_body := PhysicsRayQueryParameters3D.create(cam_pos, ray_end)
	q_body.exclude = excl
	q_body.collide_with_bodies = true
	q_body.collide_with_areas = false
	q_body.collision_mask = 1
	var hit_body := space.intersect_ray(q_body)

	var body_dist := max_ray_dist
	var body_owner: Node = null
	var body_hit_pt := ray_end
	if not hit_body.is_empty():
		body_hit_pt = hit_body.get("position", ray_end)
		body_dist = cam_pos.distance_to(body_hit_pt)
		body_owner = _resolve_interactable_owner(hit_body.get("collider"))

	# 2. AimHitbox Area3D raycast (layer 8 only — ignores tall grass & trigger spheres)
	var q_area := PhysicsRayQueryParameters3D.create(cam_pos, ray_end)
	q_area.exclude = excl
	q_area.collide_with_bodies = false
	q_area.collide_with_areas = true
	q_area.collision_mask = 8
	var hit_area := space.intersect_ray(q_area)

	var area_dist := max_ray_dist
	var area_owner: Node = null
	var area_hit_pt := ray_end
	if not hit_area.is_empty():
		area_hit_pt = hit_area.get("position", ray_end)
		area_dist = cam_pos.distance_to(area_hit_pt)
		area_owner = _resolve_interactable_owner(hit_area.get("collider"))

	var found: Node = null
	var occlude_dist := body_dist
	if body_owner != null and body_dist <= area_dist:
		var max_r := float(body_owner.get_interact_range()) if body_owner.has_method("get_interact_range") else 4.8
		if _head_pivot.global_position.distance_to(body_hit_pt) <= max_r or global_position.distance_to((body_owner as Node3D).global_position) <= max_r:
			found = body_owner
	elif area_owner != null and area_dist <= body_dist + 0.25:
		var max_r := float(area_owner.get_interact_range()) if area_owner.has_method("get_interact_range") else 4.8
		if _head_pivot.global_position.distance_to(area_hit_pt) <= max_r or global_position.distance_to((area_owner as Node3D).global_position) <= max_r:
			found = area_owner

	# Narrow cone tolerance for thin signposts/cairns if direct ray missed or passed slightly beside
	if found == null:
		var best_dot := 0.992  # ~7.2 degrees half-angle around center dot
		for n in get_tree().get_nodes_in_group("interactable"):
			if not is_instance_valid(n) or not (n is Node3D):
				continue
			var target_pos: Vector3 = n.get_aim_target_position() if n.has_method("get_aim_target_position") else (n as Node3D).global_position
			var max_range := float(n.get_interact_range()) if n.has_method("get_interact_range") else 4.8
			var player_dist := global_position.distance_to((n as Node3D).global_position)
			if player_dist > max_range:
				continue
			var to_target := target_pos - cam_pos
			var cam_to_t_dist := to_target.length()
			if cam_to_t_dist < 0.25 or cam_to_t_dist > occlude_dist + 0.6:
				continue
			var dot := cam_fwd.dot(to_target / cam_to_t_dist)
			if dot > best_dot:
				best_dot = dot
				found = n

	GameState.set_aimed_interactable(found)


func _resolve_interactable_owner(obj: Object) -> Node:
	if obj == null or not (obj is Node):
		return null
	var curr: Node = obj as Node
	while curr != null:
		if curr.has_meta("interactable_owner"):
			var meta_owner = curr.get_meta("interactable_owner")
			if meta_owner is Node and is_instance_valid(meta_owner):
				return meta_owner as Node
		if curr.has_method("interact") and curr.has_method("get_interact_prompt"):
			return curr
		curr = curr.get_parent()
	return null


func _detect_floor_surface() -> String:
	# Check wooden footbridge around (22.2, 6.0) or Lookout Tower around (38.0, -26.0)
	if absf(global_position.x - 22.2) < 9.0 and absf(global_position.z - 6.0) < 1.8:
		return "wood"
	if Vector2(global_position.x - 38.0, global_position.z + 26.0).length() < 4.5 and global_position.y > ValleyTerrainData.get_height(global_position.x, global_position.z) + 0.35:
		return "wood"
	# Stepping stone trail near camp and ridge
	var trail_x := 2.4 * sin((global_position.z - 22.0) * 0.09)
	if global_position.z > 16.0 and global_position.z < 50.0 and absf(global_position.x - trail_x) < 1.6:
		return "stone"
	return ValleyTerrainData.get_surface_type(global_position.x, global_position.z)


func _update_focus_and_camera(delta: float, horiz_speed: float) -> void:
	_apply_camera_rig(delta * 10.0)
	var max_zoom := GameState.get_max_zoom_mm()
	if zoom_mm > max_zoom:
		zoom_mm = max_zoom

	if is_aiming:
		var target_fov := clampf(68.0 * (50.0 / zoom_mm), 9.5, 64.0)
		_camera.fov = lerpf(_camera.fov, target_fov, delta * 10.0)

		var holding_steady := Input.is_action_pressed("focus_steady")
		var lens_focus_boost := 1.45 if GameState.equipped_lens_id == "lens_300mm" else (1.35 if GameState.get_max_zoom_mm() >= 200.0 else 1.0)
		if bool(GameState.gear_owned.get("parabolic_mic", false)):
			lens_focus_boost *= 1.22
		if horiz_speed > 2.2:
			focus_quality = maxf(0.28, focus_quality - 0.85 * delta)
		elif holding_steady:
			focus_quality = minf(1.0, focus_quality + 1.35 * lens_focus_boost * delta)
		elif is_crouched and horiz_speed < 0.25:
			focus_quality = minf(0.99 if GameState.get_max_zoom_mm() >= 200.0 else 0.96, focus_quality + 0.55 * lens_focus_boost * delta)
		elif horiz_speed < 0.25:
			focus_quality = minf(0.95 if GameState.get_max_zoom_mm() >= 200.0 else 0.90, focus_quality + 0.34 * lens_focus_boost * delta)
		else:
			focus_quality = lerpf(focus_quality, 0.58, delta * 3.0)

		if focus_quality >= 0.88 and not _focus_beep_played:
			_focus_beep_played = true
			if _focus_stream != null:
				_play_sfx(_focus_stream, -12.0, 1.0)
		elif focus_quality < 0.72:
			_focus_beep_played = false

		var sway_amp := (zoom_mm / 200.0) * 0.011
		if GameState.equipped_lens_id == "lens_300mm":
			sway_amp *= 0.58
		elif GameState.get_max_zoom_mm() >= 200.0:
			sway_amp *= 0.72
		if bool(GameState.gear_owned.get("carbon_monopod", false)):
			sway_amp *= 0.55
		if is_crouched:
			sway_amp *= 0.55
		if holding_steady:
			sway_amp *= 0.30
		if is_exhausted:
			sway_amp *= 2.2
		var t := Time.get_ticks_msec() * 0.0022
		_camera.h_offset = sin(t * 1.3) * sway_amp
		_camera.v_offset = cos(t * 1.9) * sway_amp * 0.8
	else:
		_camera.fov = lerpf(_camera.fov, 68.0, delta * 10.0)
		focus_quality = lerpf(focus_quality, 0.55, delta * 4.0)
		_focus_beep_played = false
		var t_idle := Time.get_ticks_msec() * 0.0014
		var breath_amp := 0.009 if is_exhausted else 0.004
		var move_blend := clampf(horiz_speed / 4.5, 0.0, 1.0) if is_on_floor() else 0.0
		var bob_y := sin(_walk_bob_phase * 2.0) * 0.022 * move_blend + sin(t_idle * 1.6) * breath_amp - _land_bob
		var bob_x := cos(_walk_bob_phase) * 0.014 * move_blend + cos(t_idle * 0.9) * breath_amp * 0.5
		_camera.h_offset = lerpf(_camera.h_offset, bob_x, delta * 8.0)
		_camera.v_offset = lerpf(_camera.v_offset, bob_y, delta * 10.0)


func _apply_camera_rig(weight: float) -> void:
	var target_head_y := (1.02 if is_crouched else 1.62) - _land_bob * 0.5
	_head_pivot.position.y = lerpf(_head_pivot.position.y, target_head_y, clampf(weight, 0.0, 1.0))

	if _collision != null and _collision.shape is CapsuleShape3D:
		var cap := _collision.shape as CapsuleShape3D
		var target_h := 1.15 if is_crouched else 1.78
		cap.height = lerpf(cap.height, target_h, clampf(weight, 0.0, 1.0))
		_collision.position.y = cap.height * 0.5

	if is_third_person and not is_aiming:
		var raising_preview := Input.is_action_pressed("focus_steady")
		var target_len := 1.85 if raising_preview else 2.75
		var target_off_x := 0.44 if raising_preview else 0.52
		_spring_arm.spring_length = lerpf(_spring_arm.spring_length, target_len, clampf(weight, 0.0, 1.0))
		_spring_arm.position.x = lerpf(_spring_arm.position.x, target_off_x, clampf(weight, 0.0, 1.0))
	else:
		_spring_arm.spring_length = lerpf(_spring_arm.spring_length, 0.0, clampf(weight, 0.0, 1.0))
		_spring_arm.position.x = lerpf(_spring_arm.position.x, 0.0, clampf(weight, 0.0, 1.0))
	_update_visual_rig_visibility()


func _animate_third_person(delta: float, horiz_speed: float, is_sprinting: bool) -> void:
	if _visual_rig == null:
		return

	_idle_phase += delta * (2.4 if is_exhausted else 1.65)
	_crouch_blend = lerpf(_crouch_blend, 1.0 if is_crouched else 0.0, delta * 9.0)
	_sprint_blend = lerpf(_sprint_blend, 1.0 if (is_sprinting and horiz_speed > 4.6) else 0.0, delta * 8.0)
	_move_blend = lerpf(_move_blend, clampf(horiz_speed / 3.8, 0.0, 1.0), delta * 9.0)
	_air_blend = lerpf(_air_blend, 0.0 if is_on_floor() else 1.0, delta * 12.0)
	var wants_cam_raise := is_aiming or (is_third_person and Input.is_action_pressed("focus_steady"))
	_aim_blend = lerpf(_aim_blend, 1.0 if wants_cam_raise else 0.0, delta * 11.0)

	if not _visual_rig.visible:
		return

	var terrain_h := ValleyTerrainData.get_height(global_position.x, global_position.z)
	var ground_delta := clampf(terrain_h - global_position.y, -0.14, 0.06) if is_on_floor() else 0.0
	_visual_rig.position.y = lerpf(_visual_rig.position.y, ground_delta, delta * 12.0)

	const L1 := 0.42
	const L2 := 0.39
	const ANKLE_H := 0.09
	var breath := sin(_idle_phase) * (0.012 if is_exhausted else 0.006)
	var walk_bob := absf(sin(_walk_bob_phase)) * (0.042 if _sprint_blend > 0.4 else 0.024) * _move_blend * (1.0 - _air_blend)
	var crouch_pelvis_y := lerpf(_pelvis_base_y, 0.62, _crouch_blend)
	var air_pelvis_lift := lerpf(0.03, -0.05, clampf(-velocity.y / 8.0, 0.0, 1.0)) * _air_blend
	var target_pelvis_y := crouch_pelvis_y - walk_bob * 0.55 + breath * 0.4 + air_pelvis_lift
	var hip_to_ankle := clampf(target_pelvis_y - ANKLE_H, 0.46, L1 + L2 - 0.002)

	var cos_alpha := clampf((L1 * L1 + hip_to_ankle * hip_to_ankle - L2 * L2) / (2.0 * L1 * hip_to_ankle), -1.0, 1.0)
	var crouch_thigh_x := acos(cos_alpha)
	var cos_knee := clampf((L1 * L1 + L2 * L2 - hip_to_ankle * hip_to_ankle) / (2.0 * L1 * L2), -1.0, 1.0)
	var crouch_knee_x := -(PI - acos(cos_knee))

	if _tp_pelvis != null:
		_tp_pelvis.position.y = target_pelvis_y
		_tp_pelvis.rotation.y = sin(_walk_bob_phase) * 0.06 * _move_blend * (1.0 - _air_blend)
		_tp_pelvis.rotation.z = cos(_walk_bob_phase) * 0.025 * _move_blend * (1.0 - _air_blend)

	var stride_amp := lerpf(0.46, 0.72, _sprint_blend) * lerpf(1.0, 0.68, _crouch_blend) * _move_blend * (1.0 - _air_blend)
	var p_l := _walk_bob_phase
	var p_r := _walk_bob_phase + PI
	var swing_l := sin(p_l) * stride_amp
	var swing_r := sin(p_r) * stride_amp

	var knee_flex_l := -(maxf(0.0, -cos(p_l)) * lerpf(0.55, 0.95, _sprint_blend) + 0.08) * _move_blend * (1.0 - _air_blend)
	var knee_flex_r := -(maxf(0.0, -cos(p_r)) * lerpf(0.55, 0.95, _sprint_blend) + 0.08) * _move_blend * (1.0 - _air_blend)

	var jump_up_t := clampf((velocity.y + 3.0) / 10.0, 0.0, 1.0)
	var air_thigh_l := lerpf(0.28, 0.78, jump_up_t)
	var air_thigh_r := lerpf(-0.22, -0.34, jump_up_t)
	var air_shin_l := lerpf(-0.55, -1.25, jump_up_t)
	var air_shin_r := lerpf(-0.28, -0.55, jump_up_t)

	var final_thigh_l := lerpf(crouch_thigh_x + swing_l, air_thigh_l, _air_blend)
	var final_thigh_r := lerpf(crouch_thigh_x + swing_r, air_thigh_r, _air_blend)
	var final_shin_l := clampf(lerpf(crouch_knee_x + knee_flex_l, air_shin_l, _air_blend), -2.15, -0.02)
	var final_shin_r := clampf(lerpf(crouch_knee_x + knee_flex_r, air_shin_r, _air_blend), -2.15, -0.02)

	var foot_roll_l := cos(p_l) * 0.22 * _move_blend * (1.0 - _air_blend) - 0.28 * _air_blend
	var foot_roll_r := cos(p_r) * 0.22 * _move_blend * (1.0 - _air_blend) - 0.18 * _air_blend

	if _tp_leg_l != null: _tp_leg_l.rotation.x = final_thigh_l
	if _tp_leg_r != null: _tp_leg_r.rotation.x = final_thigh_r
	if _tp_shin_l != null: _tp_shin_l.rotation.x = final_shin_l
	if _tp_shin_r != null: _tp_shin_r.rotation.x = final_shin_r
	if _tp_foot_l != null: _tp_foot_l.rotation.x = -(final_thigh_l + final_shin_l) + foot_roll_l
	if _tp_foot_r != null: _tp_foot_r.rotation.x = -(final_thigh_r + final_shin_r) + foot_roll_r

	var torso_lean := -0.28 * _crouch_blend - 0.20 * _sprint_blend - 0.14 * _air_blend + breath * 0.8
	if _tp_torso != null:
		_tp_torso.rotation.x = lerpf(_tp_torso.rotation.x, torso_lean, delta * 10.0)
		_tp_torso.rotation.y = lerpf(_tp_torso.rotation.y, -sin(_walk_bob_phase) * 0.08 * _move_blend * (1.0 - _aim_blend * 0.8) * (1.0 - _air_blend), delta * 10.0)

	if _tp_head != null:
		var head_pitch := -torso_lean * 0.78 + _pitch * 0.45 - 0.06 * _aim_blend
		var head_yaw := sin(_idle_phase * 0.45) * 0.04 * (1.0 - _aim_blend)
		_tp_head.rotation.x = lerpf(_tp_head.rotation.x, head_pitch, delta * 10.0)
		_tp_head.rotation.y = lerpf(_tp_head.rotation.y, head_yaw, delta * 8.0)
		_tp_head.rotation.z = lerpf(_tp_head.rotation.z, -0.06 * _aim_blend, delta * 10.0)

	var arm_swing := sin(_walk_bob_phase) * lerpf(0.35, 0.62, _sprint_blend) * _move_blend * (1.0 - _aim_blend) * (1.0 - _air_blend)
	var idle_relax := sin(_idle_phase) * 0.025 * (1.0 - _aim_blend)

	var l_arm_x := lerpf(lerpf(-arm_swing + 0.08 + idle_relax, 0.55, _air_blend), 0.96, _aim_blend)
	var l_arm_z := lerpf(lerpf(-0.08 - 0.04 * _sprint_blend, -0.36, _air_blend), 0.24, _aim_blend)
	var l_fore_x := lerpf(lerpf(0.26 + 0.42 * _sprint_blend + maxf(0.0, -arm_swing) * 0.35, 0.75, _air_blend), 1.08, _aim_blend)
	if _tp_arm_l != null:
		_tp_arm_l.rotation.x = lerpf(_tp_arm_l.rotation.x, l_arm_x, delta * 11.0)
		_tp_arm_l.rotation.z = lerpf(_tp_arm_l.rotation.z, l_arm_z, delta * 11.0)
	if _tp_forearm_l != null:
		_tp_forearm_l.rotation.x = lerpf(_tp_forearm_l.rotation.x, l_fore_x, delta * 11.0)

	var r_arm_x := lerpf(lerpf(arm_swing + 0.10 - idle_relax, 0.45, _air_blend), 0.88, _aim_blend)
	var r_arm_z := lerpf(lerpf(0.08 + 0.04 * _sprint_blend, 0.36, _air_blend), -0.14, _aim_blend)
	var r_fore_x := lerpf(lerpf(0.34 + 0.42 * _sprint_blend + maxf(0.0, arm_swing) * 0.35, 0.65, _air_blend), 1.22, _aim_blend)
	if _tp_arm_r != null:
		_tp_arm_r.rotation.x = lerpf(_tp_arm_r.rotation.x, r_arm_x, delta * 11.0)
		_tp_arm_r.rotation.z = lerpf(_tp_arm_r.rotation.z, r_arm_z, delta * 11.0)
	if _tp_forearm_r != null:
		_tp_forearm_r.rotation.x = lerpf(_tp_forearm_r.rotation.x, r_fore_x, delta * 11.0)

	if _tp_cam_prop != null:
		var rest_pos := _cam_rest_pos + Vector3(0.0, sin(_walk_bob_phase * 2.0) * 0.010 * _move_blend, 0.0)
		var aim_pos := Vector3(0.015, 0.56, -0.28)
		_tp_cam_prop.position = _tp_cam_prop.position.lerp(rest_pos.lerp(aim_pos, _aim_blend), delta * 12.0)
		var cam_pitch := lerpf(-0.34 + sin(_walk_bob_phase) * 0.04 * _move_blend, _pitch * 0.45 - torso_lean * 0.5, _aim_blend)
		var cam_yaw := lerpf(0.16, 0.0, _aim_blend)
		_tp_cam_prop.rotation.x = lerpf(_tp_cam_prop.rotation.x, cam_pitch, delta * 12.0)
		_tp_cam_prop.rotation.y = lerpf(_tp_cam_prop.rotation.y, cam_yaw, delta * 12.0)


func _try_take_photo() -> void:
	if _shutter_cooldown > 0.0 or _capture_pending:
		return
	_shutter_cooldown = 0.60
	_capture_pending = true
	_capture_photo_async()


func _capture_photo_async() -> void:
	var herd := get_tree().get_first_node_in_group("deer_herd")
	var subjects: Array = get_tree().get_nodes_in_group("photo_subject")
	var herd_spooked := bool(herd.is_any_deer_fleeing()) if (herd != null and herd.has_method("is_any_deer_fleeing")) else false
	var excl: Array[RID] = [get_rid()]
	var result := PhotoGrader.grade_shot(
		_camera,
		subjects,
		focus_quality,
		GameState.get_lighting_bonus_multiplier(),
		GameState.get_lighting_label(),
		get_world_3d().direct_space_state,
		excl,
		herd_spooked,
		GameState.get_max_zoom_mm() >= 200.0,
		GameState.equipped_lens_id == "lens_300mm"
	)

	var hud := get_tree().get_first_node_in_group("hud_controller")
	if hud != null and hud.has_method("set_capture_suppression"):
		hud.set_capture_suppression(true)

	await RenderingServer.frame_post_draw
	if not is_inside_tree():
		_capture_pending = false
		return

	var thumb_tex: ImageTexture = null
	var img := get_viewport().get_texture().get_image()
	if img != null and not img.is_empty():
		img.resize(320, 180, Image.INTERPOLATE_BILINEAR)
		thumb_tex = ImageTexture.create_from_image(img)

	if hud != null and hud.has_method("set_capture_suppression"):
		hud.set_capture_suppression(false)

	if _shutter_stream != null:
		_play_sfx(_shutter_stream, -1.0, 1.0)
	_shutter_noise_pulse = 0.72
	if herd != null and herd.has_method("emit_shutter_sound"):
		herd.emit_shutter_sound(global_position, 28.0)

	emit_signal("photo_captured_flash")
	GameState.record_photo(result, thumb_tex)
	_capture_pending = false


func _play_sfx(stream: AudioStream, vol_db: float, pitch: float) -> void:
	if stream == null or _sfx_player == null:
		return
	_sfx_player.stream = stream
	_sfx_player.volume_db = vol_db
	_sfx_player.pitch_scale = pitch
	_sfx_player.play()


func register_grass_patch(patch: Node) -> void:
	if not _grass_patches.has(patch):
		_grass_patches.append(patch)
	in_tall_grass = _grass_patches.size() > 0


func unregister_grass_patch(patch: Node) -> void:
	_grass_patches.erase(patch)
	in_tall_grass = _grass_patches.size() > 0


func get_camera() -> Camera3D:
	return _camera
