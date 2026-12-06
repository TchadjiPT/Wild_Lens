extends Node

signal game_started
signal journal_toggled(is_open: bool)
signal map_toggled(is_open: bool)
signal story_toggled(is_open: bool)
signal inventory_toggled(is_open: bool)
signal npc_toggled(is_open: bool, npc_id: String)
signal pause_toggled(is_paused: bool)
signal photo_graded(result: Dictionary)
signal journal_updated
signal inventory_updated
signal context_hint_changed(text: String)
signal chapter_progress_updated
signal chapter_completed(chapter_id: int)
signal upgrade_unlocked(upgrade_id: String)
signal nearby_interactable_changed(prompt: String)

const SAVE_KEY := "wild_lens_valley_v1"

enum Season {
	DRY,
	MONSOON,
	POST_MONSOON,
	WINTER,
}

enum WeatherState {
	CLEAR,
	MIST,
	OVERCAST,
	LIGHT_RAIN,
	HEAVY_RAIN,
}

# Gameplay flow flags
var has_entered_valley: bool = false
var is_journal_open: bool = false
var is_map_open: bool = false
var is_story_open: bool = false
var is_inventory_open: bool = false
var is_npc_open: bool = false
var active_npc_id: String = ""
var is_chapter_celebration_open: bool = false
var last_completed_chapter_id: int = 1
var is_paused: bool = false
var is_tracker_visible: bool = true
var is_aiming: bool = false
var is_third_person: bool = false

# Chapter & Extended 5-Chapter Storyline Progression
var current_chapter_id: int = 1
var ch1_opened_map: bool = false
var ch1_reached_clearing: bool = false
var ch1_obj_orient: bool = false
var ch1_obj_grazing: bool = false
var ch1_obj_drinking: bool = false
var ch1_completed: bool = false
var ch1_celebration_shown: bool = false
var has_telephoto_200mm: bool = false

var ch_flags: Dictionary = {
	"ch1_maya_submitted": false,
	"ch2_bridge_crossed": false,
	"ch2_drinking_shot": false,
	"ch2_tariq_traded": false,
	"ch2_completed": false,
	"ch3_bamboo_found": false,
	"ch3_peafowl_shot": false,
	"ch3_maya_submitted": false,
	"ch3_completed": false,
	"ch4_banyan_found": false,
	"ch4_sambar_shot": false,
	"ch4_grade_a_shot": false,
	"ch4_completed": false,
	"ch5_lookout_found": false,
	"ch5_leopard_shot": false,
	"ch5_maya_final": false,
	"ch5_completed": false,
}

var chapters: Array[Dictionary] = []

# Economy, Gear & Inventory
var research_credits: int = 60
var reputation: int = 0
var equipped_lens_id: String = "lens_110mm"
var gear_owned: Dictionary = {
	"lens_110mm": true,
	"lens_200mm": false,
	"lens_300mm": false,
	"scent_poncho": false,
	"parabolic_mic": false,
	"carbon_monopod": false,
}
var supplies: Dictionary = {
	"trail_ration": 2,
	"scent_spray": 1,
}
var scent_mask_timer: float = 0.0
var _stamina_restore_pending: bool = false

# Captured Photo Roll for Trading & Archive
var captured_photos: Array[Dictionary] = []
var _next_photo_id: int = 1

# Landmarks & Tracker Intel
var discovered_landmarks: Dictionary = {
	"meadow_clearing": false,
	"wooden_bridge": false,
	"bamboo_grove": false,
	"banyan_sanctuary": false,
	"lookout_ridge": false,
}
var kavi_intel_zone: String = ""
var kavi_intel_note: String = ""

# Nearby & Aimed Interactive Prompt
var _nearby_interactables: Array[Node] = []
var aimed_interactable: Node = null
var is_aiming_at_interactable: bool = false
var _current_interact_prompt: String = ""
var _landmark_check_accum: float = 0.0

# Wind, Time of Day, Seasons & Randomized Weather
var base_wind_angle: float = 0.75
var wind_dir: Vector3 = Vector3(0.73, 0.0, 0.68).normalized()
var wind_speed_kts: float = 7.5
var wind_strength_mult: float = 1.0
var _wind_clock: float = 0.0
var _gust_phase: float = 0.0
var _target_wind_angle: float = 0.75

# 0.0 = midnight, 0.25 = dawn, 0.50 = noon, 0.75 = dusk
var time_of_day: float = 0.268
var day_length_seconds: float = 260.0
var day_count: int = 1
var current_season: Season = Season.POST_MONSOON
var days_per_season: int = 1

# Dynamic randomized weather
var current_weather: WeatherState = WeatherState.MIST
var target_rain_intensity: float = 0.0
var rain_intensity: float = 0.0
var target_cloud_cover: float = 0.25
var cloud_cover: float = 0.25
var target_mist_intensity: float = 0.55
var mist_intensity: float = 0.55
var wetness: float = 0.16
var _weather_auto_timer: float = 45.0
var _rng := RandomNumberGenerator.new()

# Telemetry for HUD
var player_stamina: float = 100.0
var player_exhausted: bool = false
var player_crouched: bool = false
var player_in_grass: bool = false
var player_noise: float = 0.0
var player_visibility: float = 1.0
var player_yaw: float = 0.0
var player_pos: Vector3 = Vector3(0.0, 2.6, 45.8)
var meadow_center: Vector3 = Vector3(2.0, 0.0, 2.0)

# Camera telemetry
var camera_zoom_mm: float = 70.0
var camera_focus: float = 0.75
var camera_subject_detected: bool = false
var camera_subject_state_label: String = ""

# Journal & Photography progress
var journal_behaviors: Dictionary = {}
var submitted_behaviors: Dictionary = {}
var personal_notes: String = "Dawn mist drifting off the jungle river. Base camp crew—Dr. Maya Lin, Tariq, and Kavi—are ready by the tents. Follow the stone markers north toward the meadow and watch the wind."
var total_photos_taken: int = 0
var best_overall_score: int = 0

var _unsub_auto_save: Callable


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_init_chapters()
	_reset_journal_defaults()
	_load_saved_progress()
	_start_auto_save()
	_apply_weather_targets(current_weather)
	mist_intensity = target_mist_intensity
	cloud_cover = target_cloud_cover
	rain_intensity = target_rain_intensity


func _input(event: InputEvent) -> void:
	if not has_entered_valley:
		return
	var focus_owner := get_viewport().gui_get_focus_owner()
	if focus_owner is TextEdit or focus_owner is LineEdit:
		if event.is_action_pressed("pause_menu"):
			focus_owner.release_focus()
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_journal"):
		set_journal_open(not is_journal_open)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_map"):
		set_map_open(not is_map_open)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_story"):
		set_story_open(not is_story_open)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_inventory"):
		set_inventory_open(not is_inventory_open)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") and not is_any_modal_open() and not is_aiming:
		_trigger_nearest_interactable()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_tracker") and not is_any_modal_open():
		toggle_tracker()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause_menu"):
		if is_journal_open:
			set_journal_open(false)
		elif is_map_open:
			set_map_open(false)
		elif is_story_open:
			set_story_open(false)
		elif is_inventory_open:
			set_inventory_open(false)
		elif is_npc_open:
			set_npc_open(false)
		elif is_chapter_celebration_open:
			set_chapter_celebration_open(false)
		else:
			set_paused(not is_paused)
		get_viewport().set_input_as_handled()


