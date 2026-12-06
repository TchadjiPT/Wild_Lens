class_name NPCCharacter
extends Area3D

@export_enum("maya", "tariq", "kavi") var npc_id: String = "maya"
@export var display_name: String = "Dr. Maya Lin"
@export var role_title: String = "Lead Ecologist"

var _visual: Node3D
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _phase: float = 0.0
var _player_inside: bool = false
var _vis_notifier: VisibleOnScreenNotifier3D


func _ready() -> void:
	add_to_group("interactable")
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false
	_phase = randf() * TAU

	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 3.4
	col.shape = sph
	add_child(col)

	# Static body so player doesn't walk right through NPC (also raycastable)
	var body := StaticBody3D.new()
	body.set_meta("interactable_owner", self)
	var bcol := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.82
	bcol.shape = cap
	bcol.position.y = 0.91
	body.add_child(bcol)
	add_child(body)

	# Tight aim hitbox on layer 8 for responsive crosshair targeting
	var aim_area := Area3D.new()
	aim_area.name = "AimHitbox"
	aim_area.collision_layer = 8
	aim_area.collision_mask = 0
	aim_area.monitoring = false
	aim_area.monitorable = true
	aim_area.set_meta("interactable_owner", self)
	var acol := CollisionShape3D.new()
	var acap := CapsuleShape3D.new()
	acap.radius = 0.56
	acap.height = 1.98
	acol.shape = acap
	acol.position.y = 0.98
	aim_area.add_child(acol)
	add_child(aim_area)

	_vis_notifier = VisibleOnScreenNotifier3D.new()
	_vis_notifier.aabb = AABB(Vector3(-0.7, 0.0, -0.7), Vector3(1.4, 2.2, 1.4))
	add_child(_vis_notifier)

	var packed: PackedScene = load("res://assets/models/photographer.glb")
	if packed != null:
		_visual = packed.instantiate()
		add_child(_visual)
		JungleMaterials.apply_materials_recursive(_visual)
		_apply_npc_appearance()
		_head = _visual.find_child("Head", true, false) as Node3D
		_arm_l = _visual.find_child("ArmL", true, false) as Node3D
		_arm_r = _visual.find_child("ArmR", true, false) as Node3D

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func get_interact_range() -> float:
	return 4.6


func get_aim_target_position() -> Vector3:
	return global_position + Vector3(0.0, 1.18, 0.0)


func _apply_npc_appearance() -> void:
	if _visual == null:
		return
	var shirt_col := Color(0.28, 0.38, 0.34)
	var vest_col := Color(0.68, 0.62, 0.48)
	var hat_col := Color(0.54, 0.46, 0.34)
	var pants_col := Color(0.24, 0.24, 0.22)
	var skin_col := Color(0.76, 0.58, 0.46)

	if npc_id == "maya":
		display_name = "Dr. Maya Lin"
		role_title = "Lead Ecologist"
		shirt_col = Color(0.22, 0.36, 0.38)
		vest_col = Color(0.78, 0.74, 0.64)
		hat_col = Color(0.42, 0.46, 0.36)
		skin_col = Color(0.82, 0.65, 0.52)
	elif npc_id == "tariq":
		display_name = "Tariq"
		role_title = "Wildlife Photographer & Outfitter"
		shirt_col = Color(0.42, 0.32, 0.22)
		vest_col = Color(0.56, 0.44, 0.28)
		hat_col = Color(0.32, 0.25, 0.18)
		skin_col = Color(0.64, 0.44, 0.31)
	elif npc_id == "kavi":
		display_name = "Kavi"
		role_title = "Local Valley Tracker"
		shirt_col = Color(0.24, 0.34, 0.20)
		vest_col = Color(0.42, 0.36, 0.24)
		hat_col = Color(0.48, 0.38, 0.22)
		skin_col = Color(0.58, 0.39, 0.27)

	_tint_slot(_visual, "Mat_CharShirt", shirt_col)
	_tint_slot(_visual, "Mat_CharVest", vest_col)
	_tint_slot(_visual, "Mat_CharHat", hat_col)
	_tint_slot(_visual, "Mat_CharPants", pants_col)
	_tint_slot(_visual, "Mat_CharSkin", skin_col)


func _tint_slot(node: Node, slot_name: String, col: Color) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for i in range(mi.mesh.get_surface_count()):
				var orig := mi.mesh.surface_get_material(i)
				if orig != null and orig.resource_name == slot_name:
					var base_mat := mi.get_surface_override_material(i)
					if base_mat == null:
						base_mat = orig
					var m := base_mat.duplicate() as StandardMaterial3D
					if m != null:
						m.albedo_color = col
						mi.set_surface_override_material(i, m)
	for c in node.get_children():
		_tint_slot(c, slot_name, col)


func _process(delta: float) -> void:
	if not GameState.has_entered_valley:
		return
	var dist := global_position.distance_to(GameState.player_pos)
	if dist > 22.0 or (_vis_notifier != null and not _vis_notifier.is_on_screen()):
		return
	_phase += delta * 1.4
	if _head != null:
		if dist < 6.5:
			var local_p := to_local(GameState.player_pos)
			var yaw_to := clampf(atan2(-local_p.x, -local_p.z), -0.75, 0.75)
			_head.rotation.y = lerpf(_head.rotation.y, yaw_to, delta * 4.5)
		else:
			_head.rotation.y = lerpf(_head.rotation.y, sin(_phase * 0.5) * 0.14, delta * 2.5)
	if _arm_l != null:
		_arm_l.rotation.x = 0.08 + sin(_phase) * 0.03
	if _arm_r != null:
		_arm_r.rotation.x = 0.10 - sin(_phase) * 0.03


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_player_inside = true
		GameState.register_interactable(self)


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		_player_inside = false
		GameState.unregister_interactable(self)


func get_interact_prompt() -> String:
	return "[G] Talk to %s (%s)" % [display_name, role_title]


func interact() -> void:
	GameState.set_npc_open(true, npc_id)
