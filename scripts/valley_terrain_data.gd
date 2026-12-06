class_name ValleyTerrainData
extends RefCounted

const WATER_LEVEL: float = -0.35


static func get_stream_center_x(z: float) -> float:
	return 19.5 + 6.5 * sin(z * 0.062) + 2.4 * cos(z * 0.135 + 0.7)


static func get_stream_half_width(z: float) -> float:
	# Widens into a shallow wetland basin around z in [-14, 14]
	var wetland := exp(-pow((z - 1.0) / 14.0, 2.0))
	return 3.8 + 3.6 * wetland + 0.8 * sin(z * 0.11)


static func _fbm_detail(x: float, z: float) -> float:
	var n := 0.0
	n += 0.62 * sin(x * 0.075 + 0.3) * cos(z * 0.068 - 0.2)
	n += 0.36 * sin((x * 0.82 + z * 0.57) * 0.13 + 1.1)
	n += 0.22 * cos((x * 0.48 - z * 0.88) * 0.23 - 0.5)
	n += 0.12 * sin((x * 0.91 + z * 0.41) * 0.42 + 2.0)
	n += 0.06 * cos((x * 0.33 - z * 0.94) * 0.78 + 0.4)
	return n


static func get_height(x: float, z: float) -> float:
	var r_meadow := sqrt(pow(x / 46.0, 2.0) + pow((z - 2.0) / 42.0, 2.0))
	var rim_base := maxf(0.0, r_meadow - 0.82)
	var rim := pow(rim_base, 1.72) * 9.5
	# Ridged jungle hills on outer perimeter
	var ridge_mod := 1.0 + 0.35 * sin(x * 0.055 - z * 0.048) + 0.22 * cos(x * 0.09 + z * 0.085)
	rim *= ridge_mod

	# Elevated south camp/lookout ridge
	var lookout := 3.35 * exp(-(x * x / 460.0 + pow(z - 53.5, 2.0) / 250.0))
	var camp_flat := exp(-(x * x + pow(z - 51.5, 2.0)) / 38.0)

	# Natural multi-octave undulation (damped slightly on camp & flat central glade)
	var detail := _fbm_detail(x, z)
	var glade_damp := 1.0 - 0.35 * exp(-(x * x + z * z) / 280.0)
	var undulation := detail * (1.0 - 0.65 * camp_flat) * glade_damp

	# Winding tropical stream + wetland basin
	var sx := get_stream_center_x(z)
	var sw := get_stream_half_width(z)
	var stream_dist := absf(x - sx)
	var stream_profile := exp(-pow(stream_dist / sw, 2.2))
	var stream_envelope := exp(-pow((z - 2.0) / 56.0, 2.0))
	var stream_dip := -1.18 * stream_profile * stream_envelope

	# Gentle trail depression leading north from camp
	var trail_x := 2.4 * sin((z - 22.0) * 0.09)
	var trail_mask := exp(-pow((x - trail_x) / 2.2, 2.0)) * clampf((z - 14.0) / 10.0, 0.0, 1.0) * clampf((52.0 - z) / 8.0, 0.0, 1.0)
	var trail_dip := -0.14 * trail_mask

	return rim + lookout + undulation + stream_dip + trail_dip


static func get_surface_type(x: float, z: float) -> String:
	var h := get_height(x, z)
	var sx := get_stream_center_x(z)
	var sw := get_stream_half_width(z)
	if h <= WATER_LEVEL + 0.22 or absf(x - sx) < sw * 1.15:
		return "mud"
	var r := Vector2(x, z - 2.0).length()
	if r < 22.0:
		return "grass"
	return "forest"
