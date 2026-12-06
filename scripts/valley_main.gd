extends Node3D

@onready var _sun: DirectionalLight3D = $SunLight
@onready var _world_env: WorldEnvironment = $WorldEnvironment
@onready var _player: PlayerController = $Player
@onready var _hud: HUDController = $HUD
@onready var _ambience: AudioStreamPlayer = $ValleyAmbience
@onready var _wind_particles: GPUParticles3D = $WindMotes
@onready var _ecosystem: JungleEcosystem = $JungleEcosystem

@onready var _welcome_overlay: CanvasLayer = $WelcomeOverlay
@onready var _enter_btn: Button = $WelcomeOverlay/CenterBox/WelcomeCard/Col/EnterButton
@onready var _pause_overlay: CanvasLayer = $PauseOverlay
@onready var _resume_btn: Button = $PauseOverlay/CenterBox/PauseCard/Col/ResumeButton
@onready var _inv_btn: Button = $PauseOverlay/CenterBox/PauseCard/Col/OpenInventoryButton
@onready var _map_btn: Button = $PauseOverlay/CenterBox/PauseCard/Col/OpenMapButton
@onready var _story_btn: Button = $PauseOverlay/CenterBox/PauseCard/Col/OpenStoryButton
@onready var _journal_btn: Button = $PauseOverlay/CenterBox/PauseCard/Col/OpenJournalButton

var _audio_started: bool = false
var _rain_particles: GPUParticles3D
var _fireflies: GPUParticles3D
var _river_mist: GPUParticles3D
var _mist_std_mat: StandardMaterial3D
var _rain_audio: AudioStreamPlayer
var _wind_audio: AudioStreamPlayer
var _insects_audio: AudioStreamPlayer
var _campfire_audio: AudioStreamPlayer3D
var _camp_light: OmniLight3D
var _river_players: Array[AudioStreamPlayer3D] = []
var _bird_player: AudioStreamPlayer3D
var _bird_streams: Array[AudioStream] = []
var _bird_timer: float = 4.5
var _env_update_accum: float = 0.0


func _ready() -> void:
	JungleMaterials.ensure_initialized()
	JungleMaterials.apply_materials_recursive(self)

	_welcome_overlay.visible = true
	_pause_overlay.visible = false
	_welcome_overlay.layer = 25
	_pause_overlay.layer = 25
	_pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	_welcome_overlay.process_mode = Node.PROCESS_MODE_ALWAYS

	$WelcomeOverlay/CenterBox.theme = UITheme.get_theme()
	$PauseOverlay/CenterBox.theme = UITheme.get_theme()
	$WelcomeOverlay/CenterBox/WelcomeCard/Col/TitleLabel.add_theme_font_override("font", UITheme.get_bold_font())
	$WelcomeOverlay/CenterBox/WelcomeCard/Col/ChapterBanner.add_theme_font_override("font", UITheme.get_bold_font())
	$PauseOverlay/CenterBox/PauseCard/Col/PauseTitle.add_theme_font_override("font", UITheme.get_bold_font())

	_enter_btn.focus_mode = Control.FOCUS_NONE
	_resume_btn.focus_mode = Control.FOCUS_NONE
	_inv_btn.focus_mode = Control.FOCUS_NONE
	_map_btn.focus_mode = Control.FOCUS_NONE
	_story_btn.focus_mode = Control.FOCUS_NONE
	_journal_btn.focus_mode = Control.FOCUS_NONE

	_enter_btn.pressed.connect(_on_enter_valley)
	_resume_btn.pressed.connect(func(): GameState.set_paused(false))
	_inv_btn.pressed.connect(func(): GameState.set_inventory_open(true))
	_map_btn.pressed.connect(func(): GameState.set_map_open(true))
	_story_btn.pressed.connect(func(): GameState.set_story_open(true))
	_journal_btn.pressed.connect(func(): GameState.set_journal_open(true))

	_player.photo_captured_flash.connect(func(): _hud.trigger_shutter_flash())
	GameState.pause_toggled.connect(func(p: bool): _pause_overlay.visible = p)

	if _sun != null:
		_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		_sun.directional_shadow_max_distance = 90.0
		_sun.directional_shadow_fade_start = 0.82

	if _world_env != null and _world_env.environment != null:
		var env := _world_env.environment
		env.tonemap_mode = Environment.TONE_MAPPER_AGX
		env.tonemap_exposure = 1.08
		env.glow_enabled = false
		env.fog_enabled = true
		env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
		env.fog_aerial_perspective = 0.55
		env.fog_height = 0.25
		env.fog_height_density = 0.052
		env.fog_sun_scatter = 0.45

	if _ambience != null and _ambience.stream is AudioStreamOggVorbis:
		(_ambience.stream as AudioStreamOggVorbis).loop = true

	_setup_camp_light()
	_setup_atmosphere_particles()
	_setup_spatial_audio()
	_update_time_of_day_lighting()
	_start_ambience_deferred()