func _init_chapters() -> void:
	chapters = [
		{
			"id": 1,
			"title": "Chapter 1: First Light in the Meadow",
			"region": "Base Camp & Sunlit Meadow",
			"species": "Jungle Axis Deer (Axis vallis)",
			"status": "active",
			"reward": "200mm Telephoto Lens · +150 Cr",
			"summary": "Orient with your hand-drawn map [M] along the southern trail into the Sunlit Meadow. Photograph an Axis Deer grazing peacefully, then report back to Dr. Maya Lin at Base Camp.",
			"new_aspects": "Stealth in tall grass · Wind-scent direction · Journal data turn-in",
		},
		{
			"id": 2,
			"title": "Chapter 2: Currents of the Wetland",
			"region": "Wooden Footbridge & Eastern Riverbank",
			"species": "Axis Deer (Riverbank Drinking)",
			"status": "locked",
			"reward": "Scent-Mask Poncho · +200 Cr",
			"summary": "Explore the Wooden Footbridge spanning the jungle stream, wait quietly along the banks to photograph a deer drinking undisturbed, and trade a field photo with Tariq at Camp.",
			"new_aspects": "Riverbank patience · Photo trading economy · Wetland stealth",
		},
		{
			"id": 3,
			"title": "Chapter 3: Shadows of the Bamboo Grove",
			"region": "Misty Bamboo Highlands (North-West)",
			"species": "Crested Jungle Peafowl (Pavo vallis)",
			"status": "locked",
			"reward": "Parabolic Acoustic Mic · +250 Cr",
			"summary": "Consult tracker Kavi for sighting intel, follow the stone cairns north-west into the Bamboo Grove, photograph the iridescent Jungle Peafowl, and submit your findings to Maya.",
			"new_aspects": "Bamboo corridor framing · Tracker intel · Avian calls",
		},
		{
			"id": 4,
			"title": "Chapter 4: Beneath the Ancient Banyan",
			"region": "Deep Northern Forest & Banyan Sanctuary",
			"species": "Great Sambar Stag (Rusa unicolor)",
			"status": "locked",
			"reward": "300mm Prime Telephoto · +350 Cr",
			"summary": "Venture past the northern canopy to the Ancient Banyan Sanctuary. Document the solitary Great Sambar Stag and capture at least one Grade A or S (74+) plate.",
			"new_aspects": "Canopy depth · High-grade composition · Long-lens stillness",
		},
		{
			"id": 5,
			"title": "Chapter 5: Watchers on Lookout Ridge",
			"region": "Cliffside Lookout Tower (North-East Ridge)",
			"species": "The Ghost Leopard (Melanistic Panther)",
			"status": "locked",
			"reward": "Master Naturalist Credential · +500 Cr",
			"summary": "Climb the timber Lookout Tower overlooking the eastern ridge, photograph the elusive Ghost Leopard patrolling the high rocks, and deliver the complete Valley Dossier to Dr. Maya Lin.",
			"new_aspects": "Elevated vantage · Apex predator patience · Full valley archive",
		},
	]


func _reset_journal_defaults() -> void:
	journal_behaviors = {
		"grazing": {
			"title": "Axis Deer · Grazing Peacefully",
			"hint": "Approach crouched in tall grass, stay downwind, and shoot while the meadow herd feeds calmly.",
			"unlocked": false,
			"best_score": 0,
			"best_rank": "-",
			"count": 0,
			"texture": null,
		},
		"drinking": {
			"title": "Axis Deer · Drinking at Riverbank",
			"hint": "Wait quietly near the eastern riverbank boulders or wooden bridge as deer wade to drink.",
			"unlocked": false,
			"best_score": 0,
			"best_rank": "-",
			"count": 0,
			"texture": null,
		},
		"alert": {
			"title": "Axis Deer · Alert & Scanning",
			"hint": "Captured when a deer raises its head, perks its ears, and locks onto a distant sound or scent.",
			"unlocked": false,
			"best_score": 0,
			"best_rank": "-",
			"count": 0,
			"texture": null,
		},
		"fleeing": {
			"title": "Axis Deer · Bounding in Flight",
			"hint": "Triggered when the herd spooks and bounds into the canopy (ethics penalty applies).",
			"unlocked": false,
			"best_score": 0,
			"best_rank": "-",
			"count": 0,
			"texture": null,
		},
		"peafowl": {
			"title": "Crested Jungle Peafowl",
			"hint": "Forages among the swaying North-West Bamboo Grove; listen for its resonant morning call.",
			"unlocked": false,
			"best_score": 0,
			"best_rank": "-",
			"count": 0,
			"texture": null,
		},
		"sambar": {
			"title": "Great Sambar Stag",
			"hint": "Solitary dark-antlered stag resting near the Ancient Banyan Sanctuary in the northern forest.",
			"unlocked": false,
			"best_score": 0,
			"best_rank": "-",
			"count": 0,
			"texture": null,
		},
		"leopard": {
			"title": "Ghost Leopard (Panther)",
			"hint": "Melanistic apex feline patrolling near the North-East Lookout Ridge. Stay hidden and shoot from range.",
			"unlocked": false,
			"best_score": 0,
			"best_rank": "-",
			"count": 0,
			"texture": null,
		},
	}


func _process(delta: float) -> void:
	if is_any_modal_open() or not has_entered_valley:
		return

	if scent_mask_timer > 0.0:
		scent_mask_timer = maxf(0.0, scent_mask_timer - delta)

	var sdata := get_season_data()

	# Smoothly shifting wind direction + seasonal strength & gusts
	_wind_clock += delta
	_gust_phase += delta * (0.42 + 0.28 * float(sdata["wind_mult"]))
	base_wind_angle = lerp_angle(base_wind_angle, _target_wind_angle, delta * 0.08)
	var drift := 0.16 * sin(_wind_clock * 0.11) + 0.07 * cos(_wind_clock * 0.27)
	var ang := base_wind_angle + drift
	wind_dir = Vector3(cos(ang), 0.0, sin(ang)).normalized()

	var gust := 0.5 + 0.5 * sin(_gust_phase) * cos(_gust_phase * 0.43 + 0.8)
	var weather_wind_boost := 1.0 + rain_intensity * 0.52 + cloud_cover * 0.16
	var target_kts := float(sdata["wind_base_kts"]) * weather_wind_boost * lerpf(0.75, 1.38, gust)
	wind_speed_kts = lerpf(wind_speed_kts, target_kts, delta * 0.9)
	wind_strength_mult = clampf((wind_speed_kts / 7.5), 0.65, 2.35)

	# Continuous automatic Time of Day progression + Day/Season wrap
	var next_tod := time_of_day + delta / day_length_seconds
	if next_tod >= 1.0:
		time_of_day = fmod(next_tod, 1.0)
		_advance_day()
	else:
		time_of_day = next_tod

	# Natural randomized weather transitions weighted by season & time of day
	_weather_auto_timer -= delta
	if _weather_auto_timer <= 0.0:
		_roll_next_weather(false)

	rain_intensity = lerpf(rain_intensity, target_rain_intensity, delta * 0.35)
	cloud_cover = lerpf(cloud_cover, target_cloud_cover, delta * 0.28)
	mist_intensity = lerpf(mist_intensity, target_mist_intensity, delta * 0.25)

	if rain_intensity > 0.12:
		wetness = minf(0.98, wetness + delta * (0.045 + 0.055 * rain_intensity))
	elif mist_intensity > 0.65 and (time_of_day < 0.36 or time_of_day > 0.74):
		wetness = lerpf(wetness, 0.30, delta * 0.04)
	else:
		var sun_dry_boost := 1.45 if (time_of_day > 0.38 and time_of_day < 0.65 and cloud_cover < 0.5) else 0.75
		wetness = maxf(0.06, wetness - delta * float(sdata["dry_rate"]) * sun_dry_boost)

	# Automatic landmark & spatial objective detection (throttled to 4Hz)
	_landmark_check_accum += delta
	if _landmark_check_accum >= 0.25:
		_landmark_check_accum = 0.0
		_check_spatial_landmarks()
		_refresh_nearest_interactable_prompt()


