class_name InteractableProp
extends Area3D

@export_enum("supply_crate", "research_board", "signpost", "cairn", "camera_trap") var prop_type: String = "signpost"
@export var title_label: String = "Trail Signpost"
@export_multiline var message_text: String = "Meadow Clearing Ahead · Watch the wind direction."
@export var landmark_key: String = ""
@export var landmark_name: String = ""
@export var radius: float = 3.2

var _crate_used_today: int = -1
var _aim_offset: Vector3 = Vector3(0.0, 0.8, 0.0)


func _ready() -> void:
	add_to_group("interactable")
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = radius
	col.shape = sph
	add_child(col)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

	_setup_aim_hitbox()


func _setup_aim_hitbox() -> void:
	var parent_node := get_parent()
	if parent_node != null:
		_tag_collision_owners_recursive(parent_node)

	var aim_area := Area3D.new()
	aim_area.name = "AimHitbox"
	aim_area.collision_layer = 8
	aim_area.collision_mask = 0
	aim_area.monitoring = false
	aim_area.monitorable = true
	aim_area.set_meta("interactable_owner", self)

	var shape_node := CollisionShape3D.new()
	var box_size := Vector3(1.2, 1.4, 1.2)
	var center_off := Vector3(0.0, 0.7, 0.0)

	match prop_type:
		"supply_crate":
			box_size = Vector3(1.5, 1.2, 1.5)
			center_off = Vector3(0.0, 0.55, 0.0)
		"research_board":
			box_size = Vector3(1.9, 2.2, 0.95)
			center_off = Vector3(0.0, 1.1, 0.0)
		"signpost":
			if landmark_key == "":
				box_size = Vector3(1.25, 2.15, 0.95)
				center_off = Vector3(0.0, 1.05, 0.0)
			else:
				box_size = Vector3(4.2, 3.2, 4.2)
				center_off = Vector3(0.0, 1.5, 0.0)
		"cairn":
			if landmark_key == "banyan_sanctuary":
				box_size = Vector3(4.4, 5.0, 4.4)
				center_off = Vector3(0.0, 2.4, 0.0)
			else:
				box_size = Vector3(1.4, 1.6, 1.4)
				center_off = Vector3(0.0, 0.75, 0.0)
		"camera_trap":
			box_size = Vector3(1.1, 1.5, 1.1)
			center_off = Vector3(0.0, 0.75, 0.0)

	var box := BoxShape3D.new()
	box.size = box_size
	shape_node.shape = box
	shape_node.position = center_off
	_aim_offset = center_off
	aim_area.add_child(shape_node)
	add_child(aim_area)


func _tag_collision_owners_recursive(node: Node) -> void:
	if node == self:
		return
	if node is CollisionObject3D:
		node.set_meta("interactable_owner", self)
	for c in node.get_children():
		_tag_collision_owners_recursive(c)


func get_interact_range() -> float:
	return maxf(4.8, radius + 1.5)


func get_aim_target_position() -> Vector3:
	return global_position + _aim_offset


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		GameState.register_interactable(self)
		if landmark_key != "":
			GameState.discover_landmark(landmark_key, landmark_name, true)


func _on_body_exited(body: Node) -> void:
	if body.is_in_group("player"):
		GameState.unregister_interactable(self)


func get_interact_prompt() -> String:
	match prop_type:
		"supply_crate":
			return "[G] Restock Field Kit (Camp Supply Crate)"
		"research_board":
			return "[G] Inspect Expedition Survey Board"
		"cairn":
			return "[G] Examine Trail Cairn (%s)" % title_label
		"camera_trap":
			return "[G] Inspect Field Camera Trap"
	return "[G] Read %s" % title_label


func interact() -> void:
	if landmark_key != "":
		GameState.discover_landmark(landmark_key, landmark_name, true)

	match prop_type:
		"supply_crate":
			if _crate_used_today == GameState.day_count:
				GameState.context_hint_changed.emit("Camp Crate already restocked today. Return tomorrow or trade with Tariq!")
			else:
				_crate_used_today = GameState.day_count
				GameState.supplies["trail_ration"] = int(GameState.supplies.get("trail_ration", 0)) + 1
				GameState.player_stamina = 100.0
				GameState.player_exhausted = false
				GameState._stamina_restore_pending = true
				AudioManager.play_item_use()
				GameState.inventory_updated.emit()
				GameState.context_hint_changed.emit("Restocked from Camp Crate: +1 Trail Ration & Full Stamina!")
		"research_board":
			AudioManager.play_journal_flip()
			GameState.set_story_open(true)
		"cairn", "signpost", "camera_trap":
			AudioManager.play_ui_click()
			GameState.context_hint_changed.emit(message_text)
