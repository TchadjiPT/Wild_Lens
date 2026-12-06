class_name DeerHerd
extends Node3D

@export var graze_center: Vector3 = Vector3(2.0, 0.0, 2.0)

var _deer_members: Array[Deer] = []
var _refuge_points: Array[Vector3] = [
	Vector3(-48.0, 0.0, -42.0),
	Vector3(0.0, 0.0, -52.0),
	Vector3(48.0, 0.0, -40.0),
	Vector3(-54.0, 0.0, 4.0),
	Vector3(54.0, 0.0, 6.0),
]


func _ready() -> void:
	GameState.meadow_center = graze_center
	for c in get_children():
		if c is Deer:
			c.herd = self
			_deer_members.append(c)


func get_deer_list() -> Array[Deer]:
	return _deer_members


func get_graze_center() -> Vector3:
	return graze_center


func get_drinking_count() -> int:
	var c := 0
	for d in _deer_members:
		if is_instance_valid(d) and d.state == Deer.State.DRINKING:
			c += 1
	return c


func is_any_deer_fleeing() -> bool:
	for d in _deer_members:
		if is_instance_valid(d) and d.state == Deer.State.FLEEING:
			return true
	return false


func broadcast_alert(sender: Deer, threat_pos: Vector3) -> void:
	for d in _deer_members:
		if d != sender and is_instance_valid(d):
			if d.global_position.distance_to(sender.global_position) < 16.0:
				d.notify_herd_alert(threat_pos)


func broadcast_flee(sender: Deer, threat_pos: Vector3) -> void:
	for d in _deer_members:
		if d != sender and is_instance_valid(d):
			if d.global_position.distance_to(sender.global_position) < 24.0:
				d.notify_herd_flee(threat_pos)


func emit_shutter_sound(source_pos: Vector3, radius: float = 28.0) -> void:
	for d in _deer_members:
		if is_instance_valid(d):
			d.receive_noise_impulse(source_pos, radius, 0.44)


func get_refuge_point(from_pos: Vector3, threat_pos: Vector3) -> Vector3:
	var away_dir := Vector3(from_pos.x - threat_pos.x, 0.0, from_pos.z - threat_pos.z)
	if away_dir.length() < 0.1:
		away_dir = Vector3(0.0, 0.0, -1.0)
	away_dir = away_dir.normalized()

	var best_pt := _refuge_points[1]
	var best_score := -1e9
	for rp in _refuge_points:
		var to_rp := Vector3(rp.x - from_pos.x, 0.0, rp.z - from_pos.z).normalized()
		var s := to_rp.dot(away_dir)
		if s > best_score:
			best_score = s
			best_pt = rp
	return best_pt + Vector3(randf_range(-5.0, 5.0), 0.0, randf_range(-5.0, 5.0))
