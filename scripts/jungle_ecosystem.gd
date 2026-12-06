class_name JungleEcosystem
extends Node3D

var _sun_shafts: Array[MeshInstance3D] = []


func _ready() -> void:
	JungleMaterials.ensure_initialized()
	_populate_ecosystem()
	_populate_pathways_and_ridges()
	_build_canopy_sun_shafts()


func _find_mesh_by_prefix(node: Node, prefix: String) -> MeshInstance3D:
	if node is MeshInstance3D and node.name.begins_with(prefix):
		return node as MeshInstance3D
	for c in node.get_children():
		var res := _find_mesh_by_prefix(c, prefix)
		if res != null:
			return res
	return null


func _extract_mesh_and_mat(glb_path: String, node_name: String, slot_fallback: String) -> Dictionary:
	var packed: PackedScene = load(glb_path)
	if packed == null:
		return {}
	var inst := packed.instantiate()
	var mi := _find_mesh_by_prefix(inst, node_name)
	if mi == null or mi.mesh == null:
		inst.queue_free()
		return {}
	var mesh_copy := mi.mesh
	var mat := JungleMaterials.get_surface_material_for_slot(slot_fallback)
	if mesh_copy.get_surface_count() > 0:
		var orig := mesh_copy.surface_get_material(0)
		if orig != null:
			var m2 := JungleMaterials.get_surface_material_for_slot(orig.resource_name)
			if m2 != null:
				mat = m2
	inst.queue_free()
	return {"mesh": mesh_copy, "mat": mat}


func _create_multimesh_layer(
	layer_name: String,
	mesh: Mesh,
	mat: Material,
	transforms: Array[Transform3D],
	vis_end: float,
	cast_shadows: GeometryInstance3D.ShadowCastingSetting
) -> void:
	if mesh == null or transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = layer_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = cast_shadows
	mmi.visibility_range_end = vis_end
	mmi.visibility_range_end_margin = 10.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	add_child(mmi)


func _is_clear_zone(x: float, z: float, min_glade_r: float) -> bool:
	# Keep Base Camp vista, trail, bridge, banyan, and lookout tower clear of random trees
	if z > 20.0 and absf(x) < 12.5:
		return true
	if Vector2(x, z - 2.0).length() < min_glade_r:
		return true
	if Vector2(x - 19.5, z - 6.0).length() < 9.0:
		return true
	if Vector2(x + 4.0, z + 34.0).length() < 11.0:
		return true
	if Vector2(x - 38.0, z + 26.0).length() < 10.5:
		return true
	return false


