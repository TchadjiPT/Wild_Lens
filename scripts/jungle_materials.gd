class_name JungleMaterials
extends RefCounted

static var _initialized: bool = false

static var terrain_mat: ShaderMaterial
static var water_mat: ShaderMaterial
static var canopy_mat: ShaderMaterial
static var palm_mat: ShaderMaterial
static var fern_mat: ShaderMaterial
static var grass_card_mat: ShaderMaterial
static var debris_mat: ShaderMaterial
static var rock_mat: ShaderMaterial
static var god_ray_mat: ShaderMaterial

static var bark_mat: StandardMaterial3D
static var bamboo_mat: StandardMaterial3D
static var wood_plank_mat: StandardMaterial3D
static var ridge_mat: StandardMaterial3D
static var ember_mat: StandardMaterial3D
static var deer_fur_mat: StandardMaterial3D
static var deer_belly_mat: StandardMaterial3D
static var deer_dark_mat: StandardMaterial3D
static var deer_eye_mat: StandardMaterial3D
static var deer_antler_mat: StandardMaterial3D
static var peafowl_mat: StandardMaterial3D
static var sambar_fur_mat: StandardMaterial3D
static var leopard_fur_mat: StandardMaterial3D
static var leopard_eye_mat: StandardMaterial3D
static var tent_mat: StandardMaterial3D

# Photographer realistic character PBR materials
static var char_skin_mat: StandardMaterial3D
static var char_hair_mat: StandardMaterial3D
static var char_shirt_mat: StandardMaterial3D
static var char_vest_mat: StandardMaterial3D
static var char_pants_mat: StandardMaterial3D
static var char_boots_mat: StandardMaterial3D
static var char_sole_mat: StandardMaterial3D
static var char_hat_mat: StandardMaterial3D
static var char_backpack_mat: StandardMaterial3D
static var char_strap_mat: StandardMaterial3D
static var cam_body_mat: StandardMaterial3D
static var cam_metal_mat: StandardMaterial3D
static var cam_glass_mat: StandardMaterial3D

static var _slot_map: Dictionary = {}