func _setup_camp_light() -> void:
	_camp_light = OmniLight3D.new()
	_camp_light.name = "CampfireLight"
	var ch := ValleyTerrainData.get_height(-2.2, 42.8)
	_camp_light.position = Vector3(-2.2, ch + 0.85, 42.8)
	_camp_light.light_color = Color(1.0, 0.64, 0.28)
	_camp_light.light_energy = 0.72
	_camp_light.omni_range = 8.5
	_camp_light.shadow_enabled = false
	add_child(_camp_light)


func _setup_atmosphere_particles() -> void:
	var r_mat := ParticleProcessMaterial.new()
	r_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	r_mat.emission_box_extents = Vector3(9.5, 1.5, 9.5)
	r_mat.direction = Vector3(0.08, -1.0, 0.06)
	r_mat.spread = 4.0
	r_mat.initial_velocity_min = 13.0
	r_mat.initial_velocity_max = 17.0
	r_mat.gravity = Vector3(0.0, -9.8, 0.0)

	var r_std := StandardMaterial3D.new()
	r_std.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	r_std.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	r_std.albedo_color = Color(0.84, 0.90, 0.96, 0.42)
	r_std.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y

	var r_mesh := QuadMesh.new()
	r_mesh.material = r_std
	r_mesh.size = Vector2(0.022, 0.72)

	_rain_particles = GPUParticles3D.new()
	_rain_particles.name = "RainParticles"
	_rain_particles.amount = 140
	_rain_particles.lifetime = 0.85
	_rain_particles.emitting = false
	_rain_particles.process_material = r_mat
	_rain_particles.draw_pass_1 = r_mesh
	add_child(_rain_particles)

	var m_mat := ParticleProcessMaterial.new()
	m_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m_mat.emission_box_extents = Vector3(14.0, 0.5, 28.0)
	m_mat.direction = Vector3(0.4, 0.05, 0.3)
	m_mat.spread = 25.0
	m_mat.initial_velocity_min = 0.25
	m_mat.initial_velocity_max = 0.65
	m_mat.gravity = Vector3.ZERO
	m_mat.scale_min = 0.85
	m_mat.scale_max = 1.85

	var rad_grad := Gradient.new()
	rad_grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	rad_grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var rad_tex := GradientTexture2D.new()
	rad_tex.gradient = rad_grad
	rad_tex.fill = GradientTexture2D.FILL_RADIAL
	rad_tex.fill_from = Vector2(0.5, 0.5)
	rad_tex.fill_to = Vector2(0.5, 0.0)
	rad_tex.width = 64
	rad_tex.height = 64

	_mist_std_mat = StandardMaterial3D.new()
	_mist_std_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mist_std_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mist_std_mat.albedo_texture = rad_tex
	_mist_std_mat.albedo_color = Color(0.84, 0.90, 0.88, 0.12)
	_mist_std_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED

	var m_mesh := QuadMesh.new()
	m_mesh.material = _mist_std_mat
	m_mesh.size = Vector2(7.0, 3.0)

	_river_mist = GPUParticles3D.new()
	_river_mist.name = "RiverMist"
	_river_mist.position = Vector3(16.0, 0.45, 2.0)
	_river_mist.amount = 20
	_river_mist.lifetime = 7.5
	_river_mist.process_material = m_mat
	_river_mist.draw_pass_1 = m_mesh
	add_child(_river_mist)

	var f_mat := ParticleProcessMaterial.new()
	f_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	f_mat.emission_box_extents = Vector3(24.0, 1.5, 24.0)
	f_mat.direction = Vector3(0.0, 0.2, 0.0)
	f_mat.spread = 180.0
	f_mat.initial_velocity_min = 0.15
	f_mat.initial_velocity_max = 0.45
	f_mat.gravity = Vector3.ZERO

	var f_std := StandardMaterial3D.new()
	f_std.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	f_std.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	f_std.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	f_std.albedo_texture = rad_tex
	f_std.albedo_color = Color(0.82, 1.0, 0.46, 0.95)
	f_std.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED

	var f_mesh := QuadMesh.new()
	f_mesh.material = f_std
	f_mesh.size = Vector2(0.11, 0.11)

	_fireflies = GPUParticles3D.new()
	_fireflies.name = "JungleFireflies"
	_fireflies.position = Vector3(12.0, 1.1, 2.0)
	_fireflies.amount = 24
	_fireflies.lifetime = 3.2
	_fireflies.emitting = false
	_fireflies.process_material = f_mat
	_fireflies.draw_pass_1 = f_mesh
	add_child(_fireflies)