func _populate_ecosystem() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261204

	var t_a_trunk: Array[Transform3D] = []
	var t_a_canopy: Array[Transform3D] = []
	var t_b_trunk: Array[Transform3D] = []
	var t_b_canopy: Array[Transform3D] = []

	# Combined outer ring + mid perimeter trees (replaces 51 separate Tree nodes with MultiMesh!)
	for i in range(138):
		var ang := rng.randf() * TAU
		var rad := rng.randf_range(26.0, 84.0)
		var x := cos(ang) * rad
		var z := sin(ang) * rad
		if _is_clear_zone(x, z, 24.5):
			continue
		var h := ValleyTerrainData.get_height(x, z)
		if h < ValleyTerrainData.WATER_LEVEL + 0.08:
			continue
		var sc := rng.randf_range(0.88, 1.38)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc)
		var xf := Transform3D(b, Vector3(x, h - 0.15, z))
		if i % 2 == 0:
			t_a_trunk.append(xf)
			t_a_canopy.append(xf)
		else:
			t_b_trunk.append(xf)
			t_b_canopy.append(xf)

	var palm_xf: Array[Transform3D] = []
	for i in range(54):
		var x: float
		var z: float
		if i < 28:
			z = rng.randf_range(-48.0, 38.0)
			var sx := ValleyTerrainData.get_stream_center_x(z)
			var sw := ValleyTerrainData.get_stream_half_width(z)
			var side := -1.0 if (i % 2 == 0) else 1.0
			x = sx + side * (sw + rng.randf_range(1.2, 6.2))
		else:
			var ang := rng.randf() * TAU
			var rad := rng.randf_range(22.0, 58.0)
			x = cos(ang) * rad
			z = sin(ang) * rad
		if _is_clear_zone(x, z, 19.0):
			continue
		var h := ValleyTerrainData.get_height(x, z)
		if h < ValleyTerrainData.WATER_LEVEL + 0.04:
			continue
		var sc := rng.randf_range(0.82, 1.24)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc)
		palm_xf.append(Transform3D(b, Vector3(x, h - 0.12, z)))

	var bamboo_xf: Array[Transform3D] = []
	var grove_centers := [
		Vector2(-26.0, -10.0), Vector2(-31.0, -16.0), Vector2(-24.0, -21.0),
		Vector2(-24.0, 18.0), Vector2(-29.0, 4.0),
		Vector2(31.0, 16.0), Vector2(34.0, -4.0),
		Vector2(-14.0, -32.0), Vector2(12.0, -34.0), Vector2(18.0, 32.0),
		Vector2(-18.0, 34.0),
	]
	for gc in grove_centers:
		for _j in range(4):
			var x: float = gc.x + rng.randf_range(-5.5, 5.5)
			var z: float = gc.y + rng.randf_range(-5.5, 5.5)
			var h := ValleyTerrainData.get_height(x, z)
			if h < ValleyTerrainData.WATER_LEVEL + 0.08:
				continue
			var sc := rng.randf_range(0.85, 1.28)
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc)
			bamboo_xf.append(Transform3D(b, Vector3(x, h - 0.10, z)))

	var bush_xf: Array[Transform3D] = []
	for i in range(105):
		var ang := rng.randf() * TAU
		var rad := rng.randf_range(16.5, 58.0)
		var x := cos(ang) * rad
		var z := sin(ang) * rad
		if _is_clear_zone(x, z, 16.5):
			continue
		var h := ValleyTerrainData.get_height(x, z)
		if h < ValleyTerrainData.WATER_LEVEL + 0.06:
			continue
		var sc := rng.randf_range(0.75, 1.32)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc)
		bush_xf.append(Transform3D(b, Vector3(x, h - 0.06, z)))

	var fern_xf: Array[Transform3D] = []
	for i in range(230):
		var x: float
		var z: float
		if i < 80:
			z = rng.randf_range(-42.0, 44.0)
			var sx := ValleyTerrainData.get_stream_center_x(z)
			var sw := ValleyTerrainData.get_stream_half_width(z)
			var side := -1.0 if (i % 2 == 0) else 1.0
			x = sx + side * (sw + rng.randf_range(0.3, 5.0))
		else:
			var ang := rng.randf() * TAU
			var rad := rng.randf_range(12.5, 54.0)
			x = cos(ang) * rad
			z = sin(ang) * rad
		if _is_clear_zone(x, z, 11.5):
			continue
		var h := ValleyTerrainData.get_height(x, z)
		if h < ValleyTerrainData.WATER_LEVEL + 0.12:
			continue
		var sc := rng.randf_range(0.65, 1.28)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc)
		fern_xf.append(Transform3D(b, Vector3(x, h - 0.04, z)))

	var debris_xf: Array[Transform3D] = []
	for i in range(150):
		var ang := rng.randf() * TAU
		var rad := rng.randf_range(14.0, 52.0)
		var x := cos(ang) * rad
		var z := sin(ang) * rad
		var h := ValleyTerrainData.get_height(x, z)
		if h < ValleyTerrainData.WATER_LEVEL + 0.08:
			continue
		var sc := rng.randf_range(0.38, 0.72)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc)
		debris_xf.append(Transform3D(b, Vector3(x, h + 0.015, z)))

	var shore_grass_xf: Array[Transform3D] = []
	for i in range(110):
		var z := rng.randf_range(-42.0, 42.0)
		var sx := ValleyTerrainData.get_stream_center_x(z)
		var sw := ValleyTerrainData.get_stream_half_width(z)
		var side := -1.0 if (i % 2 == 0) else 1.0
		var x := sx + side * (sw * rng.randf_range(0.75, 1.45))
		var h := ValleyTerrainData.get_height(x, z)
		if h < ValleyTerrainData.WATER_LEVEL - 0.16 or h > ValleyTerrainData.WATER_LEVEL + 0.85:
			continue
		var sc := rng.randf_range(0.65, 1.15)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc)
		shore_grass_xf.append(Transform3D(b, Vector3(x, h - 0.06, z)))

	var d_ta_t := _extract_mesh_and_mat("res://assets/models/jungle_tree_a.glb", "Trunk", "Mat_Bark")
	var d_ta_c := _extract_mesh_and_mat("res://assets/models/jungle_tree_a.glb", "Canopy", "Mat_Canopy")
	var d_tb_t := _extract_mesh_and_mat("res://assets/models/jungle_tree_b.glb", "Trunk", "Mat_Bark")
	var d_tb_c := _extract_mesh_and_mat("res://assets/models/jungle_tree_b.glb", "Canopy", "Mat_Canopy")
	var d_palm_t := _extract_mesh_and_mat("res://assets/models/jungle_palm.glb", "PalmTrunk", "Mat_Bark")
	var d_palm_f := _extract_mesh_and_mat("res://assets/models/jungle_palm.glb", "PalmFronds", "Mat_Palm")
	var d_bam_c := _extract_mesh_and_mat("res://assets/models/bamboo_clump.glb", "BambooCulms", "Mat_Bamboo")
	var d_bam_l := _extract_mesh_and_mat("res://assets/models/bamboo_clump.glb", "BambooLeaves", "Mat_Canopy")
	var d_bush := _extract_mesh_and_mat("res://assets/models/jungle_bush.glb", "JungleBush", "Mat_Canopy")
	var d_fern := _extract_mesh_and_mat("res://assets/models/jungle_fern.glb", "JungleFern", "Mat_Fern")
	var d_deb := _extract_mesh_and_mat("res://assets/models/forest_debris.glb", "ForestDebris", "Mat_Debris")
	var d_grass := _extract_mesh_and_mat("res://assets/models/tall_grass_clump.glb", "TallGrassClump", "Mat_GrassCard")

	_create_multimesh_layer("MM_TreesA_Trunk", d_ta_t.get("mesh"), d_ta_t.get("mat"), t_a_trunk, 145.0, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	_create_multimesh_layer("MM_TreesA_Canopy", d_ta_c.get("mesh"), d_ta_c.get("mat"), t_a_canopy, 145.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_create_multimesh_layer("MM_TreesB_Trunk", d_tb_t.get("mesh"), d_tb_t.get("mat"), t_b_trunk, 138.0, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	_create_multimesh_layer("MM_TreesB_Canopy", d_tb_c.get("mesh"), d_tb_c.get("mat"), t_b_canopy, 138.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_create_multimesh_layer("MM_Palms_Trunk", d_palm_t.get("mesh"), d_palm_t.get("mat"), palm_xf, 88.0, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	_create_multimesh_layer("MM_Palms_Fronds", d_palm_f.get("mesh"), d_palm_f.get("mat"), palm_xf, 88.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_create_multimesh_layer("MM_Bamboo_Culms", d_bam_c.get("mesh"), d_bam_c.get("mat"), bamboo_xf, 82.0, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	_create_multimesh_layer("MM_Bamboo_Leaves", d_bam_l.get("mesh"), d_bam_l.get("mat"), bamboo_xf, 82.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_create_multimesh_layer("MM_JungleBushes", d_bush.get("mesh"), d_bush.get("mat"), bush_xf, 56.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_create_multimesh_layer("MM_JungleFerns", d_fern.get("mesh"), d_fern.get("mat"), fern_xf, 44.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_create_multimesh_layer("MM_ForestDebris", d_deb.get("mesh"), d_deb.get("mat"), debris_xf, 30.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_create_multimesh_layer("MM_ShoreGrass", d_grass.get("mesh"), d_grass.get("mat"), shore_grass_xf, 50.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)

	var log_packed: PackedScene = load("res://assets/models/fallen_log.glb")
	if log_packed != null:
		var log_spots := [
			Vector3(-14.5, 0.0, 21.0),
			Vector3(9.5, 0.0, 28.5),
			Vector3(-19.5, 0.0, -5.0),
			Vector3(11.5, 0.0, -21.5),
			Vector3(-8.5, 0.0, 36.0),
			Vector3(28.5, 0.0, 8.5),
		]
		for lp in log_spots:
			var lg := log_packed.instantiate() as Node3D
			var ly := ValleyTerrainData.get_height(lp.x, lp.z)
			lg.position = Vector3(lp.x, ly - 0.08, lp.z)
			lg.rotation.y = rng.randf() * TAU
			lg.scale = Vector3.ONE * rng.randf_range(0.9, 1.3)
			add_child(lg)
			JungleMaterials.apply_materials_recursive(lg)


func _populate_pathways_and_ridges() -> void:
	# 1. Distant misty mountain ridges ring for background depth
	var ridge_packed: PackedScene = load("res://assets/models/distant_ridges.glb")
	if ridge_packed != null:
		var r_inst := ridge_packed.instantiate() as Node3D
		r_inst.name = "DistantRidges"
		add_child(r_inst)
		JungleMaterials.apply_materials_recursive(r_inst)

	# 2. Stepping stones along main Camp -> Meadow trail & Bridge approach via MultiMesh
	var rng := RandomNumberGenerator.new()
	rng.seed = 88421
	var step_xf: Array[Transform3D] = []

	var z := 44.5
	while z >= 15.0:
		var tx := 2.4 * sin((z - 22.0) * 0.09) + rng.randf_range(-0.35, 0.35)
		var hy := ValleyTerrainData.get_height(tx, z)
		var sc := rng.randf_range(0.72, 1.05)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * 0.8, sc))
		step_xf.append(Transform3D(b, Vector3(tx, hy + 0.01, z)))
		z -= 1.65

	# Trail branch east toward Wooden Footbridge (from (4, 14) to (12, 6))
	for i in range(7):
		var u := float(i) / 6.0
		var bx := lerpf(4.5, 12.2, u) + rng.randf_range(-0.25, 0.25)
		var bz := lerpf(14.0, 6.0, u) + rng.randf_range(-0.25, 0.25)
		var by := ValleyTerrainData.get_height(bx, bz)
		var sc := rng.randf_range(0.70, 0.98)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * 0.8, sc))
		step_xf.append(Transform3D(b, Vector3(bx, by + 0.01, bz)))

	# Trail branch north-west toward Bamboo Grove (from (-6, 6) to (-25, -10))
	for i in range(11):
		var u := float(i) / 10.0
		var bx := lerpf(-6.0, -25.0, u) + rng.randf_range(-0.3, 0.3)
		var bz := lerpf(6.0, -10.0, u) + rng.randf_range(-0.3, 0.3)
		var by := ValleyTerrainData.get_height(bx, bz)
		var sc := rng.randf_range(0.68, 0.96)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(sc, sc * 0.8, sc))
		step_xf.append(Transform3D(b, Vector3(bx, by + 0.01, bz)))

	var d_step := _extract_mesh_and_mat("res://assets/models/stone_step.glb", "SteppingStone", "Mat_Rock")
	_create_multimesh_layer("MM_SteppingStones", d_step.get("mesh"), d_step.get("mat"), step_xf, 44.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)


func _build_canopy_sun_shafts() -> void:
	var shaft_mesh := CylinderMesh.new()
	shaft_mesh.top_radius = 1.6
	shaft_mesh.bottom_radius = 4.2
	shaft_mesh.height = 18.0
	shaft_mesh.radial_segments = 12
	shaft_mesh.rings = 2
	shaft_mesh.cap_top = false
	shaft_mesh.cap_bottom = false

	var shaft_positions := [
		Vector3(-4.0, 7.2, 6.0),
		Vector3(6.5, 7.0, -1.5),
		Vector3(18.0, 6.8, 4.0),
		Vector3(-12.0, 7.5, 18.0),
		Vector3(14.0, 7.0, 22.0),
		Vector3(-8.0, 7.6, -12.0),
	]
	for p in shaft_positions:
		var mi := MeshInstance3D.new()
		mi.mesh = shaft_mesh
		mi.material_override = JungleMaterials.god_ray_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 78.0
		mi.visibility_range_end_margin = 10.0
		mi.position = p
		add_child(mi)
		_sun_shafts.append(mi)


func update_sun_shaft_angles(sun_rot_deg: Vector3) -> void:
	for s in _sun_shafts:
		if is_instance_valid(s):
			s.rotation_degrees = Vector3(90.0 + sun_rot_deg.x, sun_rot_deg.y, 0.0)
