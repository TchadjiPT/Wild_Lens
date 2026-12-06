class_name ValleyWildlife
extends CharacterBody3D

@export_enum("peafowl", "sambar", "leopard") var species_id: String = "peafowl"
@export var patrol_radius: float = 9.0
@export var walk_speed: float = 1.35

var _home_pos: Vector3 = Vector3.ZERO
var _move_target: Vector3 = Vector3.ZERO
var _pause_timer: float = 2.0
var _call_timer: float = 6.0
var _anim_phase: float = 0.0
var _alertness: float = 0.0
var _flee_timer: float = 0.0

var _visual_root: Node3D
var _head_node: Node3D
var _neck_node: Node3D
var _tail_node: Node3D
var _sfx_player: AudioStreamPlayer3D
var _call_stream: AudioStream
var _vis_notifier: VisibleOnScreenNotifier3D
var _far_sim_accum: float = 0.0


func _ready() -> void:
	add_to_group("photo_subject")
	_home_pos = global_position
	_move_target = _home_pos
	_anim_phase = randf() * TAU
	_pause_timer = randf_range(1.2, 4.0)
	_call_timer = randf_range(5.0, 14.0)

	var model_path := "res://assets/models/jungle_peafowl.glb"
	var call_path := "res://assets/audio/sfx/peafowl_call.wav"
	var cap_r := 0.36
	var cap_h := 1.0
	if species_id == "sambar":
		model_path = "res://assets/models/sambar_stag.glb"
		call_path = "res://assets/audio/sfx/sambar_bell.wav"
		cap_r = 0.50
		cap_h = 1.75
		walk_speed = 1.45
	elif species_id == "leopard":
		model_path = "res://assets/models/ghost_leopard.glb"
		call_path = "res://assets/audio/sfx/leopard_growl.wav"
		cap_r = 0.42
		cap_h = 1.15
		walk_speed = 1.95

	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = cap_r
	cap.height = cap_h
	col.shape = cap
	col.position.y = cap_h * 0.5
	add_child(col)

	_vis_notifier = VisibleOnScreenNotifier3D.new()
	_vis_notifier.aabb = AABB(Vector3(-1.0, 0.0, -1.2), Vector3(2.0, 2.0, 2.4))
	add_child(_vis_notifier)

	var packed: PackedScene = load(model_path)
	if packed != null:
		_visual_root = packed.instantiate()
		add_child(_visual_root)
		JungleMaterials.apply_materials_recursive(_visual_root)
		_head_node = _visual_root.find_child("Head", true, false) as Node3D
		_neck_node = _visual_root.find_child("Neck", true, false) as Node3D
		_tail_node = _visual_root.find_child("TailTrain", true, false) as Node3D
		if _tail_node == null:
			_tail_node = _visual_root.find_child("Tail", true, false) as Node3D

	_call_stream = load(call_path)
	_sfx_player = AudioStreamPlayer3D.new()
	_sfx_player.max_distance = 72.0
	_sfx_player.unit_size = 11.0
	_sfx_player.volume_db = -4.0
	add_child(_sfx_player)