func _setup_spatial_audio() -> void:
	var river_stream := load("res://assets/audio/river_stream.ogg")
	if river_stream is AudioStreamOggVorbis:
		(river_stream as AudioStreamOggVorbis).loop = true
	var river_pts := [Vector3(21.0, 0.0, -18.0), Vector3(21.5, 0.0, 2.0), Vector3(19.0, 0.0, 22.0)]
	for p in river_pts:
		var rp := AudioStreamPlayer3D.new()
		rp.stream = river_stream
		rp.position = Vector3(p.x, ValleyTerrainData.WATER_LEVEL + 0.2, p.z)
		rp.max_distance = 38.0
		rp.unit_size = 7.5
		rp.volume_db = -6.0
		add_child(rp)
		_river_players.append(rp)

	var camp_stream := load("res://assets/audio/campfire_crackle.ogg")
	if camp_stream is AudioStreamOggVorbis:
		(camp_stream as AudioStreamOggVorbis).loop = true
	_campfire_audio = AudioStreamPlayer3D.new()
	_campfire_audio.stream = camp_stream
	_campfire_audio.position = Vector3(-2.2, ValleyTerrainData.get_height(-2.2, 42.8) + 0.4, 42.8)
	_campfire_audio.max_distance = 16.0
	_campfire_audio.unit_size = 3.2
	_campfire_audio.volume_db = -7.0
	add_child(_campfire_audio)

	var rain_stream := load("res://assets/audio/rain_loop.ogg")
	if rain_stream is AudioStreamOggVorbis:
		(rain_stream as AudioStreamOggVorbis).loop = true
	_rain_audio = AudioStreamPlayer.new()
	_rain_audio.stream = rain_stream
	_rain_audio.volume_db = -52.0
	add_child(_rain_audio)

	var wind_stream := load("res://assets/audio/wind_loop.ogg")
	if wind_stream is AudioStreamOggVorbis:
		(wind_stream as AudioStreamOggVorbis).loop = true
	_wind_audio = AudioStreamPlayer.new()
	_wind_audio.stream = wind_stream
	_wind_audio.volume_db = -36.0
	add_child(_wind_audio)

	var insects_stream := load("res://assets/audio/night_insects.ogg")
	if insects_stream is AudioStreamOggVorbis:
		(insects_stream as AudioStreamOggVorbis).loop = true
	_insects_audio = AudioStreamPlayer.new()
	_insects_audio.stream = insects_stream
	_insects_audio.volume_db = -42.0
	add_child(_insects_audio)

	_bird_streams = [
		load("res://assets/audio/sfx/jungle_bird_1.wav"),
		load("res://assets/audio/sfx/jungle_bird_2.wav"),
	]
	_bird_player = AudioStreamPlayer3D.new()
	_bird_player.max_distance = 80.0
	_bird_player.unit_size = 14.0
	_bird_player.volume_db = -5.0
	add_child(_bird_player)