func _check_spatial_landmarks() -> void:
	# 1. Meadow Clearing
	if not ch1_reached_clearing or not bool(discovered_landmarks.get("meadow_clearing", false)):
		var dist_clearing := Vector2(player_pos.x - 2.0, player_pos.z - 2.0).length()
		if dist_clearing <= 24.0 or player_pos.z <= 19.0:
			ch1_reached_clearing = true
			discover_landmark("meadow_clearing", "Meadow Clearing", false)
			_evaluate_orient_objective()

	# 2. Wooden Footbridge (approx 22.2, 6.0)
	if Vector2(player_pos.x - 22.2, player_pos.z - 6.0).length() <= 10.5:
		if not bool(discovered_landmarks.get("wooden_bridge", false)):
			discover_landmark("wooden_bridge", "Eastern River Footbridge", true)
		if not bool(ch_flags.get("ch2_bridge_crossed", false)):
			ch_flags["ch2_bridge_crossed"] = true
			_evaluate_all_chapters()

	# 3. Bamboo Grove (approx -28.0, -14.0)
	if Vector2(player_pos.x + 28.0, player_pos.z + 14.0).length() <= 16.0:
		if not bool(discovered_landmarks.get("bamboo_grove", false)):
			discover_landmark("bamboo_grove", "Misty Bamboo Grove", true)
		if not bool(ch_flags.get("ch3_bamboo_found", false)):
			ch_flags["ch3_bamboo_found"] = true
			_evaluate_all_chapters()

	# 4. Ancient Banyan Sanctuary (approx -4.0, -34.0)
	if Vector2(player_pos.x + 4.0, player_pos.z + 34.0).length() <= 14.0:
		if not bool(discovered_landmarks.get("banyan_sanctuary", false)):
			discover_landmark("banyan_sanctuary", "Ancient Banyan Sanctuary", true)
		if not bool(ch_flags.get("ch4_banyan_found", false)):
			ch_flags["ch4_banyan_found"] = true
			_evaluate_all_chapters()

	# 5. Lookout Ridge Tower (approx 38.0, -26.0)
	if Vector2(player_pos.x - 38.0, player_pos.z + 26.0).length() <= 11.0:
		if not bool(discovered_landmarks.get("lookout_ridge", false)):
			discover_landmark("lookout_ridge", "Lookout Ridge Tower", true)
		if not bool(ch_flags.get("ch5_lookout_found", false)):
			ch_flags["ch5_lookout_found"] = true
			_evaluate_all_chapters()


func discover_landmark(key: String, label: String, announce: bool = true) -> void:
	if bool(discovered_landmarks.get(key, false)):
		return
	discovered_landmarks[key] = true
	reputation += 10
	if announce:
		context_hint_changed.emit("Landmark Discovered: %s (+10 Rep)" % label)
		AudioManager.trigger_music_swell(6.5)
	chapter_progress_updated.emit()
	inventory_updated.emit()
	_save_progress_now()


func _evaluate_orient_objective() -> void:
	var was_orient := ch1_obj_orient
	ch1_obj_orient = ch1_opened_map and ch1_reached_clearing
	if ch1_obj_orient and not was_orient:
		context_hint_changed.emit("Objective Complete: Oriented at the Meadow Clearing!")
		AudioManager.play_quest_complete()
		chapter_progress_updated.emit()
		_evaluate_all_chapters()
		_save_progress_now()
	else:
		chapter_progress_updated.emit()


func _evaluate_all_chapters() -> void:
	# Chapter 1: Orient + Grazing + Maya Submit (or if Grazing & Drinking both done, auto-complete Ch1 smoothly too, or require Maya submit)
	if not ch1_completed:
		if ch1_obj_orient and ch1_obj_grazing and bool(ch_flags.get("ch1_maya_submitted", false)):
			_complete_chapter(1)

	# Chapter 2: Bridge + Drinking + Tariq Trade
	if ch1_completed and not bool(ch_flags.get("ch2_completed", false)):
		if bool(ch_flags.get("ch2_bridge_crossed", false)) and bool(ch_flags.get("ch2_drinking_shot", false)) and bool(ch_flags.get("ch2_tariq_traded", false)):
			ch_flags["ch2_completed"] = true
			_complete_chapter(2)

	# Chapter 3: Bamboo Grove + Peafowl Shot + Maya Submit
	if bool(ch_flags.get("ch2_completed", false)) and not bool(ch_flags.get("ch3_completed", false)):
		if bool(ch_flags.get("ch3_bamboo_found", false)) and bool(ch_flags.get("ch3_peafowl_shot", false)) and bool(ch_flags.get("ch3_maya_submitted", false)):
			ch_flags["ch3_completed"] = true
			_complete_chapter(3)

	# Chapter 4: Banyan + Sambar Shot + Grade A/S
	if bool(ch_flags.get("ch3_completed", false)) and not bool(ch_flags.get("ch4_completed", false)):
		if bool(ch_flags.get("ch4_banyan_found", false)) and bool(ch_flags.get("ch4_sambar_shot", false)) and bool(ch_flags.get("ch4_grade_a_shot", false)):
			ch_flags["ch4_completed"] = true
			_complete_chapter(4)

	# Chapter 5: Lookout + Ghost Leopard + Final Maya Dossier
	if bool(ch_flags.get("ch4_completed", false)) and not bool(ch_flags.get("ch5_completed", false)):
		if bool(ch_flags.get("ch5_lookout_found", false)) and bool(ch_flags.get("ch5_leopard_shot", false)) and bool(ch_flags.get("ch5_maya_final", false)):
			ch_flags["ch5_completed"] = true
			_complete_chapter(5)

	_sync_chapter_statuses()
	chapter_progress_updated.emit()


func _complete_chapter(cid: int) -> void:
	match cid:
		1:
			ch1_completed = true
			has_telephoto_200mm = true
			gear_owned["lens_200mm"] = true
			if equipped_lens_id == "lens_110mm":
				equipped_lens_id = "lens_200mm"
			research_credits += 150
			reputation += 25
			current_chapter_id = 2
			upgrade_unlocked.emit("telephoto_200mm")
		2:
			gear_owned["scent_poncho"] = true
			research_credits += 200
			reputation += 35
			current_chapter_id = 3
			upgrade_unlocked.emit("scent_poncho")
		3:
			gear_owned["parabolic_mic"] = true
			research_credits += 250
			reputation += 45
			current_chapter_id = 4
			upgrade_unlocked.emit("parabolic_mic")
		4:
			gear_owned["lens_300mm"] = true
			equipped_lens_id = "lens_300mm"
			has_telephoto_200mm = true
			research_credits += 350
			reputation += 60
			current_chapter_id = 5
			upgrade_unlocked.emit("lens_300mm")
		5:
			research_credits += 500
			reputation += 100
			upgrade_unlocked.emit("master_naturalist")

	last_completed_chapter_id = cid
	AudioManager.play_quest_complete()
	inventory_updated.emit()
	_save_progress_now()
	_emit_chapter_complete_deferred(cid)


func _emit_chapter_complete_deferred(cid: int) -> void:
	await get_tree().create_timer(0.85).timeout
	if not is_inside_tree():
		return
	last_completed_chapter_id = cid
	set_chapter_celebration_open(true)
	chapter_completed.emit(cid)


func _sync_chapter_statuses() -> void:
	if chapters.size() < 5:
		return
	var done := [
		ch1_completed,
		bool(ch_flags.get("ch2_completed", false)),
		bool(ch_flags.get("ch3_completed", false)),
		bool(ch_flags.get("ch4_completed", false)),
		bool(ch_flags.get("ch5_completed", false)),
	]
	current_chapter_id = 5
	for i in range(5):
		if not done[i]:
			current_chapter_id = i + 1
			break

	for i in range(5):
		if done[i]:
			chapters[i]["status"] = "completed"
		elif i == 0 or done[i - 1]:
			chapters[i]["status"] = "active"
		else:
			chapters[i]["status"] = "locked"


