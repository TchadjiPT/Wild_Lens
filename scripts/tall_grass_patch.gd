class_name TallGrassPatch
extends Area3D

@export var patch_radius: float = 2.8

var _clumps: Array[Node3D] = []
var _phase_offset: float = 0.0
var _vis_notifier: VisibleOnScreenNotifier3D
var _sway_accum: float = 0.0


func _ready() -> void:
	JungleMaterials.apply_materials_recursive(self)
	_phase_offset = global_position.x * 0.37 + global_position.z * 0.53
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	for c in get_children():
		if c is Node3D and not (c is CollisionShape3D):
			_clumps.append(c)

	_vis_notifier = VisibleOnScreenNotifier3D.new()
	_vis_notifier.aabb = AABB(Vector3(-2.6, 0.0, -2.6), Vector3(5.2, 2.2, 5.2))
	add_child(_vis_notifier)


func _process(delta: float) -> void:
	if _clumps.is_empty():
		return
	if _vis_notifier != null and not _vis_notifier.is_on_screen():
		return
	if global_position.distance_squared_to(GameState.player_pos) > 484.0:  # 22m
		return
	_sway_accum += delta
	if _sway_accum < 0.05:
		return
	_sway_accum = 0.0

	var w_mult := clampf(GameState.wind_strength_mult, 0.6, 2.2)
	var t := Time.get_ticks_msec() * (0.0018 + 0.0005 * w_mult) + _phase_offset
	var w := GameState.wind_dir
	var lean_x := w.z * 0.08 * w_mult
	var lean_z := -w.x * 0.08 * w_mult
	for i in range(_clumps.size()):
		var cl := _clumps[i]
		var wave := 0.052 * w_mult * sin(t + float(i) * 0.9)
		cl.rotation.x = lean_x + wave * w.z
		cl.rotation.z = lean_z - wave * w.x


func _on_body_entered(body: Node) -> void:
	if body.has_method("register_grass_patch"):
		body.register_grass_patch(self)


func _on_body_exited(body: Node) -> void:
	if body.has_method("unregister_grass_patch"):
		body.unregister_grass_patch(self)