func _start_ambience_deferred() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_start_all_loops()


func _start_all_loops() -> void:
	if _ambience != null and _ambience.stream != null and not _ambience.playing:
		_ambience.play()
		_audio_started = true
	for rp in _river_players:
		if rp.stream != null and not rp.playing:
			rp.play()
	if _campfire_audio != null and _campfire_audio.stream != null and not _campfire_audio.playing:
		_campfire_audio.play()
	if _rain_audio != null and _rain_audio.stream != null and not _rain_audio.playing:
		_rain_audio.play()
	if _wind_audio != null and _wind_audio.stream != null and not _wind_audio.playing:
		_wind_audio.play()
	if _insects_audio != null and _insects_audio.stream != null and not _insects_audio.playing:
		_insects_audio.play()


func _input(event: InputEvent) -> void:
	if not _audio_started and (event is InputEventKey or event is InputEventMouseButton):
		_start_all_loops()

	if not GameState.has_entered_valley:
		if event.is_action_pressed("ui_accept"):
			_on_enter_valley()
			get_viewport().set_input_as_handled()
		return


func _on_enter_valley() -> void:
	_welcome_overlay.visible = false
	GameState.enter_valley()


func _process(delta: float) -> void:
	if _wind_particles != null and _player != null:
		_wind_particles.global_position = _player.global_position + Vector3(0, 1.5, 0)
	if _rain_particles != null and _player != null:
		_rain_particles.global_position = _player.global_position + Vector3(0, 8.5, 0)

	if _camp_light != null and _player != null:
		if _camp_light.global_position.distance_squared_to(_player.global_position) < 625.0:
			var flicker := 0.92 + 0.08 * sin(Time.get_ticks_msec() * 0.008) * cos(Time.get_ticks_msec() * 0.013)
			var night_boost := 1.45 if (GameState.time_of_day < 0.30 or GameState.time_of_day > 0.72) else 0.72
			_camp_light.light_energy = 0.75 * flicker * night_boost

	_env_update_accum += delta
	if _env_update_accum >= 0.20:
		_env_update_accum = 0.0
		_update_time_of_day_lighting()
		_update_atmosphere_and_audio()

	if GameState.has_entered_valley and not GameState.is_any_modal_open():
		_bird_timer -= delta
		if _bird_timer <= 0.0:
			_bird_timer = randf_range(7.0, 15.0)
			if GameState.time_of_day > 0.21 and GameState.time_of_day < 0.80 and GameState.rain_intensity < 0.55:
				if _bird_player != null and _bird_streams.size() > 0:
					var ang := randf() * TAU
					var dist := randf_range(16.0, 38.0)
					var bp := _player.global_position + Vector3(cos(ang) * dist, randf_range(6.0, 12.0), sin(ang) * dist)
					_bird_player.global_position = bp
					_bird_player.stream = _bird_streams[randi() % _bird_streams.size()]
					_bird_player.pitch_scale = randf_range(0.92, 1.12)
					_bird_player.play()