func get_current_dispatch() -> Dictionary:
	if bool(ch_flags.get("ch5_completed", false)):
		return {
			"speaker": "Dr. Maya Lin · Lead Ecologist",
			"headline": "Valley Survey Complete!",
			"message": "Every ecological tier from Meadow to Lookout Ridge is documented! Explore freely, trade photos with Tariq, or refine your Field Journal.",
		}
	match current_chapter_id:
		1:
			if not ch1_obj_orient:
				return {
					"speaker": "Dr. Maya Lin · Lead Ecologist",
					"headline": "Into the Meadow",
					"message": "Open your Hand-Drawn Map [M] and follow the stepping stones north into the Sunlit Meadow.",
				}
			elif not ch1_obj_grazing:
				return {
					"speaker": "Dr. Maya Lin · Lead Ecologist",
					"headline": "Photograph Grazing",
					"message": "Crouch [C] in tall grass, watch the wind arrow, aim [RMB/F], focus [Q], and capture an Axis Deer grazing.",
				}
			else:
				return {
					"speaker": "Dr. Maya Lin · Lead Ecologist",
					"headline": "Report to Base Camp",
					"message": "Great grazing shot! Return south to Base Camp and press [G] near Dr. Maya Lin to submit your journal data.",
				}
		2:
			if not bool(ch_flags.get("ch2_bridge_crossed", false)):
				return {
					"speaker": "Dr. Maya Lin · Lead Ecologist",
					"headline": "Eastern River Crossing",
					"message": "Head east across the Meadow to find and cross the Wooden Footbridge over the jungle stream.",
				}
			elif not bool(ch_flags.get("ch2_drinking_shot", false)):
				return {
					"speaker": "Dr. Maya Lin · Lead Ecologist",
					"headline": "Riverbank Patience",
					"message": "Wait calmly along the eastern riverbank as Axis Deer wade down to drink, and photograph one undisturbed.",
				}
			else:
				return {
					"speaker": "Tariq · Wildlife Photographer",
					"headline": "Trade Field Photos",
					"message": "Visit Tariq at Base Camp [G] to trade at least one field photograph for Research Credits and gear!",
				}
		3:
			if not bool(ch_flags.get("ch3_bamboo_found", false)):
				return {
					"speaker": "Kavi · Valley Tracker",
					"headline": "Search the Bamboo Grove",
					"message": "Head north-west along the stone cairns to the Bamboo Grove. Ask Kavi at Camp [G] anytime for exact bearings!",
				}
			elif not bool(ch_flags.get("ch3_peafowl_shot", false)):
				return {
					"speaker": "Kavi · Valley Tracker",
					"headline": "Crested Jungle Peafowl",
					"message": "Listen for the peafowl's resonant call inside the Bamboo Grove and capture a clear telephoto frame.",
				}
			else:
				return {
					"speaker": "Dr. Maya Lin · Lead Ecologist",
					"headline": "Submit Grove Findings",
					"message": "Return to Dr. Maya Lin at Base Camp [G] to log your Bamboo Grove Peafowl findings.",
				}
		4:
			if not bool(ch_flags.get("ch4_banyan_found", false)):
				return {
					"speaker": "Dr. Maya Lin · Lead Ecologist",
					"headline": "Ancient Banyan Sanctuary",
					"message": "Venture north past the meadow into the deep forest to locate the sprawling Ancient Banyan Sanctuary.",
				}
			elif not bool(ch_flags.get("ch4_sambar_shot", false)) or not bool(ch_flags.get("ch4_grade_a_shot", false)):
				return {
					"speaker": "Dr. Maya Lin · Lead Ecologist",
					"headline": "The Great Sambar Stag",
					"message": "Photograph the solitary Sambar Stag beneath the Banyan and achieve a Grade A or S (74+ pts) wildlife shot!",
				}
		5:
			if not bool(ch_flags.get("ch5_lookout_found", false)):
				return {
					"speaker": "Dr. Maya Lin · Lead Ecologist",
					"headline": "Climb Lookout Ridge",
					"message": "Follow the north-east ridge path to the timber Lookout Tower overlooking the valley.",
				}
			elif not bool(ch_flags.get("ch5_leopard_shot", false)):
				return {
					"speaker": "Kavi · Valley Tracker",
					"headline": "The Ghost Leopard",
					"message": "Stay hidden and scan the misty north-east ridge boulders for the melanistic Ghost Leopard!",
				}
			else:
				return {
					"speaker": "Dr. Maya Lin · Lead Ecologist",
					"headline": "Final Valley Dossier",
					"message": "Incredible! Bring your Ghost Leopard plate back to Dr. Maya Lin [G] at Base Camp to complete the expedition!",
				}
	return {
		"speaker": "Dr. Maya Lin · Lead Ecologist",
		"headline": "Field Survey Active",
		"message": "Explore the valley, document wildlife in your Journal [J], and check Inventory [E].",
	}


func get_chapter_objectives_list(cid: int) -> Array[Dictionary]:
	match cid:
		1:
			return [
				{"text": "Orient: Open Map [M] & reach Sunlit Meadow", "done": ch1_obj_orient},
				{"text": "Photograph Axis Deer Grazing Peacefully", "done": ch1_obj_grazing},
				{"text": "Submit Meadow Data to Dr. Maya Lin [G]", "done": bool(ch_flags.get("ch1_maya_submitted", false))},
			]
		2:
			return [
				{"text": "Cross the Wooden Footbridge (East River)", "done": bool(ch_flags.get("ch2_bridge_crossed", false))},
				{"text": "Photograph Axis Deer Drinking Undisturbed", "done": bool(ch_flags.get("ch2_drinking_shot", false))},
				{"text": "Trade a Photo with Tariq at Camp [G]", "done": bool(ch_flags.get("ch2_tariq_traded", false))},
			]
		3:
			return [
				{"text": "Reach the Bamboo Grove (North-West)", "done": bool(ch_flags.get("ch3_bamboo_found", false))},
				{"text": "Photograph a Crested Jungle Peafowl", "done": bool(ch_flags.get("ch3_peafowl_shot", false))},
				{"text": "Submit Grove Data to Dr. Maya Lin [G]", "done": bool(ch_flags.get("ch3_maya_submitted", false))},
			]
		4:
			return [
				{"text": "Discover the Ancient Banyan Sanctuary (North)", "done": bool(ch_flags.get("ch4_banyan_found", false))},
				{"text": "Photograph the Great Sambar Stag", "done": bool(ch_flags.get("ch4_sambar_shot", false))},
				{"text": "Earn a Grade A or S Wildlife Photo (74+ pts)", "done": bool(ch_flags.get("ch4_grade_a_shot", false))},
			]
		5:
			return [
				{"text": "Climb the Lookout Ridge Tower (North-East)", "done": bool(ch_flags.get("ch5_lookout_found", false))},
				{"text": "Photograph the Ghost Leopard", "done": bool(ch_flags.get("ch5_leopard_shot", false))},
				{"text": "Deliver Final Dossier to Dr. Maya Lin [G]", "done": bool(ch_flags.get("ch5_maya_final", false))},
			]
	return []


func get_max_zoom_mm() -> float:
	if equipped_lens_id == "lens_300mm":
		return 300.0
	if equipped_lens_id == "lens_200mm" or has_telephoto_200mm:
		return 200.0
	return 110.0