static func _make_char_cloth_mat(col: Color, normal_tex: Texture2D, rough_tex: Texture2D, base_rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.normal_enabled = true
	m.normal_texture = normal_tex
	m.normal_scale = 0.45
	m.roughness_texture = rough_tex
	m.roughness = base_rough
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(4.5, 4.5, 4.5)
	return m


static func ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true

	# 1. Terrain splat shader
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = load("res://shaders/jungle_terrain.gdshader")
	terrain_mat.set_shader_parameter("floor_albedo", load("res://assets/textures/floor_albedo.png"))
	terrain_mat.set_shader_parameter("floor_normal", load("res://assets/textures/floor_normal.png"))
	terrain_mat.set_shader_parameter("floor_roughness", load("res://assets/textures/floor_roughness.png"))
	terrain_mat.set_shader_parameter("grass_albedo", load("res://assets/textures/grass_albedo.png"))
	terrain_mat.set_shader_parameter("grass_normal", load("res://assets/textures/grass_normal.png"))
	terrain_mat.set_shader_parameter("grass_roughness", load("res://assets/textures/grass_roughness.png"))
	terrain_mat.set_shader_parameter("mud_albedo", load("res://assets/textures/mud_albedo.png"))
	terrain_mat.set_shader_parameter("mud_normal", load("res://assets/textures/mud_normal.png"))
	terrain_mat.set_shader_parameter("mud_roughness", load("res://assets/textures/mud_roughness.png"))
	terrain_mat.set_shader_parameter("moss_albedo", load("res://assets/textures/moss_albedo.png"))
	terrain_mat.set_shader_parameter("moss_normal", load("res://assets/textures/moss_normal.png"))
	terrain_mat.set_shader_parameter("moss_roughness", load("res://assets/textures/moss_roughness.png"))
	terrain_mat.set_shader_parameter("water_level", ValleyTerrainData.WATER_LEVEL)
	terrain_mat.set_shader_parameter("wetness", 0.08)
	terrain_mat.set_shader_parameter("rain_intensity", 0.0)

	# 2. River & wetland water shader
	water_mat = ShaderMaterial.new()
	water_mat.shader = load("res://shaders/jungle_water.gdshader")
	water_mat.set_shader_parameter("water_normal", load("res://assets/textures/water_normal.png"))
	water_mat.set_shader_parameter("rain_intensity", 0.0)

	# 3. Foliage shaders
	var foliage_shader: Shader = load("res://shaders/jungle_foliage.gdshader")

	canopy_mat = ShaderMaterial.new()
	canopy_mat.shader = foliage_shader
	canopy_mat.set_shader_parameter("albedo_tex", load("res://assets/textures/foliage_canopy.png"))
	canopy_mat.set_shader_parameter("normal_tex", load("res://assets/textures/foliage_canopy_normal.png"))
	canopy_mat.set_shader_parameter("roughness_tex", load("res://assets/textures/foliage_canopy_roughness.png"))
	canopy_mat.set_shader_parameter("use_normal_map", true)
	canopy_mat.set_shader_parameter("tint_color", Color(0.74, 0.86, 0.68))
	canopy_mat.set_shader_parameter("wind_strength", 0.12)
	canopy_mat.set_shader_parameter("alpha_scissor", 0.42)

	palm_mat = ShaderMaterial.new()
	palm_mat.shader = foliage_shader
	palm_mat.set_shader_parameter("albedo_tex", load("res://assets/textures/foliage_palm.png"))
	palm_mat.set_shader_parameter("use_normal_map", false)
	palm_mat.set_shader_parameter("tint_color", Color(0.74, 0.88, 0.66))
	palm_mat.set_shader_parameter("wind_strength", 0.18)
	palm_mat.set_shader_parameter("alpha_scissor", 0.40)

	fern_mat = ShaderMaterial.new()
	fern_mat.shader = foliage_shader
	fern_mat.set_shader_parameter("albedo_tex", load("res://assets/textures/foliage_fern.png"))
	fern_mat.set_shader_parameter("normal_tex", load("res://assets/textures/foliage_fern_normal.png"))
	fern_mat.set_shader_parameter("roughness_tex", load("res://assets/textures/foliage_fern_roughness.png"))
	fern_mat.set_shader_parameter("use_normal_map", true)
	fern_mat.set_shader_parameter("tint_color", Color(0.76, 0.88, 0.68))
	fern_mat.set_shader_parameter("wind_strength", 0.10)
	fern_mat.set_shader_parameter("alpha_scissor", 0.42)

	grass_card_mat = ShaderMaterial.new()
	grass_card_mat.shader = foliage_shader
	grass_card_mat.set_shader_parameter("albedo_tex", load("res://assets/textures/foliage_grass.png"))
	grass_card_mat.set_shader_parameter("use_normal_map", false)
	grass_card_mat.set_shader_parameter("tint_color", Color(0.64, 0.78, 0.50))
	grass_card_mat.set_shader_parameter("wind_strength", 0.16)
	grass_card_mat.set_shader_parameter("alpha_scissor", 0.36)

	debris_mat = ShaderMaterial.new()
	debris_mat.shader = foliage_shader
	debris_mat.set_shader_parameter("albedo_tex", load("res://assets/textures/foliage_debris.png"))
	debris_mat.set_shader_parameter("use_normal_map", false)
	debris_mat.set_shader_parameter("tint_color", Color(0.66, 0.62, 0.56))
	debris_mat.set_shader_parameter("wind_strength", 0.0)
	debris_mat.set_shader_parameter("alpha_scissor", 0.40)

	# 4. Mossy rock shader
	rock_mat = ShaderMaterial.new()
	rock_mat.shader = load("res://shaders/mossy_rock.gdshader")
	rock_mat.set_shader_parameter("rock_albedo", load("res://assets/textures/rock_albedo.png"))
	rock_mat.set_shader_parameter("rock_normal", load("res://assets/textures/rock_normal.png"))
	rock_mat.set_shader_parameter("rock_roughness", load("res://assets/textures/rock_roughness.png"))
	rock_mat.set_shader_parameter("moss_albedo", load("res://assets/textures/moss_albedo.png"))
	rock_mat.set_shader_parameter("moss_normal", load("res://assets/textures/moss_normal.png"))
	rock_mat.set_shader_parameter("moss_roughness", load("res://assets/textures/moss_roughness.png"))
	rock_mat.set_shader_parameter("moss_amount", 0.72)

	# 5. Canopy sun-shaft god-ray material
	god_ray_mat = ShaderMaterial.new()
	god_ray_mat.shader = load("res://shaders/god_ray.gdshader")
	god_ray_mat.set_shader_parameter("ray_color", Color(1.0, 0.90, 0.65))
	god_ray_mat.set_shader_parameter("ray_intensity", 0.13)

	# 6. Standard PBR Materials
	bark_mat = StandardMaterial3D.new()
	bark_mat.albedo_texture = load("res://assets/textures/bark_albedo.png")
	bark_mat.normal_enabled = true
	bark_mat.normal_texture = load("res://assets/textures/bark_normal.png")
	bark_mat.normal_scale = 1.15
	bark_mat.roughness_texture = load("res://assets/textures/bark_roughness.png")
	bark_mat.roughness = 0.92

	bamboo_mat = StandardMaterial3D.new()
	bamboo_mat.albedo_texture = load("res://assets/textures/bamboo_albedo.png")
	bamboo_mat.normal_enabled = true
	bamboo_mat.normal_texture = load("res://assets/textures/bamboo_normal.png")
	bamboo_mat.normal_scale = 0.85
	bamboo_mat.roughness_texture = load("res://assets/textures/bamboo_roughness.png")
	bamboo_mat.roughness = 0.48
	bamboo_mat.metallic_specular = 0.65

	deer_fur_mat = StandardMaterial3D.new()
	deer_fur_mat.albedo_texture = load("res://assets/textures/deer_fur_albedo.png")
	deer_fur_mat.albedo_color = Color(0.96, 0.92, 0.88)
	deer_fur_mat.normal_enabled = true
	deer_fur_mat.normal_texture = load("res://assets/textures/deer_fur_normal.png")
	deer_fur_mat.normal_scale = 0.55
	deer_fur_mat.roughness_texture = load("res://assets/textures/deer_fur_roughness.png")
	deer_fur_mat.roughness = 0.84
	deer_fur_mat.rim_enabled = true
	deer_fur_mat.rim = 0.24
	deer_fur_mat.rim_tint = 0.65

	deer_belly_mat = StandardMaterial3D.new()
	deer_belly_mat.albedo_color = Color(0.84, 0.77, 0.66)
	deer_belly_mat.normal_enabled = true
	deer_belly_mat.normal_texture = load("res://assets/textures/deer_fur_normal.png")
	deer_belly_mat.normal_scale = 0.35
	deer_belly_mat.roughness = 0.86

	deer_dark_mat = StandardMaterial3D.new()
	deer_dark_mat.albedo_color = Color(0.11, 0.09, 0.08)
	deer_dark_mat.roughness = 0.32
	deer_dark_mat.metallic_specular = 0.75

	deer_eye_mat = StandardMaterial3D.new()
	deer_eye_mat.albedo_color = Color(0.03, 0.025, 0.02)
	deer_eye_mat.roughness = 0.04
	deer_eye_mat.metallic_specular = 1.0

	deer_antler_mat = StandardMaterial3D.new()
	deer_antler_mat.albedo_color = Color(0.68, 0.60, 0.46)
	deer_antler_mat.normal_enabled = true
	deer_antler_mat.normal_texture = load("res://assets/textures/bark_normal.png")
	deer_antler_mat.normal_scale = 0.4
	deer_antler_mat.roughness = 0.62

	tent_mat = StandardMaterial3D.new()
	tent_mat.albedo_color = Color(0.28, 0.33, 0.22)
	tent_mat.roughness = 0.86

	wood_plank_mat = StandardMaterial3D.new()
	wood_plank_mat.albedo_texture = load("res://assets/textures/wood_plank_albedo.png")
	wood_plank_mat.normal_enabled = true
	wood_plank_mat.normal_texture = load("res://assets/textures/wood_plank_normal.png")
	wood_plank_mat.normal_scale = 0.95
	wood_plank_mat.roughness_texture = load("res://assets/textures/wood_plank_roughness.png")
	wood_plank_mat.roughness = 0.84

	ridge_mat = StandardMaterial3D.new()
	ridge_mat.albedo_texture = load("res://assets/textures/ridge_albedo.png")
	ridge_mat.albedo_color = Color(0.48, 0.58, 0.52)
	ridge_mat.roughness = 0.96
	ridge_mat.uv1_triplanar = true
	ridge_mat.uv1_scale = Vector3(0.05, 0.05, 0.05)

	ember_mat = StandardMaterial3D.new()
	ember_mat.albedo_color = Color(0.45, 0.14, 0.04)
	ember_mat.emission_enabled = true
	ember_mat.emission = Color(0.95, 0.34, 0.06)
	ember_mat.emission_energy_multiplier = 0.95

	peafowl_mat = StandardMaterial3D.new()
	peafowl_mat.albedo_texture = load("res://assets/textures/peafowl_albedo.png")
	peafowl_mat.roughness = 0.38
	peafowl_mat.metallic = 0.22
	peafowl_mat.metallic_specular = 0.78
	peafowl_mat.rim_enabled = true
	peafowl_mat.rim = 0.34
	peafowl_mat.rim_tint = 0.55

	sambar_fur_mat = StandardMaterial3D.new()
	sambar_fur_mat.albedo_texture = load("res://assets/textures/sambar_fur_albedo.png")
	sambar_fur_mat.normal_enabled = true
	sambar_fur_mat.normal_texture = load("res://assets/textures/deer_fur_normal.png")
	sambar_fur_mat.normal_scale = 0.72
	sambar_fur_mat.roughness_texture = load("res://assets/textures/deer_fur_roughness.png")
	sambar_fur_mat.roughness = 0.88
	sambar_fur_mat.rim_enabled = true
	sambar_fur_mat.rim = 0.22

	leopard_fur_mat = StandardMaterial3D.new()
	leopard_fur_mat.albedo_texture = load("res://assets/textures/leopard_albedo.png")
	leopard_fur_mat.normal_enabled = true
	leopard_fur_mat.normal_texture = load("res://assets/textures/deer_fur_normal.png")
	leopard_fur_mat.normal_scale = 0.48
	leopard_fur_mat.roughness = 0.52
	leopard_fur_mat.metallic_specular = 0.65
	leopard_fur_mat.rim_enabled = true
	leopard_fur_mat.rim = 0.35
	leopard_fur_mat.rim_tint = 0.65

	leopard_eye_mat = StandardMaterial3D.new()
	leopard_eye_mat.albedo_color = Color(0.95, 0.72, 0.18)
	leopard_eye_mat.emission_enabled = true
	leopard_eye_mat.emission = Color(0.92, 0.68, 0.16)
	leopard_eye_mat.emission_energy_multiplier = 0.9

	# 7. Realistic Photographer Character PBR Materials
	var fab_nrm: Texture2D = load("res://assets/textures/char_fabric_normal.png")
	var fab_rgh: Texture2D = load("res://assets/textures/char_fabric_roughness.png")
	var lth_nrm: Texture2D = load("res://assets/textures/char_leather_normal.png")
	var lth_rgh: Texture2D = load("res://assets/textures/char_leather_roughness.png")
	var met_nrm: Texture2D = load("res://assets/textures/char_metal_normal.png")

	char_skin_mat = StandardMaterial3D.new()
	char_skin_mat.albedo_color = Color(0.75, 0.54, 0.41)
	char_skin_mat.roughness = 0.58
	char_skin_mat.metallic_specular = 0.38
	char_skin_mat.rim_enabled = true
	char_skin_mat.rim = 0.14
	char_skin_mat.rim_tint = 0.45

	char_hair_mat = StandardMaterial3D.new()
	char_hair_mat.albedo_color = Color(0.14, 0.10, 0.08)
	char_hair_mat.normal_enabled = true
	char_hair_mat.normal_texture = fab_nrm
	char_hair_mat.normal_scale = 0.35
	char_hair_mat.roughness = 0.80
	char_hair_mat.uv1_triplanar = true
	char_hair_mat.uv1_scale = Vector3(6.0, 6.0, 6.0)

	char_shirt_mat = _make_char_cloth_mat(Color(0.30, 0.36, 0.24), fab_nrm, fab_rgh, 0.86)
	char_vest_mat = _make_char_cloth_mat(Color(0.60, 0.51, 0.36), fab_nrm, fab_rgh, 0.84)
	char_pants_mat = _make_char_cloth_mat(Color(0.27, 0.25, 0.20), fab_nrm, fab_rgh, 0.88)
	char_hat_mat = _make_char_cloth_mat(Color(0.54, 0.46, 0.32), fab_nrm, fab_rgh, 0.86)
	char_backpack_mat = _make_char_cloth_mat(Color(0.21, 0.26, 0.18), fab_nrm, fab_rgh, 0.84)

	char_boots_mat = StandardMaterial3D.new()
	char_boots_mat.albedo_color = Color(0.24, 0.15, 0.09)
	char_boots_mat.normal_enabled = true
	char_boots_mat.normal_texture = lth_nrm
	char_boots_mat.normal_scale = 0.65
	char_boots_mat.roughness_texture = lth_rgh
	char_boots_mat.roughness = 0.52
	char_boots_mat.metallic_specular = 0.48
	char_boots_mat.uv1_triplanar = true
	char_boots_mat.uv1_scale = Vector3(5.0, 5.0, 5.0)

	char_sole_mat = StandardMaterial3D.new()
	char_sole_mat.albedo_color = Color(0.09, 0.09, 0.09)
	char_sole_mat.roughness = 0.88

	char_strap_mat = StandardMaterial3D.new()
	char_strap_mat.albedo_color = Color(0.13, 0.12, 0.11)
	char_strap_mat.normal_enabled = true
	char_strap_mat.normal_texture = fab_nrm
	char_strap_mat.normal_scale = 0.55
	char_strap_mat.roughness = 0.68
	char_strap_mat.uv1_triplanar = true
	char_strap_mat.uv1_scale = Vector3(8.0, 8.0, 8.0)

	cam_body_mat = StandardMaterial3D.new()
	cam_body_mat.albedo_color = Color(0.10, 0.10, 0.11)
	cam_body_mat.normal_enabled = true
	cam_body_mat.normal_texture = met_nrm
	cam_body_mat.normal_scale = 0.30
	cam_body_mat.metallic = 0.68
	cam_body_mat.roughness = 0.36
	cam_body_mat.metallic_specular = 0.72
	cam_body_mat.uv1_triplanar = true
	cam_body_mat.uv1_scale = Vector3(10.0, 10.0, 10.0)

	cam_metal_mat = StandardMaterial3D.new()
	cam_metal_mat.albedo_color = Color(0.62, 0.57, 0.46)
	cam_metal_mat.metallic = 0.88
	cam_metal_mat.roughness = 0.28
	cam_metal_mat.metallic_specular = 0.85

	cam_glass_mat = StandardMaterial3D.new()
	cam_glass_mat.albedo_color = Color(0.05, 0.18, 0.28)
	cam_glass_mat.metallic = 0.18
	cam_glass_mat.roughness = 0.04
	cam_glass_mat.metallic_specular = 1.0

	_slot_map = {
		"Mat_Terrain": terrain_mat,
		"Mat_Water": water_mat,
		"Mat_Bark": bark_mat,
		"Mat_Canopy": canopy_mat,
		"Mat_Palm": palm_mat,
		"Mat_Fern": fern_mat,
		"Mat_GrassCard": grass_card_mat,
		"Mat_Bamboo": bamboo_mat,
		"Mat_WoodPlank": wood_plank_mat,
		"Mat_Ridge": ridge_mat,
		"Mat_Ember": ember_mat,
		"Mat_Rock": rock_mat,
		"Mat_Debris": debris_mat,
		"Mat_DeerFur": deer_fur_mat,
		"Mat_DeerBelly": deer_belly_mat,
		"Mat_DeerDark": deer_dark_mat,
		"Mat_DeerEye": deer_eye_mat,
		"Mat_DeerAntler": deer_antler_mat,
		"Mat_Peafowl": peafowl_mat,
		"Mat_SambarFur": sambar_fur_mat,
		"Mat_LeopardFur": leopard_fur_mat,
		"Mat_LeopardEye": leopard_eye_mat,
		"Mat_TentCanvas": tent_mat,
		"Mat_CharSkin": char_skin_mat,
		"Mat_CharHair": char_hair_mat,
		"Mat_CharShirt": char_shirt_mat,
		"Mat_CharVest": char_vest_mat,
		"Mat_CharPants": char_pants_mat,
		"Mat_CharBoots": char_boots_mat,
		"Mat_CharSole": char_sole_mat,
		"Mat_CharHat": char_hat_mat,
		"Mat_CharBackpack": char_backpack_mat,
		"Mat_CharStrap": char_strap_mat,
		"Mat_CamBody": cam_body_mat,
		"Mat_CamMetal": cam_metal_mat,
		"Mat_CamGlass": cam_glass_mat,
	}


static func apply_materials_recursive(node: Node) -> void:
	ensure_initialized()
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var n := mi.name
		if n.begins_with("Canopy") or n.begins_with("PalmFronds") or n.begins_with("BambooLeaves") or n.begins_with("TallGrassClump") or n.begins_with("JungleFern") or n.begins_with("JungleBush") or n.begins_with("ForestDebris") or n.begins_with("HoofTrack") or n.begins_with("SteppingStone") or n.begins_with("DistantRidge") or n.begins_with("Ridge"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if n.begins_with("TallGrassClump"):
			mi.visibility_range_end = 68.0
			mi.visibility_range_end_margin = 8.0
		if mi.mesh != null:
			for si in range(mi.mesh.get_surface_count()):
				var orig := mi.mesh.surface_get_material(si)
				if orig != null and _slot_map.has(orig.resource_name):
					mi.set_surface_override_material(si, _slot_map[orig.resource_name])
	for c in node.get_children():
		apply_materials_recursive(c)


static func get_surface_material_for_slot(slot_name: String) -> Material:
	ensure_initialized()
	return _slot_map.get(slot_name, null)


static func update_environment_uniforms(
	wetness: float,
	rain_intensity: float,
	wind_dir: Vector3,
	sky_reflect: Color,
	ray_col: Color,
	ray_intensity: float,
	wind_mult: float = 1.0,
	season_foliage_tint: Color = Color.WHITE
) -> void:
	ensure_initialized()
	terrain_mat.set_shader_parameter("wetness", wetness)
	terrain_mat.set_shader_parameter("rain_intensity", rain_intensity)
	terrain_mat.set_shader_parameter("sky_reflect_color", sky_reflect)
	rock_mat.set_shader_parameter("wetness", wetness)
	water_mat.set_shader_parameter("rain_intensity", rain_intensity)
	water_mat.set_shader_parameter("sky_reflect_color", sky_reflect)

	canopy_mat.set_shader_parameter("wind_strength", 0.12 * wind_mult)
	canopy_mat.set_shader_parameter("tint_color", Color(0.74, 0.86, 0.68) * season_foliage_tint)
	palm_mat.set_shader_parameter("wind_strength", 0.18 * wind_mult)
	palm_mat.set_shader_parameter("tint_color", Color(0.74, 0.88, 0.66) * season_foliage_tint)
	fern_mat.set_shader_parameter("wind_strength", 0.10 * wind_mult)
	fern_mat.set_shader_parameter("tint_color", Color(0.76, 0.88, 0.68) * season_foliage_tint)
	grass_card_mat.set_shader_parameter("wind_strength", 0.16 * wind_mult)
	grass_card_mat.set_shader_parameter("tint_color", Color(0.64, 0.78, 0.50) * season_foliage_tint)

	for fm in [canopy_mat, palm_mat, fern_mat, grass_card_mat]:
		fm.set_shader_parameter("wind_dir", wind_dir)
		fm.set_shader_parameter("wetness", wetness)

	var bark_tint := Color.WHITE.lerp(Color(0.66, 0.67, 0.68), wetness)
	bark_mat.albedo_color = bark_tint
	bark_mat.roughness = lerpf(0.92, 0.28, wetness)
	wood_plank_mat.albedo_color = Color.WHITE.lerp(Color(0.68, 0.66, 0.64), wetness)
	wood_plank_mat.roughness = lerpf(0.84, 0.26, wetness)
	ridge_mat.albedo_color = Color(0.68, 0.78, 0.72) * season_foliage_tint
	bamboo_mat.albedo_color = Color.WHITE.lerp(Color(0.75, 0.78, 0.75), wetness)
	bamboo_mat.roughness = lerpf(0.48, 0.16, wetness)
	tent_mat.roughness = lerpf(0.86, 0.35, wetness)

	# Photographer clothing & gear subtle rain wetness response
	char_shirt_mat.albedo_color = Color(0.30, 0.36, 0.24).lerp(Color(0.18, 0.22, 0.14), wetness * 0.75)
	char_shirt_mat.roughness = lerpf(0.86, 0.42, wetness)
	char_vest_mat.albedo_color = Color(0.60, 0.51, 0.36).lerp(Color(0.38, 0.31, 0.21), wetness * 0.75)
	char_vest_mat.roughness = lerpf(0.84, 0.40, wetness)
	char_pants_mat.albedo_color = Color(0.27, 0.25, 0.20).lerp(Color(0.15, 0.14, 0.11), wetness * 0.75)
	char_pants_mat.roughness = lerpf(0.88, 0.44, wetness)
	char_hat_mat.albedo_color = Color(0.54, 0.46, 0.32).lerp(Color(0.34, 0.28, 0.19), wetness * 0.72)
	char_hat_mat.roughness = lerpf(0.86, 0.42, wetness)
	char_backpack_mat.albedo_color = Color(0.21, 0.26, 0.18).lerp(Color(0.13, 0.16, 0.11), wetness * 0.72)
	char_backpack_mat.roughness = lerpf(0.84, 0.38, wetness)
	char_boots_mat.roughness = lerpf(0.52, 0.20, wetness)
	cam_body_mat.roughness = lerpf(0.36, 0.18, wetness)

	god_ray_mat.set_shader_parameter("ray_color", ray_col)
	god_ray_mat.set_shader_parameter("ray_intensity", ray_intensity)


static func cleanup() -> void:
	_initialized = false
	_slot_map.clear()
	terrain_mat = null
	water_mat = null
	canopy_mat = null
	palm_mat = null
	fern_mat = null
	grass_card_mat = null
	debris_mat = null
	rock_mat = null
	god_ray_mat = null
	bark_mat = null
	bamboo_mat = null
	wood_plank_mat = null
	ridge_mat = null
	ember_mat = null
	deer_fur_mat = null
	deer_belly_mat = null
	deer_dark_mat = null
	deer_eye_mat = null
	deer_antler_mat = null
	peafowl_mat = null
	sambar_fur_mat = null
	leopard_fur_mat = null
	leopard_eye_mat = null
	tent_mat = null
	char_skin_mat = null
	char_hair_mat = null
	char_shirt_mat = null
	char_vest_mat = null
	char_pants_mat = null
	char_boots_mat = null
	char_sole_mat = null
	char_hat_mat = null
	char_backpack_mat = null
	char_strap_mat = null
	cam_body_mat = null
	cam_metal_mat = null
	cam_glass_mat = null