func _update_atmosphere_and_audio() -> void:
	var wind_norm := clampf((GameState.wind_speed_kts - 4.0) / 14.0, 0.0, 1.0)

	if _wind_particles != null:
		_wind_particles.amount_ratio = lerpf(0.35, 1.0, wind_norm) * (1.0 - GameState.rain_intensity * 0.65)
		var mat := _wind_particles.process_material as ParticleProcessMaterial
		if mat != null:
			mat.direction = Vector3(GameState.wind_dir.x, 0.08, GameState.wind_dir.z)
			mat.initial_velocity_min = lerpf(1.2, 3.8, wind_norm)
			mat.initial_velocity_max = lerpf(2.2, 5.6, wind_norm)

	if _rain_particles != null:
		_rain_particles.emitting = GameState.rain_intensity > 0.08
		_rain_particles.amount_ratio = clampf(GameState.rain_intensity, 0.05, 1.0)
		var rmat := _rain_particles.process_material as ParticleProcessMaterial
		if rmat != null:
			var slant := 0.28 * wind_norm
			rmat.direction = Vector3(GameState.wind_dir.x * slant, -1.0, GameState.wind_dir.z * slant).normalized()

	if _river_mist != null:
		var mist_amt := clampf(GameState.mist_intensity, 0.12, 1.0)
		_river_mist.amount_ratio = mist_amt
		var mm := _river_mist.process_material as ParticleProcessMaterial
		if mm != null:
			mm.direction = Vector3(GameState.wind_dir.x * 0.6, 0.04, GameState.wind_dir.z * 0.6)

	if _rain_audio != null:
		_rain_audio.volume_db = lerpf(-54.0, -6.5, clampf(GameState.rain_intensity, 0.0, 1.0))

	if _wind_audio != null:
		_wind_audio.volume_db = lerpf(-38.0, -10.5, wind_norm)

	var t := GameState.time_of_day
	var night_factor := 0.0
	if t < 0.22 or t >= 0.81:
		night_factor = 1.0
	elif t < 0.34:
		night_factor = lerpf(0.75, 0.12, (t - 0.22) / 0.12)
	elif t >= 0.68:
		night_factor = lerpf(0.10, 0.95, (t - 0.68) / 0.13)
	var insect_activity := night_factor * (1.0 - GameState.rain_intensity * 0.78)
	if _insects_audio != null:
		_insects_audio.volume_db = lerpf(-48.0, -12.0, clampf(insect_activity, 0.0, 1.0))

	if _ambience != null:
		var day_amb := lerpf(-8.0, -15.5, clampf(GameState.rain_intensity * 0.7 + night_factor * 0.5, 0.0, 1.0))
		_ambience.volume_db = day_amb