func get_reputation_title() -> String:
	if reputation >= 250:
		return "Master Naturalist"
	elif reputation >= 150:
		return "Senior Ecologist"
	elif reputation >= 80:
		return "Wildlife Chronicler"
	elif reputation >= 30:
		return "Valley Scout"
	return "Field Intern"


func get_player_bearing_degrees() -> int:
	var deg := int(round(rad_to_deg(-player_yaw))) % 360
	if deg < 0:
		deg += 360
	return deg


func get_player_cardinal() -> String:
	var deg := float(get_player_bearing_degrees())
	var dirs := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	return dirs[int(round(deg / 45.0)) % 8]


func is_any_modal_open() -> bool:
	return is_journal_open or is_paused or is_map_open or is_story_open or is_inventory_open or is_npc_open or is_chapter_celebration_open


func _apply_modal_state() -> void:
	var modal := is_any_modal_open()
	get_tree().paused = modal
	if not has_entered_valley:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if modal else Input.MOUSE_MODE_CAPTURED


func _close_other_modals(except_name: String) -> void:
	if except_name != "journal" and is_journal_open:
		is_journal_open = false
		journal_toggled.emit(false)
	if except_name != "map" and is_map_open:
		is_map_open = false
		map_toggled.emit(false)
	if except_name != "story" and is_story_open:
		is_story_open = false
		story_toggled.emit(false)
	if except_name != "inventory" and is_inventory_open:
		is_inventory_open = false
		inventory_toggled.emit(false)
	if except_name != "npc" and is_npc_open:
		is_npc_open = false
		npc_toggled.emit(false, "")
	if except_name != "pause" and is_paused:
		is_paused = false
		pause_toggled.emit(false)
	if except_name != "celebration" and is_chapter_celebration_open:
		is_chapter_celebration_open = false


func _advance_day() -> void:
	day_count += 1
	if (day_count - 1) % days_per_season == 0:
		var next_idx := (int(current_season) + 1) % 4
		current_season = next_idx as Season
		_target_wind_angle = _rng.randf_range(0.25, 1.35)
		context_hint_changed.emit("Day %d · %s Begins — %s" % [day_count, get_season_label(), str(get_season_data()["desc"])])
		_roll_next_weather(false)


func _roll_next_weather(prefer_iconic: bool) -> void:
	var sdata := get_season_data()
	var weights: Dictionary = (sdata["weather_weights"] as Dictionary).duplicate()

	if time_of_day < 0.34 or time_of_day > 0.76:
		weights[WeatherState.MIST] = float(weights[WeatherState.MIST]) * 1.45
	elif time_of_day > 0.42 and time_of_day < 0.62:
		weights[WeatherState.MIST] = float(weights[WeatherState.MIST]) * 0.55

	if not prefer_iconic and weights.size() > 1:
		weights[current_weather] = float(weights[current_weather]) * 0.45

	var total_w := 0.0
	for k in weights.keys():
		total_w += float(weights[k])

	var roll := _rng.randf() * total_w
	var accum := 0.0
	var chosen := WeatherState.CLEAR
	for k in weights.keys():
		accum += float(weights[k])
		if roll <= accum:
			chosen = k as WeatherState
			break

	var changed := chosen != current_weather
	current_weather = chosen
	_apply_weather_targets(chosen)
	_target_wind_angle = clampf(base_wind_angle + _rng.randf_range(-0.45, 0.45), 0.15, 1.55)
	_weather_auto_timer = _rng.randf_range(40.0, 80.0)

	if changed and has_entered_valley and not prefer_iconic:
		context_hint_changed.emit("Weather Shifting: %s (%s)" % [get_weather_label(), get_season_label()])


func _apply_weather_targets(w: WeatherState) -> void:
	var sdata := get_season_data()
	var fog_m := float(sdata["fog_mult"])
	match w:
		WeatherState.CLEAR:
			target_rain_intensity = 0.0
			target_cloud_cover = 0.08
			target_mist_intensity = clampf(0.18 * fog_m, 0.08, 0.40)
		WeatherState.MIST:
			target_rain_intensity = 0.0
			target_cloud_cover = 0.30
			target_mist_intensity = clampf(0.72 * fog_m, 0.48, 0.90)
		WeatherState.OVERCAST:
			target_rain_intensity = 0.0
			target_cloud_cover = 0.76
			target_mist_intensity = clampf(0.40 * fog_m, 0.25, 0.72)
		WeatherState.LIGHT_RAIN:
			target_rain_intensity = 0.46
			target_cloud_cover = 0.86
			target_mist_intensity = clampf(0.62 * fog_m, 0.40, 0.88)
		WeatherState.HEAVY_RAIN:
			target_rain_intensity = 0.94
			target_cloud_cover = 1.0
			target_mist_intensity = clampf(0.80 * fog_m, 0.52, 0.95)


func get_season_data() -> Dictionary:
	match current_season:
		Season.DRY:
			return {
				"label": "Dry Season",
				"desc": "Warm golden haze, brisk dry winds, rare brief showers",
				"sun_tint": Color(1.04, 0.97, 0.86),
				"foliage_tint": Color(1.06, 0.98, 0.84),
				"fog_mult": 0.78,
				"wind_base_kts": 8.5,
				"wind_mult": 1.1,
				"dry_rate": 0.042,
				"weather_weights": {
					WeatherState.CLEAR: 0.56,
					WeatherState.MIST: 0.14,
					WeatherState.OVERCAST: 0.20,
					WeatherState.LIGHT_RAIN: 0.07,
					WeatherState.HEAVY_RAIN: 0.03,
				},
			}
		Season.MONSOON:
			return {
				"label": "Monsoon",
				"desc": "Frequent tropical downpours, humid mist, gusty canopy wind",
				"sun_tint": Color(0.88, 0.95, 1.0),
				"foliage_tint": Color(0.88, 1.05, 0.92),
				"fog_mult": 1.32,
				"wind_base_kts": 12.0,
				"wind_mult": 1.5,
				"dry_rate": 0.014,
				"weather_weights": {
					WeatherState.CLEAR: 0.10,
					WeatherState.MIST: 0.20,
					WeatherState.OVERCAST: 0.22,
					WeatherState.LIGHT_RAIN: 0.24,
					WeatherState.HEAVY_RAIN: 0.24,
				},
			}
		Season.POST_MONSOON:
			return {
				"label": "Lush Post-Monsoon",
				"desc": "Vibrant emerald canopy, calm air, drifting morning mist",
				"sun_tint": Color(1.0, 0.99, 0.94),
				"foliage_tint": Color(0.96, 1.06, 0.94),
				"fog_mult": 1.0,
				"wind_base_kts": 5.8,
				"wind_mult": 0.85,
				"dry_rate": 0.025,
				"weather_weights": {
					WeatherState.CLEAR: 0.42,
					WeatherState.MIST: 0.28,
					WeatherState.OVERCAST: 0.18,
					WeatherState.LIGHT_RAIN: 0.09,
					WeatherState.HEAVY_RAIN: 0.03,
				},
			}
		Season.WINTER:
			return {
				"label": "Cool Winter",
				"desc": "Crisp pale light, dense valley fog at dawn, steady breeze",
				"sun_tint": Color(0.94, 0.96, 1.04),
				"foliage_tint": Color(0.90, 0.96, 0.94),
				"fog_mult": 1.24,
				"wind_base_kts": 9.2,
				"wind_mult": 1.15,
				"dry_rate": 0.018,
				"weather_weights": {
					WeatherState.CLEAR: 0.34,
					WeatherState.MIST: 0.34,
					WeatherState.OVERCAST: 0.21,
					WeatherState.LIGHT_RAIN: 0.08,
					WeatherState.HEAVY_RAIN: 0.03,
				},
			}
	return {}