func _physics_process(delta: float) -> void:
	if not GameState.has_entered_valley:
		return

	var dist_to_player := global_position.distance_to(GameState.player_pos)
	# Distance optimization: skip heavy simulation when far out of sight
	if dist_to_player > 85.0:
		return

	var on_screen := (_vis_notifier == null or _vis_notifier.is_on_screen())
	var sim_delta := delta
	if dist_to_player > 38.0 and not on_screen and _flee_timer <= 0.0:
		_far_sim_accum += delta
		if _far_sim_accum < 0.10:
			return
		sim_delta = _far_sim_accum
		_far_sim_accum = 0.0

	_call_timer -= sim_delta
	if _call_timer <= 0.0:
		_call_timer = randf_range(9.0, 19.0)
		if dist_to_player < 68.0 and _sfx_player != null and _call_stream != null and not _sfx_player.playing:
			_sfx_player.stream = _call_stream
			_sfx_player.pitch_scale = randf_range(0.94, 1.07)
			_sfx_player.play()

	# Simple stealth reaction
	var poncho_mult := 0.65 if bool(GameState.gear_owned.get("scent_poncho", false)) else 1.0
	var detect_r := 15.0 * GameState.player_visibility * poncho_mult
	if GameState.player_noise > 0.55:
		detect_r += 10.0
	if dist_to_player < detect_r and GameState.player_noise > 0.28:
		_alertness = minf(1.2, _alertness + sim_delta * 0.65)
	else:
		_alertness = maxf(0.0, _alertness - sim_delta * 0.25)

	if _flee_timer > 0.0:
		_flee_timer -= sim_delta
	elif _alertness >= 1.0:
		_flee_timer = 6.5
		var away := (global_position - GameState.player_pos)
		away.y = 0.0
		if away.length() < 0.2:
			away = Vector3(1, 0, 0)
		_move_target = _home_pos + away.normalized() * patrol_radius
		_move_target.y = ValleyTerrainData.get_height(_move_target.x, _move_target.z)

	var spd := walk_speed * (2.4 if _flee_timer > 0.0 else 1.0)
	var flat_dist := Vector2(_move_target.x - global_position.x, _move_target.z - global_position.z).length()
	if flat_dist > 0.8:
		var dir := Vector3(_move_target.x - global_position.x, 0.0, _move_target.z - global_position.z).normalized()
		var target_yaw := atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, sim_delta * 3.5)
		velocity.x = lerpf(velocity.x, dir.x * spd, sim_delta * 5.0)
		velocity.z = lerpf(velocity.z, dir.z * spd, sim_delta * 5.0)
	else:
		velocity.x = lerpf(velocity.x, 0.0, sim_delta * 5.0)
		velocity.z = lerpf(velocity.z, 0.0, sim_delta * 5.0)
		_pause_timer -= sim_delta
		if _pause_timer <= 0.0:
			_pause_timer = randf_range(2.5, 6.0)
			var ang := randf() * TAU
			var rad := randf_range(2.0, patrol_radius)
			var nx := _home_pos.x + cos(ang) * rad
			var nz := _home_pos.z + sin(ang) * rad
			if ValleyTerrainData.get_height(nx, nz) >= ValleyTerrainData.WATER_LEVEL + 0.10:
				_move_target = Vector3(nx, 0.0, nz)

	if not is_on_floor():
		velocity.y -= 18.0 * sim_delta
	else:
		velocity.y = minf(velocity.y, 0.0)
	move_and_slide()

	if not on_screen or dist_to_player > 58.0:
		return

	# Subtle organic idle/walk animation
	var hspd := Vector2(velocity.x, velocity.z).length()
	_anim_phase += sim_delta * (4.8 if hspd > 0.35 else 1.8)
	if _visual_root != null:
		_visual_root.position.y = absf(sin(_anim_phase)) * (0.045 if hspd > 0.35 else 0.008)
	if _head_node != null:
		_head_node.rotation.y = sin(_anim_phase * 0.45) * 0.22
		_head_node.rotation.x = sin(_anim_phase * 0.9) * (0.08 if hspd < 0.3 else 0.03)
	if _tail_node != null and species_id == "leopard":
		_tail_node.rotation.y = sin(_anim_phase * 0.8) * 0.28


func get_photo_anchor() -> Vector3:
	if species_id == "peafowl":
		return global_position + Vector3(0.0, 0.55, 0.0)
	elif species_id == "leopard":
		return global_position + Vector3(0.0, 0.65, 0.0)
	return global_position + Vector3(0.0, 1.15, 0.0)


func get_head_anchor() -> Vector3:
	if _head_node != null:
		return _head_node.global_position
	return get_photo_anchor() + Vector3(0.0, 0.35, 0.0)


func get_species_key() -> String:
	return species_id


func get_species_name() -> String:
	match species_id:
		"peafowl":
			return "Crested Jungle Peafowl"
		"sambar":
			return "Great Sambar Stag"
		"leopard":
			return "Ghost Leopard (Panther)"
	return "Valley Wildlife"


func get_behavior_key() -> String:
	return species_id


func get_behavior_label() -> String:
	match species_id:
		"peafowl":
			return "Foraging in Bamboo"
		"sambar":
			return "Banyan Sanctuary Patrol"
		"leopard":
			return "Ridge Shadow Stalk"
	return "Observing"


func is_head_down() -> bool:
	return false