func _update_time_of_day_lighting() -> void:
	if _sun == null or _world_env == null or _world_env.environment == null:
		return

	var t := GameState.time_of_day
	var rain := GameState.rain_intensity
	var clouds := GameState.cloud_cover
	var mist := GameState.mist_intensity
	var sdata := GameState.get_season_data()
	var s_tint: Color = sdata.get("sun_tint", Color.WHITE)
	var foliage_tint: Color = sdata.get("foliage_tint", Color.WHITE)
	var fog_mult: float = float(sdata.get("fog_mult", 1.0))
	var env := _world_env.environment

	var is_night := t < 0.21 or t >= 0.80
	var day_u := clampf((t - 0.20) / 0.60, 0.0, 1.0)
	var elev := sin(day_u * PI) if not is_night else 0.0

	var sun_col: Color
	var sky_top: Color
	var sky_horizon: Color
	var fog_col: Color
	var fog_dens: float
	var ray_intensity := 0.0

	var weather_dim := clampf(clouds * 0.55 + rain * 0.45, 0.0, 1.0)

	if is_night:
		_sun.rotation_degrees = Vector3(-42.0, -25.0, 0.0)
		sun_col = Color(0.56, 0.68, 0.94) * s_tint
		_sun.light_energy = lerpf(0.36, 0.20, weather_dim)
		env.ambient_light_energy = lerpf(0.24, 0.17, weather_dim)
		sky_top = Color(0.03, 0.06, 0.14)
		sky_horizon = Color(0.10, 0.16, 0.26)
		fog_col = Color(0.10, 0.16, 0.24)
		fog_dens = (0.0045 + 0.0045 * mist + 0.0032 * rain) * fog_mult
		if _fireflies != null:
			_fireflies.emitting = rain < 0.45 and GameState.wind_speed_kts < 14.5
	else:
		var pitch_deg := lerpf(-13.0, -68.0, elev)
		var yaw_deg := lerpf(58.0, -68.0, day_u)
		_sun.rotation_degrees = Vector3(pitch_deg, yaw_deg, 0.0)

		var golden := 1.0 - clampf((elev - 0.14) * 1.45, 0.0, 1.0)
		sun_col = Color(1.0, 0.96, 0.88).lerp(Color(1.0, 0.72, 0.42), golden * 0.82) * s_tint
		sun_col = sun_col.lerp(Color(0.76, 0.82, 0.88), weather_dim * 0.72)

		var base_sun_e := lerpf(0.78, 1.14, elev)
		_sun.light_energy = base_sun_e * lerpf(1.0, 0.42, weather_dim)
		env.ambient_light_energy = lerpf(0.32, 0.46, elev) * lerpf(1.0, 0.82, weather_dim)

		sky_top = Color(0.14, 0.42, 0.74).lerp(Color(0.24, 0.39, 0.62), golden * 0.48) * s_tint
		sky_horizon = Color(0.68, 0.82, 0.86).lerp(Color(0.95, 0.74, 0.50), golden * 0.68) * s_tint
		sky_top = sky_top.lerp(Color(0.34, 0.40, 0.44), weather_dim * 0.75)
		sky_horizon = sky_horizon.lerp(Color(0.54, 0.60, 0.61), weather_dim * 0.76)

		fog_col = Color(0.62, 0.76, 0.74).lerp(Color(0.94, 0.78, 0.56), golden * 0.55) * s_tint
		fog_col = fog_col.lerp(Color(0.50, 0.56, 0.58), clampf(weather_dim * 0.70 + mist * 0.22, 0.0, 0.82))
		fog_dens = (lerpf(0.0038, 0.0028, elev) + 0.0046 * mist + 0.0030 * rain) * fog_mult

		ray_intensity = clampf((1.0 - weather_dim * 1.1) * lerpf(0.16, 0.09, elev) * (0.35 + 0.65 * golden + 0.45 * elev), 0.0, 0.18)
		if _fireflies != null:
			_fireflies.emitting = golden > 0.65 and t > 0.65 and rain < 0.45

	if _mist_std_mat != null:
		var mist_alpha := lerpf(0.05, 0.19, clampf(mist, 0.0, 1.0))
		_mist_std_mat.albedo_color = Color(fog_col.r, fog_col.g, fog_col.b, mist_alpha)

	_sun.light_color = sun_col
	env.fog_light_color = fog_col
	env.fog_density = clampf(fog_dens, 0.0026, 0.017)

	if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
		var sky := env.sky.sky_material as ProceduralSkyMaterial
		sky.sky_top_color = sky_top
		sky.sky_horizon_color = sky_horizon
		sky.ground_horizon_color = fog_col * 0.75
		sky.sun_angle_max = lerpf(16.0, 34.0, weather_dim)

	var sky_reflect := sky_horizon.lerp(Color(0.18, 0.30, 0.24), 0.35)
	JungleMaterials.update_environment_uniforms(
		GameState.wetness,
		rain,
		GameState.wind_dir,
		sky_reflect,
		sun_col,
		ray_intensity,
		GameState.wind_strength_mult,
		foliage_tint
	)
	if _ecosystem != null:
		_ecosystem.update_sun_shaft_angles(_sun.rotation_degrees)


func _exit_tree() -> void:
	JungleMaterials.cleanup()