func get_season_label() -> String:
	return str(get_season_data().get("label", "Post-Monsoon"))


func get_weather_label() -> String:
	match current_weather:
		WeatherState.CLEAR:
			return "Clear Skies"
		WeatherState.MIST:
			return "Valley Mist"
		WeatherState.OVERCAST:
			return "Overcast"
		WeatherState.LIGHT_RAIN:
			return "Light Shower"
		WeatherState.HEAVY_RAIN:
			return "Heavy Rain"
	return "Clear"


func enter_valley() -> void:
	if has_entered_valley:
		return
	has_entered_valley = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	AudioManager.play_ui_click()
	emit_signal("game_started")
	chapter_progress_updated.emit()


func set_journal_open(open: bool) -> void:
	if not has_entered_valley:
		return
	if open:
		_close_other_modals("journal")
	is_journal_open = open
	_apply_modal_state()
	AudioManager.play_journal_flip()
	emit_signal("journal_toggled", is_journal_open)


func set_map_open(open: bool) -> void:
	if not has_entered_valley:
		return
	if open:
		_close_other_modals("map")
		if not ch1_opened_map:
			ch1_opened_map = true
			_evaluate_orient_objective()
			_save_progress_now()
	is_map_open = open
	_apply_modal_state()
	AudioManager.play_journal_flip()
	map_toggled.emit(is_map_open)


func set_story_open(open: bool) -> void:
	if not has_entered_valley:
		return
	if open:
		_close_other_modals("story")
	is_story_open = open
	_apply_modal_state()
	AudioManager.play_journal_flip()
	story_toggled.emit(is_story_open)


func set_inventory_open(open: bool) -> void:
	if not has_entered_valley:
		return
	if open:
		_close_other_modals("inventory")
		AudioManager.play_ui_open()
	else:
		AudioManager.play_ui_close()
	is_inventory_open = open
	_apply_modal_state()
	inventory_toggled.emit(is_inventory_open)


func set_npc_open(open: bool, npc_id: String = "") -> void:
	if not has_entered_valley:
		return
	if open:
		_close_other_modals("npc")
		active_npc_id = npc_id
		AudioManager.play_ui_open()
	else:
		active_npc_id = ""
		AudioManager.play_ui_close()
	is_npc_open = open
	_apply_modal_state()
	npc_toggled.emit(is_npc_open, active_npc_id)


func set_chapter_celebration_open(open: bool) -> void:
	if not has_entered_valley:
		return
	if open:
		_close_other_modals("celebration")
	is_chapter_celebration_open = open
	_apply_modal_state()
	chapter_progress_updated.emit()


func set_paused(paused: bool) -> void:
	if not has_entered_valley:
		return
	if paused:
		_close_other_modals("pause")
		AudioManager.play_ui_open()
	else:
		AudioManager.play_ui_close()
	is_paused = paused
	_apply_modal_state()
	emit_signal("pause_toggled", is_paused)


func toggle_tracker() -> void:
	is_tracker_visible = not is_tracker_visible
	AudioManager.play_ui_click()
	chapter_progress_updated.emit()


# Interactable registry
func register_interactable(node: Node) -> void:
	if not _nearby_interactables.has(node):
		_nearby_interactables.append(node)
	_refresh_nearest_interactable_prompt()


func unregister_interactable(node: Node) -> void:
	_nearby_interactables.erase(node)
	if aimed_interactable == node:
		aimed_interactable = null
		is_aiming_at_interactable = false
	_refresh_nearest_interactable_prompt()


func set_aimed_interactable(node: Node) -> void:
	var valid_node: Node = node if (node != null and is_instance_valid(node)) else null
	if aimed_interactable == valid_node and is_aiming_at_interactable == (valid_node != null):
		return
	aimed_interactable = valid_node
	is_aiming_at_interactable = (valid_node != null)
	_refresh_nearest_interactable_prompt()


func _get_nearest_interactable() -> Node:
	if aimed_interactable != null and is_instance_valid(aimed_interactable):
		return aimed_interactable
	return null


func _refresh_nearest_interactable_prompt() -> void:
	var active_target := _get_nearest_interactable()
	var next_prompt := ""
	if active_target != null and active_target.has_method("get_interact_prompt"):
		next_prompt = str(active_target.get_interact_prompt())
	if next_prompt != _current_interact_prompt:
		_current_interact_prompt = next_prompt
		nearby_interactable_changed.emit(_current_interact_prompt)


func get_current_interact_prompt() -> String:
	return _current_interact_prompt


func _trigger_nearest_interactable() -> void:
	var active_target := _get_nearest_interactable()
	if active_target != null and active_target.has_method("interact"):
		AudioManager.play_ui_click()
		active_target.interact()


# Photo Recording, Economy & Trading
func record_photo(result: Dictionary, thumb_tex: ImageTexture) -> void:
	total_photos_taken += 1
	var total_score: int = int(result.get("total", 0))
	best_overall_score = maxi(best_overall_score, total_score)
	var bkey: String = str(result.get("behavior_key", ""))
	var newly_unlocked := false
	var new_best := false

	if bkey != "" and journal_behaviors.has(bkey):
		var entry: Dictionary = journal_behaviors[bkey]
		if not entry["unlocked"]:
			newly_unlocked = true
		entry["unlocked"] = true
		entry["count"] = int(entry["count"]) + 1
		if total_score >= int(entry["best_score"]):
			new_best = true
			entry["best_score"] = total_score
			entry["best_rank"] = str(result.get("rank", "C"))
			if thumb_tex != null:
				entry["texture"] = thumb_tex
		journal_behaviors[bkey] = entry

	if bool(result.get("has_subject", false)) and total_score >= 25:
		var photo_rec := {
			"id": _next_photo_id,
			"species_key": str(result.get("species_key", "axis_deer")),
			"species_name": str(result.get("species_name", "Axis Deer")),
			"behavior_key": bkey,
			"behavior_label": str(result.get("behavior_label", "")),
			"score": total_score,
			"rank": str(result.get("rank", "C")),
			"distance_m": float(result.get("distance_m", 0.0)),
			"lighting": str(result.get("lighting", "Day")),
			"credit_value": int(result.get("credit_value", maxi(12, total_score / 3))),
			"sold": false,
			"submitted": false,
			"texture": thumb_tex,
		}
		_next_photo_id += 1
		captured_photos.insert(0, photo_rec)
		if captured_photos.size() > 24:
			captured_photos.resize(24)

	if total_score >= 74 and bool(result.get("has_subject", false)):
		AudioManager.trigger_music_swell(7.5)
		ch_flags["ch4_grade_a_shot"] = true

	# Evaluate Chapter Photography Objectives
	var obj_unlocked_msg := ""
	if bool(result.get("has_subject", false)) and total_score >= 40:
		if bkey == "grazing" and not ch1_obj_grazing:
			ch1_obj_grazing = true
			obj_unlocked_msg = "Objective Complete: Grazing Documented! Report to Dr. Maya Lin [G]."
			AudioManager.play_quest_complete()
		elif bkey == "drinking":
			if bool(result.get("herd_spooked", false)):
				context_hint_changed.emit("Herd was spooked! Let them calm down and photograph drinking peacefully.")
			else:
				if not ch1_obj_drinking:
					ch1_obj_drinking = true
				if not bool(ch_flags.get("ch2_drinking_shot", false)):
					ch_flags["ch2_drinking_shot"] = true
					obj_unlocked_msg = "Objective Complete: Riverbank Drinking Documented!"
					AudioManager.play_quest_complete()
		elif bkey == "peafowl" and not bool(ch_flags.get("ch3_peafowl_shot", false)):
			ch_flags["ch3_peafowl_shot"] = true
			obj_unlocked_msg = "Objective Complete: Crested Jungle Peafowl Documented!"
			AudioManager.play_quest_complete()
		elif bkey == "sambar" and total_score >= 50 and not bool(ch_flags.get("ch4_sambar_shot", false)):
			ch_flags["ch4_sambar_shot"] = true
			obj_unlocked_msg = "Objective Complete: Great Sambar Stag Documented!"
			AudioManager.play_quest_complete()
		elif bkey == "leopard" and total_score >= 50 and not bool(ch_flags.get("ch5_leopard_shot", false)):
			ch_flags["ch5_leopard_shot"] = true
			obj_unlocked_msg = "Ghost Leopard Captured! Deliver the Final Dossier to Dr. Maya Lin [G]!"
			AudioManager.play_quest_complete()

	result["newly_unlocked"] = newly_unlocked
	result["new_best"] = new_best
	emit_signal("photo_graded", result)
	emit_signal("journal_updated")
	inventory_updated.emit()

	if obj_unlocked_msg != "":
		context_hint_changed.emit(obj_unlocked_msg)

	_evaluate_all_chapters()
	_save_progress_now()


func sell_photo_to_tariq(photo_id: int) -> int:
	for p in captured_photos:
		if int(p.get("id", -1)) == photo_id and not bool(p.get("sold", false)):
			p["sold"] = true
			var val := int(p.get("credit_value", 20))
			research_credits += val
			reputation += 3
			ch_flags["ch2_tariq_traded"] = true
			AudioManager.play_trade_chime()
			inventory_updated.emit()
			_evaluate_all_chapters()
			_save_progress_now()
			return val
	return 0


func sell_all_photos_to_tariq() -> Dictionary:
	var count := 0
	var total_cr := 0
	for p in captured_photos:
		if not bool(p.get("sold", false)):
			p["sold"] = true
			count += 1
			total_cr += int(p.get("credit_value", 20))
	if count > 0:
		research_credits += total_cr
		reputation += count * 3
		ch_flags["ch2_tariq_traded"] = true
		AudioManager.play_trade_chime()
		inventory_updated.emit()
		_evaluate_all_chapters()
		_save_progress_now()
	return {"count": count, "credits": total_cr}


func submit_data_to_maya() -> Dictionary:
	var new_behaviors := 0
	var credits_earned := 0
	var rep_earned := 0

	for bkey in journal_behaviors.keys():
		var e: Dictionary = journal_behaviors[bkey]
		if bool(e.get("unlocked", false)) and not bool(submitted_behaviors.get(bkey, false)):
			submitted_behaviors[bkey] = true
			new_behaviors += 1
			credits_earned += 35
			rep_earned += 12

	var new_photos := 0
	for p in captured_photos:
		if not bool(p.get("submitted", false)):
			p["submitted"] = true
			new_photos += 1
			credits_earned += maxi(10, int(p.get("score", 40)) / 5)
			rep_earned += 4

	var quest_advanced := false
	if ch1_obj_grazing and not bool(ch_flags.get("ch1_maya_submitted", false)):
		ch_flags["ch1_maya_submitted"] = true
		quest_advanced = true
	if bool(ch_flags.get("ch3_peafowl_shot", false)) and not bool(ch_flags.get("ch3_maya_submitted", false)):
		ch_flags["ch3_maya_submitted"] = true
		quest_advanced = true
	if bool(ch_flags.get("ch5_leopard_shot", false)) and not bool(ch_flags.get("ch5_maya_final", false)):
		ch_flags["ch5_maya_final"] = true
		quest_advanced = true

	if credits_earned > 0 or quest_advanced:
		research_credits += credits_earned
		reputation += rep_earned
		AudioManager.play_trade_chime()
		inventory_updated.emit()
		_evaluate_all_chapters()
		_save_progress_now()

	return {
		"behaviors": new_behaviors,
		"photos": new_photos,
		"credits": credits_earned,
		"rep": rep_earned,
		"quest_advanced": quest_advanced,
	}


func get_shop_catalog() -> Array[Dictionary]:
	return [
		{
			"id": "trail_ration",
			"name": "Trail Ration",
			"type": "supply",
			"cost": 20,
			"desc": "Restores Stamina to 100% immediately and clears exhaustion.",
		},
		{
			"id": "scent_spray",
			"name": "Scent Neutralizer Spray",
			"type": "supply",
			"cost": 30,
			"desc": "Masks human scent against downwind/upwind wildlife for 45s.",
		},
		{
			"id": "carbon_monopod",
			"name": "Carbon Field Monopod",
			"type": "gear",
			"cost": 95,
			"desc": "Cuts telephoto viewfinder sway by 45% for sharper focus.",
		},
		{
			"id": "scent_poncho",
			"name": "Scent-Mask Camo Poncho",
			"type": "gear",
			"cost": 140,
			"desc": "Reduces wildlife scent detection range by 35% (also Ch. 2 reward).",
		},
		{
			"id": "lens_200mm",
			"name": "200mm Telephoto Lens",
			"type": "lens",
			"cost": 180,
			"desc": "Long-reach telephoto zoom up to 200mm (also Ch. 1 reward).",
		},
		{
			"id": "lens_300mm",
			"name": "300mm Prime Telephoto",
			"type": "lens",
			"cost": 320,
			"desc": "Expedition prime glass up to 300mm with ultra-low sway (also Ch. 4 reward).",
		},
	]


func buy_item(item_id: String) -> bool:
	for item in get_shop_catalog():
		if str(item["id"]) == item_id:
			var cost := int(item["cost"])
			if research_credits < cost:
				return false
			if str(item["type"]) != "supply" and bool(gear_owned.get(item_id, false)):
				return false
			research_credits -= cost
			if str(item["type"]) == "supply":
				supplies[item_id] = int(supplies.get(item_id, 0)) + 1
			else:
				gear_owned[item_id] = true
				if item_id == "lens_200mm":
					has_telephoto_200mm = true
					if equipped_lens_id == "lens_110mm":
						equipped_lens_id = "lens_200mm"
				elif item_id == "lens_300mm":
					has_telephoto_200mm = true
					equipped_lens_id = "lens_300mm"
			AudioManager.play_trade_chime()
			inventory_updated.emit()
			_save_progress_now()
			return true
	return false


func equip_lens(lens_id: String) -> void:
	if bool(gear_owned.get(lens_id, false)):
		equipped_lens_id = lens_id
		AudioManager.play_ui_click()
		inventory_updated.emit()
		_save_progress_now()


func use_supply(item_id: String) -> bool:
	var count := int(supplies.get(item_id, 0))
	if count <= 0:
		return false
	supplies[item_id] = count - 1
	if item_id == "trail_ration":
		_stamina_restore_pending = true
		player_stamina = 100.0
		player_exhausted = false
		context_hint_changed.emit("Trail Ration Consumed — Stamina Fully Restored!")
	elif item_id == "scent_spray":
		scent_mask_timer = 45.0
		context_hint_changed.emit("Scent Neutralizer Active — Scent masked for 45 seconds!")
	AudioManager.play_item_use()
	inventory_updated.emit()
	_save_progress_now()
	return true


func consume_stamina_restore_flag() -> bool:
	if _stamina_restore_pending:
		_stamina_restore_pending = false
		return true
	return false


func get_unlocked_behavior_count() -> int:
	var c := 0
	for k in journal_behaviors.keys():
		if journal_behaviors[k].get("unlocked", false):
			c += 1
	return c


func get_total_journal_count() -> int:
	return journal_behaviors.size()


func get_wind_cardinal() -> String:
	var deg := rad_to_deg(atan2(wind_dir.x, -wind_dir.z))
	if deg < 0.0:
		deg += 360.0
	var dirs := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	var idx := int(round(deg / 45.0)) % 8
	return dirs[idx]


func get_player_wind_relation_to_meadow() -> String:
	if scent_mask_timer > 0.0:
		return "MASKED (%.0fs)" % scent_mask_timer
	var to_meadow := Vector3(meadow_center.x - player_pos.x, 0.0, meadow_center.z - player_pos.z)
	if to_meadow.length() < 1.0:
		return "Inside Herd"
	var d := to_meadow.normalized().dot(wind_dir)
	if d > 0.30:
		return "UPWIND (Scent Carries!)"
	elif d < -0.25:
		return "DOWNWIND (Safe)"
	return "CROSSWIND"


func get_time_string() -> String:
	var total_mins := int(time_of_day * 24.0 * 60.0) % (24 * 60)
	var hr := total_mins / 60
	var mn := total_mins % 60
	return "%02d:%02d" % [hr, mn]


func get_time_phase_label() -> String:
	if time_of_day < 0.21 or time_of_day >= 0.83:
		return "Tropical Night"
	elif time_of_day < 0.34:
		return "Dawn"
	elif time_of_day < 0.63:
		return "Midday"
	elif time_of_day < 0.78:
		return "Golden Dusk"
	return "Twilight"


func get_lighting_label() -> String:
	var phase := get_time_phase_label()
	if rain_intensity > 0.60:
		return "%s · Heavy Rain" % phase
	elif rain_intensity > 0.22:
		return "%s · Shower" % phase
	elif current_weather == WeatherState.MIST or mist_intensity > 0.65:
		return "%s · Mist" % phase
	elif cloud_cover > 0.58:
		return "%s · Overcast" % phase
	return phase


func get_lighting_bonus_multiplier() -> float:
	if time_of_day < 0.35 or (time_of_day >= 0.64 and time_of_day <= 0.79):
		return 1.08
	return 1.0


func _build_save_dict() -> Dictionary:
	var b_save := {}
	for k in journal_behaviors.keys():
		var e: Dictionary = journal_behaviors[k]
		b_save[k] = {
			"unlocked": bool(e.get("unlocked", false)),
			"best_score": int(e.get("best_score", 0)),
			"best_rank": str(e.get("best_rank", "-")),
			"count": int(e.get("count", 0)),
		}
	return {
		"schemaVersion": 3,
		"total_photos_taken": total_photos_taken,
		"best_overall_score": best_overall_score,
		"personal_notes": personal_notes,
		"research_credits": research_credits,
		"reputation": reputation,
		"equipped_lens_id": equipped_lens_id,
		"gear_owned": gear_owned.duplicate(),
		"supplies": supplies.duplicate(),
		"discovered_landmarks": discovered_landmarks.duplicate(),
		"submitted_behaviors": submitted_behaviors.duplicate(),
		"behaviors": b_save,
		"story": {
			"current_chapter_id": current_chapter_id,
			"ch1_opened_map": ch1_opened_map,
			"ch1_reached_clearing": ch1_reached_clearing,
			"ch1_obj_orient": ch1_obj_orient,
			"ch1_obj_grazing": ch1_obj_grazing,
			"ch1_obj_drinking": ch1_obj_drinking,
			"ch1_completed": ch1_completed,
			"ch1_celebration_shown": ch1_celebration_shown,
			"has_telephoto_200mm": has_telephoto_200mm,
			"ch_flags": ch_flags.duplicate(),
		},
	}


func _load_saved_progress() -> void:
	var res := await PillowfortStorage.get_value(SAVE_KEY, null)
	if not res.get("ok", false) or not (res.get("data") is Dictionary):
		return
	var raw: Dictionary = res["data"]
	var t_photos := float(raw.get("total_photos_taken", 0))
	if not is_nan(t_photos) and not is_inf(t_photos):
		total_photos_taken = maxi(0, int(t_photos))
	var b_score := float(raw.get("best_overall_score", 0))
	if not is_nan(b_score) and not is_inf(b_score):
		best_overall_score = maxi(0, int(b_score))
	var cr := float(raw.get("research_credits", research_credits))
	if not is_nan(cr) and not is_inf(cr):
		research_credits = maxi(0, int(cr))
	var rp := float(raw.get("reputation", reputation))
	if not is_nan(rp) and not is_inf(rp):
		reputation = maxi(0, int(rp))
	if raw.get("equipped_lens_id") is String:
		equipped_lens_id = str(raw["equipped_lens_id"])
	if raw.get("gear_owned") is Dictionary:
		for gk in gear_owned.keys():
			if raw["gear_owned"].has(gk):
				gear_owned[gk] = bool(raw["gear_owned"][gk])
	if raw.get("supplies") is Dictionary:
		for sk in supplies.keys():
			if raw["supplies"].has(sk):
				supplies[sk] = maxi(0, int(raw["supplies"][sk]))
	if raw.get("discovered_landmarks") is Dictionary:
		for lk in discovered_landmarks.keys():
			if raw["discovered_landmarks"].has(lk):
				discovered_landmarks[lk] = bool(raw["discovered_landmarks"][lk])
	if raw.get("submitted_behaviors") is Dictionary:
		submitted_behaviors = (raw["submitted_behaviors"] as Dictionary).duplicate()
	if raw.get("personal_notes") is String and str(raw["personal_notes"]).length() > 0:
		personal_notes = str(raw["personal_notes"])
	if raw.get("behaviors") is Dictionary:
		var rb: Dictionary = raw["behaviors"]
		for k in journal_behaviors.keys():
			if rb.get(k) is Dictionary:
				var src: Dictionary = rb[k]
				journal_behaviors[k]["unlocked"] = bool(src.get("unlocked", false))
				var bs := float(src.get("best_score", 0))
				if not is_nan(bs) and not is_inf(bs):
					journal_behaviors[k]["best_score"] = maxi(0, int(bs))
				journal_behaviors[k]["best_rank"] = str(src.get("best_rank", "-"))
				var cnt := float(src.get("count", 0))
				if not is_nan(cnt) and not is_inf(cnt):
					journal_behaviors[k]["count"] = maxi(0, int(cnt))
	if raw.get("story") is Dictionary:
		var st: Dictionary = raw["story"]
		ch1_opened_map = bool(st.get("ch1_opened_map", false))
		ch1_reached_clearing = bool(st.get("ch1_reached_clearing", false))
		ch1_obj_orient = bool(st.get("ch1_obj_orient", ch1_opened_map and ch1_reached_clearing))
		ch1_obj_grazing = bool(st.get("ch1_obj_grazing", false))
		ch1_obj_drinking = bool(st.get("ch1_obj_drinking", false))
		ch1_completed = bool(st.get("ch1_completed", false))
		ch1_celebration_shown = bool(st.get("ch1_celebration_shown", false))
		has_telephoto_200mm = bool(st.get("has_telephoto_200mm", ch1_completed))
		if has_telephoto_200mm:
			gear_owned["lens_200mm"] = true
		if st.get("ch_flags") is Dictionary:
			var rf: Dictionary = st["ch_flags"]
			for fk in ch_flags.keys():
				if rf.has(fk):
					ch_flags[fk] = bool(rf[fk])
	_sync_chapter_statuses()
	emit_signal("journal_updated")
	inventory_updated.emit()
	chapter_progress_updated.emit()


func _save_progress_now() -> void:
	PillowfortStorage.set_value(SAVE_KEY, _build_save_dict())


func _start_auto_save() -> void:
	_unsub_auto_save = PillowfortStorage.on_auto_save(func(_reason: String) -> Dictionary:
		return {
			SAVE_KEY: _build_save_dict(),
		}
	, {"intervalMs": 12000})


func _exit_tree() -> void:
	if _unsub_auto_save.is_valid():
		_unsub_auto_save.call()
