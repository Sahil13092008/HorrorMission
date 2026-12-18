extends Node3D

# ==============================================================
# BUS_JOURNEY.GD — CHAPTER 9
# 1. Detailed Bhangarh / Alwar Express Bus Interior & Exterior
#    - Custom bi-fold glass/steel Bus Door + 3-step stairwell + handrails
#    - Multi-bay barred sliding Bus Windows + curtains + luggage racks
#    - Properly seated 3 Friends (Player, Sahil, Aashutosh) + Driver + 7 Passengers
# 2. Night Jungle Highway Drive (Dense forest rushing past every window)
# 3. Mid-Jungle Bus Breakdown (Engine sputter, open hood + smoke, hazard lights)
# 4. Interactive Disembark & Exploration (Walk down aisle, exit door onto dark forest road,
#    talk to Driver & Passengers, gather with Sahil & Aashutosh -> Cliffhanger)
# ==============================================================

enum Phase {
	BOARD_AND_DEPART,
	JUNGLE_DRIVE,
	BREAKDOWN_EVENT,
	DISEMBARK_AND_EXPLORE,
	STUCK_CONVO,
	CAR_ARRIVAL_REUNION,
	DIKKI_PUZZLE_READY,
	WIRE_PUZZLE_OPEN,
	BATTERY_HANDOVER,
	MISSION_COMPLETE
}

var current_phase: Phase = Phase.BOARD_AND_DEPART

# --- CONSTANTS & BUS METRICS ---
const BUS_FLOOR_Y: float = 1.08
const DOOR_Z_MIN: float = -4.55
const DOOR_Z_MAX: float = -3.45
const ROAD_WALK_BOUNDS := Rect2(-7.2, -18.5, 14.4, 30.0)
const BUS_OUTSIDE_COLLIDER := Rect2(-1.38, -5.55, 2.76, 11.1)

const WALK_SPEED: float = 4.2
const SPRINT_SPEED: float = 6.5

# Camera / View state
var seat_view_fp: bool = true
var look_yaw: float = 0.0
var look_pitch: float = -0.05
var is_dragging_look: bool = false
var drag_touch_id: int = -1

# Drive state
var bus_speed: float = 0.0
var target_bus_speed: float = 21.0
var drive_elapsed: float = 0.0
var anim_time: float = 0.0
var drive_dialog_step: int = 0
var is_broken_down: bool = false
var hazard_timer: float = 0.0
var hazard_on: bool = false

# Exploration state (after breakdown)
var player_pos: Vector3 = Vector3(0.0, BUS_FLOOR_Y, -0.2)
var player_yaw: float = 0.0
var is_first_person: bool = false
var flashlight_on: bool = true
var talked_driver: bool = false
var talked_passenger: bool = false
var checked_engine: bool = false
var player_exited_bus: bool = false
var active_interact_id: String = ""

# Dialogue state
var active_dialogues: Array[Dictionary] = []
var dialogue_idx: int = 0
var can_advance_dialogue: bool = false
var dialogue_done_callback: Callable

# --- 3D NODES ---
var world_env: WorldEnvironment
var moon_light: DirectionalLight3D
var bus_root: Node3D
var bus_body: Node3D
var door_leaf_f: Node3D
var door_leaf_r: Node3D
var hood_pivot: Node3D
var steering_wheel: Node3D
var wheel_meshes: Array[MeshInstance3D] = []
var interior_lights: Array[OmniLight3D] = []
var headlight_spots: Array[SpotLight3D] = []
var hazard_meshes: Array[CSGBox3D] = []
var hazard_lights: Array[OmniLight3D] = []
var smoke_puffs: Array[Dictionary] = []
var step_courtesy_light: OmniLight3D

var jungle_chunks: Array[Node3D] = []
const CHUNK_COUNT: int = 16
const CHUNK_LEN: float = 12.0

var cam_pivot: Node3D
var cam: Camera3D
var player_root: Node3D
var player_visual: Node3D
var player_flashlight: SpotLight3D

# Seated vs Standing character pools
var seated_sahil: Node3D
var seated_aashu: Node3D
var seated_player: Node3D
var seated_driver: Node3D
var seated_passengers: Array[Node3D] = []

var standing_sahil: Node3D
var standing_aashu: Node3D
var standing_daksh: Node3D
var standing_shivam: Node3D
var standing_driver: Node3D
var standing_passengers: Array[Node3D] = []
var friends_beacon: CSGCylinder3D

# Daksh & Shivam Rescue Car + Animation flags
var daksh_car: Node3D
var car_door_l_pivot: Node3D
var car_door_r_pivot: Node3D
var car_boot_pivot: Node3D
var car_boot_light: OmniLight3D
var car_spare_battery: Node3D
var daksh_hand_battery: Node3D
var dikki_beacon: CSGCylinder3D
var pos_dikki_interact := Vector3(1.25, 0.0, -4.10)
var car_wheel_meshes: Array[MeshInstance3D] = []
var car_seated_daksh: Node3D
var car_seated_shivam: Node3D
var car_dome_light: OmniLight3D
var car_headlight_spots: Array[SpotLight3D] = []
var car_driving_in: bool = false
var daksh_walking: bool = false
var shivam_walking: bool = false
var battery_solved: bool = false

# --- WIRE COMBINATION MINI-GAME UI ---
var wire_overlay: ColorRect
var wire_status_lbl: Label
var wire_count_lbl: Label
var wire_hint_lbl: Label
var wire_lines_layer: Control
var wire_plug_btns: Dictionary = {}
var wire_port_btns: Dictionary = {}
var wire_connections: Dictionary = {} # wire_color -> port_id (or "")
var selected_wire_color: String = ""
var wire_puzzle_locked: bool = false

# Hotspot positions outside bus
var pos_driver_out := Vector3(0.95, 0.0, -6.20)
var pos_hood_out := Vector3(-0.45, 0.0, -5.70)
var pos_passengers_out := Vector3(-3.35, 0.0, -1.55)
var pos_friends_gather := Vector3(-3.15, 0.0, -7.85)

# --- AUDIO ---
var audio_engine: AudioStreamPlayer
var audio_engine_start: AudioStreamPlayer
var audio_horn: AudioStreamPlayer
var audio_door: AudioStreamPlayer
var audio_door_close: AudioStreamPlayer
var audio_ambience: AudioStreamPlayer
var audio_footstep: AudioStreamPlayer
var audio_flicker: AudioStreamPlayer
var audio_power_cut: AudioStreamPlayer
var audio_click: AudioStreamPlayer
var audio_voice: AudioStreamPlayer
var voice_streams: Dictionary = {}

# --- UI ---
var ui_root: CanvasLayer
var mission_banner: PanelContainer
var banner_label: Label
var status_badge_lbl: Label
var view_btn: Button
var skip_btn: Button
var interact_btn: Button
var interact_label: Label
var subtitle_panel: PanelContainer
var avatar_rect: TextureRect
var speaker_label: Label
var dialogue_label: Label
var advance_tip: Label
var toast_panel: PanelContainer
var toast_label: Label
var toast_timer: float = 0.0
var end_card: PanelContainer

var tex_avatar_player: Texture2D
var tex_avatar_sahil: Texture2D
var tex_avatar_aashu: Texture2D
var tex_avatar_daksh: Texture2D
var tex_avatar_shivam: Texture2D
var tex_avatar_mission: Texture2D
var tex_sahil_shirt: Texture2D

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if CheckpointManager:
		CheckpointManager.set_money(3000, false)
		CheckpointManager.set_control_mode("adventure")
		CheckpointManager.set_controls_suppressed(true)

	tex_avatar_player = load("res://textures/avatar_player.png")
	tex_avatar_sahil = load("res://textures/avatar_sahil.png")
	tex_avatar_aashu = load("res://textures/avatar_aashutosh.png")
	tex_avatar_mission = load("res://textures/avatar_mission.png")
	tex_sahil_shirt = load("res://textures/tex_sahil_shirt.png")
	tex_avatar_daksh = _make_friend_avatar_tex(Color(0.12, 0.78, 0.62), Color(0.12, 0.42, 0.36), false)
	tex_avatar_shivam = _make_friend_avatar_tex(Color(1.0, 0.62, 0.22), Color(0.54, 0.14, 0.18), true)

	_setup_atmosphere()
	_setup_audio()
	_build_scrolling_jungle()
	_build_detailed_express_bus()
	_build_characters()
	_build_ui()

	_start_board_and_depart()

# ==============================================================
# 1. ATMOSPHERE, BLOOD MOON & NIGHT FOREST LIGHTING
# ==============================================================
func _setup_atmosphere() -> void:
	world_env = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.02, 0.035)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.18, 0.20, 0.28)
	env.ambient_light_energy = 0.68
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.05, 0.08)
	env.fog_density = 0.024
	env.glow_enabled = true
	env.glow_intensity = 0.72
	env.glow_bloom = 0.18
	world_env.environment = env
	add_child(world_env)

	moon_light = DirectionalLight3D.new()
	moon_light.light_color = Color(0.75, 0.80, 1.0)
	moon_light.light_energy = 0.55
	moon_light.rotation_degrees = Vector3(-38.0, 28.0, 0.0)
	add_child(moon_light)

	# Distant eerie crimson-tint Moon orb visible through forest trees
	var moon = CSGSphere3D.new()
	moon.radius = 4.2
	moon.position = Vector3(-34.0, 28.0, -76.0)
	moon.material = _create_mat(Color(1.0, 0.35, 0.22), 0.2, 0.0, Color(1.0, 0.28, 0.16), 2.8)
	add_child(moon)

# ==============================================================
# 2. AUDIO SETUP (ENGINE, HORN, DOORS, FOREST, HINDI VOICES)
# ==============================================================
func _load_audio_safe(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		return load(path)
	return null

func _setup_audio() -> void:
	var a_root = Node.new()
	a_root.name = "BusAudio"
	add_child(a_root)

	audio_ambience = AudioStreamPlayer.new()
	audio_ambience.stream = _load_audio_safe("res://audio/bhangarh_ambience.wav")
	audio_ambience.volume_db = -11.0
	a_root.add_child(audio_ambience)
	if audio_ambience.stream:
		audio_ambience.play()

	audio_engine = AudioStreamPlayer.new()
	audio_engine.stream = _load_audio_safe("res://audio/car_engine_loop.wav")
	audio_engine.volume_db = -9.0
	audio_engine.pitch_scale = 0.72 # Deep heavy diesel bus hum
	a_root.add_child(audio_engine)

	audio_engine_start = AudioStreamPlayer.new()
	audio_engine_start.stream = _load_audio_safe("res://audio/car_engine_start.wav")
	audio_engine_start.volume_db = -4.0
	audio_engine_start.pitch_scale = 0.78
	a_root.add_child(audio_engine_start)

	audio_horn = AudioStreamPlayer.new()
	audio_horn.stream = _load_audio_safe("res://audio/van_horn.wav")
	audio_horn.volume_db = -5.0
	audio_horn.pitch_scale = 0.85
	a_root.add_child(audio_horn)

	audio_door = AudioStreamPlayer.new()
	audio_door.stream = _load_audio_safe("res://audio/car_door_open.wav")
	audio_door.volume_db = -2.0
	a_root.add_child(audio_door)

	audio_door_close = AudioStreamPlayer.new()
	audio_door_close.stream = _load_audio_safe("res://audio/car_door_close.wav")
	audio_door_close.volume_db = -2.0
	a_root.add_child(audio_door_close)

	audio_footstep = AudioStreamPlayer.new()
	audio_footstep.stream = _load_audio_safe("res://audio/stone_footsteps.wav")
	audio_footstep.volume_db = -5.0
	a_root.add_child(audio_footstep)

	audio_flicker = AudioStreamPlayer.new()
	audio_flicker.stream = _load_audio_safe("res://audio/flicker.wav")
	audio_flicker.volume_db = -3.0
	a_root.add_child(audio_flicker)

	audio_power_cut = AudioStreamPlayer.new()
	audio_power_cut.stream = _load_audio_safe("res://audio/power_cut.wav")
	audio_power_cut.volume_db = -2.0
	a_root.add_child(audio_power_cut)

	audio_click = AudioStreamPlayer.new()
	audio_click.stream = _load_audio_safe("res://audio/fir_stamp.wav")
	audio_click.volume_db = -8.0
	a_root.add_child(audio_click)

	audio_voice = AudioStreamPlayer.new()
	audio_voice.volume_db = 4.5
	a_root.add_child(audio_voice)

	var keys = [
		"bj_board_sahil",
		"bj_board_aashu",
		"bj_drive_player",
		"bj_drive_sahil",
		"bj_breakdown_driver",
		"bj_breakdown_aashu",
		"bj_npc_driver",
		"bj_npc_passenger",
		"bj_stuck_sahil",
		"bj_stuck_aashu",
		"bj_stuck_player",
		"bj_reunion_daksh_1",
		"bj_reunion_player_1",
		"bj_reunion_aashu_1",
		"bj_reunion_shivam_1",
		"bj_reunion_daksh_2",
		"bj_reunion_shivam_2",
		"bj_reunion_daksh_3",
		"bj_reunion_shivam_3",
		"bj_reunion_sahil_final",
		"bj_battery_daksh_offer",
		"bj_battery_player_go",
		"bj_give_bat_daksh",
		"bj_give_bat_driver"
	]
	for k in keys:
		voice_streams[k] = _load_audio_safe("res://audio/%s.mp3" % k)

func _play_voice(key: String) -> void:
	if not audio_voice:
		return
	audio_voice.stop()
	var st = voice_streams.get(key, null)
	if st:
		audio_voice.stream = st
		audio_voice.play()

func _play_click(pitch: float = 1.15) -> void:
	if audio_click and audio_click.stream:
		audio_click.pitch_scale = pitch
		audio_click.play()

# ==============================================================
# 3. MATERIAL HELPERS & SCROLLING NIGHT JUNGLE HIGHWAY
# ==============================================================
func _create_mat(col: Color, rough: float = 0.78, metal: float = 0.0, emit: Color = Color.BLACK, emit_e: float = 0.0, alpha: float = 1.0) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if alpha < 0.99:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_e
	return m

func _create_noise_pbr_mat(col: Color, bump_scale: float = 0.14, freq: float = 2.0, rough: float = 0.85) -> StandardMaterial3D:
	var mat = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	var noise = FastNoiseLite.new()
	noise.frequency = freq * 0.05
	noise.fractal_octaves = 3
	var n_tex = NoiseTexture2D.new()
	n_tex.width = 128
	n_tex.height = 128
	n_tex.noise = noise
	n_tex.as_normal_map = true
	n_tex.bump_strength = bump_scale * 16.0
	mat.normal_enabled = true
	mat.normal_texture = n_tex
	return mat

func _build_scrolling_jungle() -> void:
	var mat_asphalt = _create_noise_pbr_mat(Color(0.08, 0.08, 0.095), 0.16, 2.8, 0.88)
	var mat_dirt = _create_noise_pbr_mat(Color(0.11, 0.085, 0.065), 0.18, 2.4, 0.95)
	var mat_dash = _create_mat(Color(0.88, 0.72, 0.24), 0.7)
	var mat_edge = _create_mat(Color(0.75, 0.75, 0.78), 0.7)
	var mat_bark = _create_noise_pbr_mat(Color(0.14, 0.10, 0.07), 0.22, 3.0, 0.92)
	var mat_foliage_1 = _create_mat(Color(0.05, 0.13, 0.06), 0.92)
	var mat_foliage_2 = _create_mat(Color(0.03, 0.09, 0.05), 0.95)
	var mat_bush = _create_mat(Color(0.06, 0.15, 0.07), 0.92)
	var mat_rock = _create_mat(Color(0.16, 0.15, 0.14), 0.9)
	var mat_firefly = _create_mat(Color(0.75, 0.95, 0.35), 0.2, 0.0, Color(0.80, 1.0, 0.35), 3.0)

	var forest_root = Node3D.new()
	forest_root.name = "ScrollingJungle"
	add_child(forest_root)

	for i in range(CHUNK_COUNT):
		var chunk = Node3D.new()
		chunk.name = "JungleChunk_%d" % i
		chunk.position = Vector3(0.0, 0.0, -90.0 + float(i) * CHUNK_LEN)
		forest_root.add_child(chunk)
		jungle_chunks.append(chunk)

		# Dark Asphalt Two-Lane Forest Highway
		var road = CSGBox3D.new()
		road.size = Vector3(9.4, 0.12, CHUNK_LEN + 0.06)
		road.position = Vector3(0.0, -0.06, 0.0)
		road.material = mat_asphalt
		chunk.add_child(road)

		# Left & Right Forest Floor Ground
		for side in [-1.0, 1.0]:
			var ground = CSGBox3D.new()
			ground.size = Vector3(28.0, 0.16, CHUNK_LEN + 0.08)
			ground.position = Vector3(side * 18.5, -0.10, 0.0)
			ground.material = mat_dirt
			chunk.add_child(ground)

			var edge_line = CSGBox3D.new()
			edge_line.size = Vector3(0.14, 0.02, CHUNK_LEN)
			edge_line.position = Vector3(side * 4.3, 0.01, 0.0)
			edge_line.material = mat_edge
			chunk.add_child(edge_line)

		# Dashed Center Yellow Highway Line
		for dz in [-3.5, 2.5]:
			var dash = CSGBox3D.new()
			dash.size = Vector3(0.16, 0.02, 3.2)
			dash.position = Vector3(0.0, 0.01, dz)
			dash.material = mat_dash
			chunk.add_child(dash)

		# Dense Towering Jungle Trees, Bushes & Canopy Along Both Sides
		var rng = RandomNumberGenerator.new()
		rng.seed = 4099 + i * 71
		for side in [-1.0, 1.0]:
			for t_idx in range(6):
				var tx = side * rng.randf_range(5.4, 19.5)
				var tz = rng.randf_range(-5.4, 5.4)
				var th = rng.randf_range(6.8, 13.5)
				var tr = rng.randf_range(0.22, 0.45)

				var trunk = CSGCylinder3D.new()
				trunk.radius = tr
				trunk.height = th
				trunk.position = Vector3(tx, th * 0.48, tz)
				trunk.rotation_degrees = Vector3(rng.randf_range(-4.0, 4.0), 0.0, rng.randf_range(-5.0, 5.0))
				trunk.material = mat_bark
				chunk.add_child(trunk)

				# Multi-tiered thick forest canopy
				for c_idx in range(2):
					var crown = CSGSphere3D.new()
					crown.radius = rng.randf_range(1.9, 3.6)
					crown.position = Vector3(
						tx + rng.randf_range(-0.9, 0.9),
						th * (0.72 + float(c_idx) * 0.22),
						tz + rng.randf_range(-0.9, 0.9)
					)
					crown.scale = Vector3(1.25, 0.85, 1.25)
					crown.material = mat_foliage_1 if (t_idx + c_idx) % 2 == 0 else mat_foliage_2
					chunk.add_child(crown)

				# Roadside undergrowth bushes
				if t_idx < 3:
					var bush = CSGSphere3D.new()
					bush.radius = rng.randf_range(0.8, 1.55)
					bush.position = Vector3(side * rng.randf_range(4.8, 7.2), 0.45, rng.randf_range(-5.2, 5.2))
					bush.scale = Vector3(1.3, 0.72, 1.2)
					bush.material = mat_bush
					chunk.add_child(bush)

			# Roadside boulder
			if i % 2 == 0:
				var rock = CSGSphere3D.new()
				rock.radius = rng.randf_range(0.45, 0.85)
				rock.position = Vector3(side * rng.randf_range(4.9, 6.2), 0.25, rng.randf_range(-4.0, 4.0))
				rock.scale = Vector3(1.4, 0.65, 1.1)
				rock.material = mat_rock
				chunk.add_child(rock)

		# Overhanging eerie jungle branches reaching over road edges
		if i % 3 == 0:
			var side_o = -1.0 if (i % 6 == 0) else 1.0
			var limb = CSGCylinder3D.new()
			limb.radius = 0.20
			limb.height = 5.4
			limb.position = Vector3(side_o * 4.4, 5.4, 0.0)
			limb.rotation_degrees = Vector3(0.0, 0.0, side_o * 64.0)
			limb.material = mat_bark
			chunk.add_child(limb)

			var leaf_clump = CSGSphere3D.new()
			leaf_clump.radius = 2.0
			leaf_clump.position = Vector3(side_o * 2.4, 5.9, 0.0)
			leaf_clump.scale = Vector3(1.5, 0.65, 1.4)
			leaf_clump.material = mat_foliage_2
			chunk.add_child(leaf_clump)

		# Faint firefly orbs in deep jungle
		if i % 2 == 1:
			for ff in range(2):
				var orb = CSGSphere3D.new()
				orb.radius = 0.06
				orb.position = Vector3((-1.0 if ff == 0 else 1.0) * 6.8, rng.randf_range(1.4, 3.2), rng.randf_range(-3.0, 3.0))
				orb.material = mat_firefly
				chunk.add_child(orb)

		# Highway Milestone Marker every 4 chunks ("भानगढ़ 42 KM")
		if i % 4 == 2:
			var post = CSGBox3D.new()
			post.size = Vector3(0.45, 0.95, 0.22)
			post.position = Vector3(-4.95, 0.48, 0.0)
			post.material = _create_mat(Color(0.86, 0.84, 0.78), 0.75)
			chunk.add_child(post)

			var top_cap = CSGBox3D.new()
			top_cap.size = Vector3(0.47, 0.26, 0.24)
			top_cap.position = Vector3(-4.95, 0.84, 0.0)
			top_cap.material = _create_mat(Color(0.88, 0.56, 0.10), 0.6)
			chunk.add_child(top_cap)

# ==============================================================
# 4. HIGH-DETAIL EXPRESS BUS (WINDOWS, BARS, BI-FOLD DOOR, SEATS)
# ==============================================================
func _build_detailed_express_bus() -> void:
	bus_root = Node3D.new()
	bus_root.name = "BhangarhExpressBus"
	add_child(bus_root)

	bus_body = Node3D.new()
	bus_body.name = "BusBody"
	bus_root.add_child(bus_body)

	var mat_red = _create_mat(Color(0.68, 0.12, 0.12), 0.34, 0.22)
	var mat_cream = _create_mat(Color(0.92, 0.84, 0.64), 0.45, 0.08)
	var mat_roof = _create_mat(Color(0.86, 0.82, 0.74), 0.52)
	var mat_iron = _create_mat(Color(0.10, 0.11, 0.13), 0.42, 0.80)
	var mat_chrome = _create_mat(Color(0.82, 0.86, 0.90), 0.18, 0.92)
	var mat_rubber = _create_mat(Color(0.05, 0.05, 0.06), 0.90)
	var mat_floor = _create_noise_pbr_mat(Color(0.14, 0.13, 0.14), 0.15, 3.0, 0.88)
	var mat_aisle = _create_mat(Color(0.22, 0.07, 0.07), 0.85)
	var mat_seat_rex = _create_mat(Color(0.46, 0.10, 0.11), 0.55)
	var mat_seat_trim = _create_mat(Color(0.88, 0.76, 0.54), 0.58)
	var mat_curtain = _create_mat(Color(0.36, 0.08, 0.09), 0.92)
	var mat_glass_clear = _create_mat(Color(0.75, 0.88, 0.96), 0.08, 0.1, Color.BLACK, 0.0, 0.16)
	var mat_glass_tint = _create_mat(Color(0.14, 0.32, 0.26), 0.10, 0.1, Color.BLACK, 0.0, 0.42)
	var mat_hl = _create_mat(Color(1.0, 0.95, 0.78), 0.1, 0.0, Color(1.0, 0.92, 0.68), 4.5)
	var mat_dash_glow = _create_mat(Color(0.18, 0.85, 0.55), 0.2, 0.0, Color(0.22, 0.95, 0.60), 2.5)
	var mat_step_yellow = _create_mat(Color(0.95, 0.76, 0.12), 0.55)

	# --- 1. CHASSIS FLOOR DECK (Cut cleanly at Front-Left Doorway Stairwell!) ---
	# Main rear & center floor (Z: -3.45 .. +5.35)
	var main_floor = CSGBox3D.new()
	main_floor.size = Vector3(2.60, 0.16, 8.85)
	main_floor.position = Vector3(0.0, BUS_FLOOR_Y - 0.08, 0.92)
	main_floor.material = mat_floor
	bus_body.add_child(main_floor)

	# Front cabin right/center deck beside stairwell (X: -0.22 .. +1.30, Z: -5.30 .. -3.45)
	var front_deck = CSGBox3D.new()
	front_deck.size = Vector3(1.52, 0.16, 1.90)
	front_deck.position = Vector3(0.54, BUS_FLOOR_Y - 0.08, -4.38)
	front_deck.material = mat_floor
	bus_body.add_child(front_deck)

	# Red Aisle Runner Carpet
	var aisle = CSGBox3D.new()
	aisle.size = Vector3(0.54, 0.02, 7.6)
	aisle.position = Vector3(0.0, BUS_FLOOR_Y + 0.01, -0.55)
	aisle.material = mat_aisle
	bus_body.add_child(aisle)

	# Exterior Lower Skirts (Below window sill Y = 1.48)
	# Right lower hull (full length)
	var hull_r = CSGBox3D.new()
	hull_r.size = Vector3(0.10, 1.04, 10.72)
	hull_r.position = Vector3(1.30, 0.96, 0.0)
	hull_r.material = mat_red
	bus_body.add_child(hull_r)

	var stripe_r = CSGBox3D.new()
	stripe_r.size = Vector3(0.12, 0.24, 10.74)
	stripe_r.position = Vector3(1.31, 1.24, 0.0)
	stripe_r.material = mat_cream
	bus_body.add_child(stripe_r)

	# Left lower hull (split around doorway Z: -4.55 .. -3.45!)
	var hull_l_main = CSGBox3D.new()
	hull_l_main.size = Vector3(0.10, 1.04, 8.85)
	hull_l_main.position = Vector3(-1.30, 0.96, 0.95)
	hull_l_main.material = mat_red
	bus_body.add_child(hull_l_main)

	var stripe_l_main = CSGBox3D.new()
	stripe_l_main.size = Vector3(0.12, 0.24, 8.86)
	stripe_l_main.position = Vector3(-1.31, 1.24, 0.95)
	stripe_l_main.material = mat_cream
	bus_body.add_child(stripe_l_main)

	var hull_l_front = CSGBox3D.new()
	hull_l_front.size = Vector3(0.10, 1.04, 0.78)
	hull_l_front.position = Vector3(-1.30, 0.96, -4.96)
	hull_l_front.material = mat_red
	bus_body.add_child(hull_l_front)

	# --- 2. DETAILED 3-STEP STAIRWELL + HANDRAILS + ANIMATED BI-FOLD BUS DOOR ---
	# Stairwell pocket (X: -1.30 .. -0.22, Z: -4.55 .. -3.45)
	for st_i in range(3):
		var step_y = 0.36 + float(st_i) * 0.25
		var step_x = -1.16 + float(st_i) * 0.32
		var step = CSGBox3D.new()
		step.size = Vector3(0.36, 0.08, 1.06)
		step.position = Vector3(step_x, step_y, -4.0)
		step.material = mat_floor
		bus_body.add_child(step)

		var nosing = CSGBox3D.new()
		nosing.size = Vector3(0.05, 0.09, 1.06)
		nosing.position = Vector3(step_x - 0.16, step_y + 0.005, -4.0)
		nosing.material = mat_step_yellow
		bus_body.add_child(nosing)

	# Vertical & Angled Doorway Safety Grab Rails
	for rz in [-4.50, -3.52]:
		var rail = CSGCylinder3D.new()
		rail.radius = 0.025
		rail.height = 1.65
		rail.position = Vector3(-1.14, 1.25, rz)
		rail.material = mat_chrome
		bus_body.add_child(rail)

		var inner_rail = CSGCylinder3D.new()
		inner_rail.radius = 0.025
		inner_rail.height = 1.15
		inner_rail.position = Vector3(-0.34, 1.62, rz)
		inner_rail.material = mat_chrome
		bus_body.add_child(inner_rail)

	# Stepwell Courtesy Light
	step_courtesy_light = OmniLight3D.new()
	step_courtesy_light.light_color = Color(1.0, 0.88, 0.58)
	step_courtesy_light.light_energy = 1.2
	step_courtesy_light.omni_range = 3.2
	step_courtesy_light.position = Vector3(-1.05, 2.35, -4.0)
	bus_body.add_child(step_courtesy_light)

	# Doorway Top Header Sill
	var door_hdr = CSGBox3D.new()
	door_hdr.size = Vector3(0.12, 0.56, 1.16)
	door_hdr.position = Vector3(-1.30, 2.86, -4.0)
	door_hdr.material = mat_red
	bus_body.add_child(door_hdr)

	# Bi-Fold Animated Glass & Steel Passenger Door Leaves!
	door_leaf_f = Node3D.new()
	door_leaf_f.name = "BusDoorFrontLeaf"
	door_leaf_f.position = Vector3(-1.31, 0.36, -4.54)
	bus_body.add_child(door_leaf_f)
	_populate_bus_door_leaf(door_leaf_f, 0.52, true, mat_red, mat_rubber, mat_glass_clear, mat_chrome)

	door_leaf_r = Node3D.new()
	door_leaf_r.name = "BusDoorRearLeaf"
	door_leaf_r.position = Vector3(-1.31, 0.36, -3.46)
	bus_body.add_child(door_leaf_r)
	_populate_bus_door_leaf(door_leaf_r, 0.52, false, mat_red, mat_rubber, mat_glass_clear, mat_chrome)

	# --- 3. DETAILED WINDOW BAYS (5 BAYS BOTH SIDES + RUBBER SEALS + 3 SAFETY BARS + CURTAINS) ---
	# Pillars between bays from Z = -3.45 to Z = +5.35
	var pillar_zs = [-5.30, -4.60, -3.40, -1.96, -0.66, 0.64, 1.94, 3.24, 5.30]
	for pz in pillar_zs:
		for sx in [-1.30, 1.30]:
			if sx < 0.0 and is_equal_approx(pz, -4.60):
				pass # Front doorway pillar
			var pil = CSGBox3D.new()
			pil.size = Vector3(0.11, 1.66, 0.16)
			pil.position = Vector3(sx, 2.30, pz)
			pil.material = mat_red if sx < 0 or pz > -5.0 else mat_iron
			bus_body.add_child(pil)

	# Build 5 large sliding window bays per side aligned neatly with seat rows (-2.68, -1.31, -0.01, +1.29, +2.59)
	var bay_spans = [
		[-3.32, -2.04],
		[-1.88, -0.74],
		[-0.58,  0.56],
		[ 0.72,  1.86],
		[ 2.02,  3.16]
	]
	for span in bay_spans:
		var z0: float = span[0]
		var z1: float = span[1]
		var zc: float = (z0 + z1) * 0.5
		var bw: float = z1 - z0
		for side_x in [-1.30, 1.30]:
			# Outer dark rubber gasket frame (top, bottom, front, back)
			var sill = CSGBox3D.new()
			sill.size = Vector3(0.13, 0.05, bw + 0.04)
			sill.position = Vector3(side_x, 1.50, zc)
			sill.material = mat_rubber
			bus_body.add_child(sill)

			var lintel = CSGBox3D.new()
			lintel.size = Vector3(0.13, 0.05, bw + 0.04)
			lintel.position = Vector3(side_x, 2.58, zc)
			lintel.material = mat_rubber
			bus_body.add_child(lintel)

			# Horizontal anodized aluminum transom divider bar
			var transom = CSGBox3D.new()
			transom.size = Vector3(0.12, 0.04, bw)
			transom.position = Vector3(side_x, 2.26, zc)
			transom.material = mat_iron
			bus_body.add_child(transom)

			# Upper green-tinted fixed transom pane
			var up_glass = CSGBox3D.new()
			up_glass.size = Vector3(0.03, 0.28, bw - 0.04)
			up_glass.position = Vector3(side_x, 2.42, zc)
			up_glass.material = mat_glass_tint
			bus_body.add_child(up_glass)

			# Lower clear sliding window panes (left half + right half with center overlap frame)
			var low_glass = CSGBox3D.new()
			low_glass.size = Vector3(0.025, 0.72, bw - 0.04)
			low_glass.position = Vector3(side_x, 1.88, zc)
			low_glass.material = mat_glass_clear
			bus_body.add_child(low_glass)

			var slide_mid = CSGBox3D.new()
			slide_mid.size = Vector3(0.04, 0.72, 0.035)
			slide_mid.position = Vector3(side_x, 1.88, zc)
			slide_mid.material = mat_iron
			bus_body.add_child(slide_mid)

			# 3 Horizontal Brushed-Chrome Indian Bus Window Guard Rods!
			for bar_y in [1.66, 1.81, 1.96]:
				var rod = CSGCylinder3D.new()
				rod.radius = 0.013
				rod.height = bw
				rod.rotation_degrees = Vector3(90.0, 0.0, 0.0)
				rod.position = Vector3(side_x * 0.94, bar_y, zc)
				rod.material = mat_chrome
				bus_body.add_child(rod)

			# Burgundy Window Curtain gathered at pillar edge
			var curt = CSGBox3D.new()
			curt.size = Vector3(0.05, 0.96, 0.16)
			curt.position = Vector3(side_x * 0.93, 2.02, z1 - 0.08)
			curt.material = mat_curtain
			bus_body.add_child(curt)

	# Rear Luggage Window Bay (solid panel between Z = 3.30 .. 5.25 + high window)
	for side_x in [-1.30, 1.30]:
		var rear_side_wall = CSGBox3D.new()
		rear_side_wall.size = Vector3(0.10, 1.66, 1.95)
		rear_side_wall.position = Vector3(side_x, 2.30, 4.30)
		rear_side_wall.material = mat_red
		bus_body.add_child(rear_side_wall)

	# Rear wall + Rear Window
	var rear_lower = CSGBox3D.new()
	rear_lower.size = Vector3(2.68, 1.15, 0.12)
	rear_lower.position = Vector3(0.0, 1.00, 5.34)
	rear_lower.material = mat_red
	bus_body.add_child(rear_lower)

	var rear_upper = CSGBox3D.new()
	rear_upper.size = Vector3(2.68, 0.52, 0.12)
	rear_upper.position = Vector3(0.0, 2.86, 5.34)
	rear_upper.material = mat_red
	bus_body.add_child(rear_upper)

	var rear_glass = CSGBox3D.new()
	rear_glass.size = Vector3(2.15, 0.95, 0.04)
	rear_glass.position = Vector3(0.0, 2.10, 5.34)
	rear_glass.material = mat_glass_tint
	bus_body.add_child(rear_glass)

	# --- 4. ROOF, OVERHEAD LUGGAGE RACKS, GRAB RAILS & CEILING LIGHTS ---
	var roof = CSGBox3D.new()
	roof.size = Vector3(2.70, 0.14, 10.80)
	roof.position = Vector3(0.0, 3.16, 0.0)
	roof.material = mat_roof
	bus_body.add_child(roof)

	# Roof exterior luggage carrier rack
	var rack = CSGBox3D.new()
	rack.size = Vector3(2.25, 0.14, 7.2)
	rack.position = Vector3(0.0, 3.30, 0.8)
	rack.material = mat_iron
	bus_body.add_child(rack)

	# Interior Overhead Luggage Racks (above both window rows)
	for side_x in [-0.88, 0.88]:
		var i_rack = CSGBox3D.new()
		i_rack.size = Vector3(0.62, 0.04, 6.9)
		i_rack.position = Vector3(side_x, 2.48, 0.1)
		i_rack.material = mat_iron
		bus_body.add_child(i_rack)

		var rack_lip = CSGCylinder3D.new()
		rack_lip.radius = 0.015
		rack_lip.height = 6.9
		rack_lip.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		rack_lip.position = Vector3(side_x * 0.65, 2.52, 0.1)
		rack_lip.material = mat_chrome
		bus_body.add_child(rack_lip)

	# Colorful bags/backpacks stored on overhead luggage racks!
	var bag_specs = [
		[Vector3(-0.88, 2.66, -0.55), Color(0.48, 0.16, 0.16)], # Sahil's bag
		[Vector3(-0.88, 2.66, -1.35), Color(0.16, 0.38, 0.24)], # Aashu's bag
		[Vector3(-0.88, 2.66,  0.15), Color(0.16, 0.28, 0.56)], # Player's bag
		[Vector3( 0.88, 2.66, -1.60), Color(0.52, 0.42, 0.16)],
		[Vector3( 0.88, 2.66,  0.90), Color(0.35, 0.22, 0.42)],
		[Vector3(-0.88, 2.66,  1.60), Color(0.28, 0.25, 0.22)]
	]
	for bs in bag_specs:
		var bag_m = CSGBox3D.new()
		bag_m.size = Vector3(0.42, 0.28, 0.56)
		bag_m.position = bs[0]
		bag_m.material = _create_mat(bs[1], 0.82)
		bus_body.add_child(bag_m)

	# Center Ceiling Grab Rail + Hanging Straps + 4 Dome Lights
	var center_rail = CSGCylinder3D.new()
	center_rail.radius = 0.018
	center_rail.height = 7.2
	center_rail.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	center_rail.position = Vector3(0.0, 2.86, -0.3)
	center_rail.material = mat_chrome
	bus_body.add_child(center_rail)

	for sz in [-2.6, -1.3, 0.0, 1.3, 2.6]:
		var strap = CSGBox3D.new()
		strap.size = Vector3(0.04, 0.22, 0.02)
		strap.position = Vector3(0.0, 2.74, sz)
		strap.material = mat_rubber
		bus_body.add_child(strap)

	for lz in [-3.4, -1.2, 1.0, 3.2]:
		var fixture = CSGBox3D.new()
		fixture.size = Vector3(0.32, 0.05, 0.16)
		fixture.position = Vector3(0.0, 3.06, lz)
		fixture.material = _create_mat(Color(1.0, 0.90, 0.68), 0.2, 0.0, Color(1.0, 0.86, 0.55), 2.4)
		bus_body.add_child(fixture)

		var ol = OmniLight3D.new()
		ol.light_color = Color(1.0, 0.86, 0.60)
		ol.light_energy = 1.05
		ol.omni_range = 4.6
		ol.position = Vector3(0.0, 2.88, lz)
		bus_body.add_child(ol)
		interior_lights.append(ol)

	# --- 5. FRONT NOSE, HOOD (Hinged for Breakdown Smoke!), WINDSHIELD & DRIVER CABIN ---
	# Right-side window beside Driver
	var drv_glass = CSGBox3D.new()
	drv_glass.size = Vector3(0.03, 0.98, 1.75)
	drv_glass.position = Vector3(1.30, 2.02, -4.32)
	drv_glass.material = mat_glass_clear
	bus_body.add_child(drv_glass)

	# Front Windshield Header & Route Display ("भानगढ़ / अलवर एक्सप्रेस")
	var hdr_front = CSGBox3D.new()
	hdr_front.size = Vector3(2.68, 0.52, 0.14)
	hdr_front.position = Vector3(0.0, 2.86, -5.32)
	hdr_front.material = mat_red
	bus_body.add_child(hdr_front)

	var route_box = CSGBox3D.new()
	route_box.size = Vector3(1.85, 0.30, 0.06)
	route_box.position = Vector3(0.0, 2.86, -5.40)
	route_box.material = _create_mat(Color(0.06, 0.03, 0.02), 0.5)
	bus_body.add_child(route_box)

	var route_lbl = Label3D.new()
	route_lbl.text = "🚌 भानगढ़ / अलवर एक्सप्रेस"
	route_lbl.font_size = 20
	route_lbl.modulate = Color(1.0, 0.84, 0.28)
	route_lbl.position = Vector3(0.0, 2.86, -5.44)
	route_lbl.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	bus_body.add_child(route_lbl)

	# Split Front Windshield + Center Divider + Twin Wipers
	var ws_glass = CSGBox3D.new()
	ws_glass.size = Vector3(2.38, 1.12, 0.04)
	ws_glass.position = Vector3(0.0, 2.04, -5.32)
	ws_glass.material = mat_glass_clear
	bus_body.add_child(ws_glass)

	var ws_div = CSGBox3D.new()
	ws_div.size = Vector3(0.06, 1.16, 0.08)
	ws_div.position = Vector3(0.0, 2.04, -5.32)
	ws_div.material = mat_rubber
	bus_body.add_child(ws_div)

	var shubh_lbl = Label3D.new()
	shubh_lbl.text = "🔱 शुभ लाभ • भानगढ़ एक्सप्रेस"
	shubh_lbl.font_size = 15
	shubh_lbl.modulate = Color(1.0, 0.78, 0.24)
	shubh_lbl.position = Vector3(0.0, 2.54, -5.22)
	bus_body.add_child(shubh_lbl)

	# Front Lower Engine Nose & Hinged Hood (opens on breakdown!)
	var front_apron = CSGBox3D.new()
	front_apron.size = Vector3(2.68, 0.72, 0.20)
	front_apron.position = Vector3(0.0, 0.82, -5.32)
	front_apron.material = mat_red
	bus_body.add_child(front_apron)

	var grille = CSGBox3D.new()
	grille.size = Vector3(1.55, 0.42, 0.06)
	grille.position = Vector3(0.0, 0.86, -5.43)
	grille.material = mat_iron
	bus_body.add_child(grille)

	var bumper = CSGBox3D.new()
	bumper.size = Vector3(2.74, 0.22, 0.26)
	bumper.position = Vector3(0.0, 0.42, -5.40)
	bumper.material = mat_chrome
	bus_body.add_child(bumper)

	# Hinged Front Engine Hood Panel
	hood_pivot = Node3D.new()
	hood_pivot.name = "FrontHoodPivot"
	hood_pivot.position = Vector3(0.0, 1.48, -5.25)
	bus_body.add_child(hood_pivot)

	var hood_lid = CSGBox3D.new()
	hood_lid.size = Vector3(2.58, 0.34, 0.22)
	hood_lid.position = Vector3(0.0, -0.16, -0.10)
	hood_lid.material = mat_cream
	hood_pivot.add_child(hood_lid)

	# Dashboard Console + Speedometer + Steering Wheel (Right side +X)
	var dash = CSGBox3D.new()
	dash.size = Vector3(2.44, 0.46, 0.56)
	dash.position = Vector3(0.0, BUS_FLOOR_Y + 0.58, -4.98)
	dash.material = mat_iron
	bus_body.add_child(dash)

	var cluster = CSGBox3D.new()
	cluster.size = Vector3(0.46, 0.16, 0.05)
	cluster.position = Vector3(0.74, BUS_FLOOR_Y + 0.82, -4.76)
	cluster.rotation_degrees = Vector3(-25.0, 0.0, 0.0)
	cluster.material = mat_dash_glow
	bus_body.add_child(cluster)

	var steer_col = CSGCylinder3D.new()
	steer_col.radius = 0.03
	steer_col.height = 0.58
	steer_col.position = Vector3(0.74, BUS_FLOOR_Y + 0.72, -4.64)
	steer_col.rotation_degrees = Vector3(40.0, 0.0, 0.0)
	steer_col.material = mat_iron
	bus_body.add_child(steer_col)

	steering_wheel = Node3D.new()
	steering_wheel.position = Vector3(0.74, BUS_FLOOR_Y + 0.94, -4.46)
	steering_wheel.rotation_degrees = Vector3(40.0, 0.0, 0.0)
	bus_body.add_child(steering_wheel)

	var rim = CSGCylinder3D.new()
	rim.radius = 0.24
	rim.height = 0.035
	rim.material = mat_rubber
	steering_wheel.add_child(rim)

	var gear_stick = CSGCylinder3D.new()
	gear_stick.radius = 0.018
	gear_stick.height = 0.55
	gear_stick.position = Vector3(0.36, BUS_FLOOR_Y + 0.32, -4.48)
	gear_stick.rotation_degrees = Vector3(-12.0, 0.0, 0.0)
	gear_stick.material = mat_chrome
	bus_body.add_child(gear_stick)

	# --- 6. HEADLIGHTS, HAZARDS, WHEELS & SMOKE PARTICLES ---
	for hx in [-0.98, 0.98]:
		var hl = CSGSphere3D.new()
		hl.radius = 0.14
		hl.position = Vector3(hx, 0.78, -5.42)
		hl.material = mat_hl
		bus_body.add_child(hl)

		var spot = SpotLight3D.new()
		spot.light_color = Color(1.0, 0.92, 0.74)
		spot.light_energy = 8.0
		spot.spot_range = 42.0
		spot.spot_angle = 36.0
		spot.position = Vector3(hx, 0.85, -5.46)
		spot.rotation_degrees = Vector3(-6.0, 0.0, 0.0)
		bus_body.add_child(spot)
		headlight_spots.append(spot)

		# Amber Emergency Hazard Indicators (Front & Rear corners)
		for hz in [-5.42, 5.38]:
			var h_box = CSGBox3D.new()
			h_box.size = Vector3(0.18, 0.12, 0.08)
			h_box.position = Vector3(hx * 1.15, 0.78 if hz < 0 else 1.05, hz)
			h_box.material = _create_mat(Color(0.35, 0.15, 0.02), 0.3)
			bus_body.add_child(h_box)
			hazard_meshes.append(h_box)

		var h_light = OmniLight3D.new()
		h_light.light_color = Color(1.0, 0.45, 0.05)
		h_light.light_energy = 0.0
		h_light.omni_range = 9.0
		h_light.position = Vector3(hx * 1.25, 0.95, -5.6)
		bus_body.add_child(h_light)
		hazard_lights.append(h_light)

	# 4 Rolling Bus Wheels (MeshInstance3D rotated smoothly while driving)
	var mat_tire = _create_mat(Color(0.06, 0.06, 0.07), 0.9)
	for wx in [-1.18, 1.18]:
		for wz in [-3.15, 3.05]:
			var w_mesh = MeshInstance3D.new()
			var cyl = CylinderMesh.new()
			cyl.top_radius = 0.48
			cyl.bottom_radius = 0.48
			cyl.height = 0.28
			w_mesh.mesh = cyl
			w_mesh.position = Vector3(wx, 0.48, wz)
			w_mesh.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			w_mesh.material_override = mat_tire
			bus_root.add_child(w_mesh)
			wheel_meshes.append(w_mesh)

	# Radiator Smoke Puffs (shown on Breakdown!)
	var mat_smoke = _create_mat(Color(0.75, 0.78, 0.82), 0.95, 0.0, Color.BLACK, 0.0, 0.52)
	for sp_i in range(10):
		var puff = CSGSphere3D.new()
		puff.radius = 0.26
		puff.position = Vector3(randf_range(-0.35, 0.35), 1.35, -5.55)
		puff.material = mat_smoke
		puff.visible = false
		bus_root.add_child(puff)
		smoke_puffs.append({
			"node": puff,
			"t": float(sp_i) * 0.28,
			"ox": randf_range(-0.35, 0.35)
		})

	# --- 7. BUILD ALL CUSHIONED 2x2 REXINE BUS SEATS + DRIVER SEAT ---
	# Driver seat at (+0.74, -4.25)
	_build_bus_seat(Vector3(0.74, BUS_FLOOR_Y, -4.25), mat_seat_rex, mat_seat_trim, mat_chrome)

	var row_zs = [-2.68, -1.31, -0.01, 1.29, 2.59]
	for rz in row_zs:
		for sx in [-0.84, -0.36, 0.36, 0.84]:
			_build_bus_seat(Vector3(sx, BUS_FLOOR_Y, rz), mat_seat_rex, mat_seat_trim, mat_chrome)

func _populate_bus_door_leaf(parent: Node3D, width: float, is_front: bool, mat_frame: Material, mat_rubber: Material, mat_glass: Material, mat_chrome: Material) -> void:
	var dir = 1.0 if is_front else -1.0
	var cx = dir * (width * 0.5)

	var outer = CSGBox3D.new()
	outer.size = Vector3(0.06, 2.22, width)
	outer.position = Vector3(0.0, 1.11, cx)
	outer.material = mat_frame
	parent.add_child(outer)

	# Hollow out glass look via protruding rubber trim + twin clear glass panes!
	for gy in [0.64, 1.56]:
		var gasket = CSGBox3D.new()
		gasket.size = Vector3(0.08, 0.72, width - 0.10)
		gasket.position = Vector3(0.0, gy, cx)
		gasket.material = mat_rubber
		parent.add_child(gasket)

		var pane = CSGBox3D.new()
		pane.size = Vector3(0.09, 0.64, width - 0.16)
		pane.position = Vector3(0.0, gy, cx)
		pane.material = mat_glass
		parent.add_child(pane)

	var handle = CSGCylinder3D.new()
	handle.radius = 0.014
	handle.height = 0.42
	handle.position = Vector3(0.06, 1.15, dir * (width - 0.08))
	handle.material = mat_chrome
	parent.add_child(handle)

func _build_bus_seat(pos: Vector3, mat_rex: Material, mat_trim: Material, mat_chrome: Material) -> void:
	var seat = Node3D.new()
	seat.position = pos
	bus_body.add_child(seat)

	# Pedestal frame legs
	var ped = CSGBox3D.new()
	ped.size = Vector3(0.32, 0.36, 0.34)
	ped.position = Vector3(0.0, 0.18, 0.04)
	ped.material = _create_mat(Color(0.14, 0.14, 0.16), 0.5, 0.7)
	seat.add_child(ped)

	# Padded cushion (TOP at Y = +0.46 relative to BUS_FLOOR_Y!)
	var cush = CSGBox3D.new()
	cush.size = Vector3(0.44, 0.14, 0.44)
	cush.position = Vector3(0.0, 0.39, 0.0)
	cush.material = mat_rex
	seat.add_child(cush)

	# Reclined cushioned high-back backrest (+Z rear side)
	var back = CSGBox3D.new()
	back.size = Vector3(0.43, 0.68, 0.12)
	back.position = Vector3(0.0, 0.76, 0.20)
	back.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
	back.material = mat_rex
	seat.add_child(back)

	# Cream headrest piping + stainless grab handle on back
	var head_p = CSGBox3D.new()
	head_p.size = Vector3(0.40, 0.16, 0.13)
	head_p.position = Vector3(0.0, 1.04, 0.22)
	head_p.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
	head_p.material = mat_trim
	seat.add_child(head_p)

	var grab = CSGCylinder3D.new()
	grab.radius = 0.012
	grab.height = 0.32
	grab.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	grab.position = Vector3(0.0, 1.12, 0.28)
	grab.material = mat_chrome
	seat.add_child(grab)

func _set_bus_door_open(open: bool) -> void:
	var tw = create_tween()
	tw.set_parallel(true)
	if door_leaf_f:
		tw.tween_property(door_leaf_f, "rotation_degrees:y", -105.0 if open else 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	if door_leaf_r:
		tw.tween_property(door_leaf_r, "rotation_degrees:y", 105.0 if open else 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	if audio_door and audio_door.stream:
		audio_door.play()

# ==============================================================
# 5. CHARACTER MODELS (PROPERLY SEATED & STANDING RIGS)
# ==============================================================
func _build_characters() -> void:
	# --- A. SEATED CAST (Inside Bus_Body so they bob gently with the bus!) ---
	# Model faces +Z in local coords -> rotation.y = PI faces -Z (front of bus!)
	seated_player = _build_person_model("player", true)
	seated_player.position = Vector3(-0.84, BUS_FLOOR_Y, -0.01)
	seated_player.rotation.y = PI
	bus_body.add_child(seated_player)

	seated_sahil = _build_person_model("sahil", true)
	seated_sahil.position = Vector3(-0.36, BUS_FLOOR_Y, -0.01)
	seated_sahil.rotation.y = PI
	bus_body.add_child(seated_sahil)

	seated_aashu = _build_person_model("aashu", true)
	seated_aashu.position = Vector3(-0.84, BUS_FLOOR_Y, -1.31)
	seated_aashu.rotation.y = PI
	bus_body.add_child(seated_aashu)

	seated_driver = _build_person_model("driver", true)
	seated_driver.position = Vector3(0.74, BUS_FLOOR_Y, -4.25)
	seated_driver.rotation.y = PI
	bus_body.add_child(seated_driver)

	# 5 Fellow Seated Passengers
	var pax_spots = [
		[Vector3(0.84, BUS_FLOOR_Y, -2.68), "pax1"],
		[Vector3(0.36, BUS_FLOOR_Y, -2.68), "pax2"],
		[Vector3(0.84, BUS_FLOOR_Y, -1.31), "pax3"],
		[Vector3(0.84, BUS_FLOOR_Y, -0.01), "pax4"],
		[Vector3(-0.84, BUS_FLOOR_Y, 1.29), "pax5"],
		[Vector3(0.84, BUS_FLOOR_Y, 2.59), "pax6"]
	]
	for ps in pax_spots:
		var pn = _build_person_model(ps[1], true)
		pn.position = ps[0]
		pn.rotation.y = PI
		bus_body.add_child(pn)
		seated_passengers.append(pn)

	# Camera Pivot starts in Player's Window Seat Head Position (First-Person Seat POV!)
	player_root = Node3D.new()
	player_root.name = "PlayerRoot"
	player_root.position = Vector3(-0.84, BUS_FLOOR_Y, -0.01)
	add_child(player_root)

	cam_pivot = Node3D.new()
	cam_pivot.name = "CameraPivot"
	cam_pivot.position = Vector3(0.0, 1.20, 0.0)
	player_root.add_child(cam_pivot)

	cam = Camera3D.new()
	cam.current = true
	cam.fov = 72.0
	cam_pivot.add_child(cam)

	player_flashlight = SpotLight3D.new()
	player_flashlight.light_color = Color(1.0, 0.96, 0.85)
	player_flashlight.light_energy = 5.5
	player_flashlight.spot_range = 28.0
	player_flashlight.spot_angle = 32.0
	player_flashlight.visible = false
	cam.add_child(player_flashlight)

	player_visual = _build_person_model("player", false)
	player_visual.rotation.y = PI
	player_visual.visible = false
	player_root.add_child(player_visual)

	# --- B. STANDING CAST OUTSIDE BUS (Shown after Breakdown Disembark!) ---
	standing_driver = _build_person_model("driver", false)
	standing_driver.position = pos_driver_out
	standing_driver.rotation.y = 0.2
	standing_driver.visible = false
	add_child(standing_driver)

	var out_pax_pos = [
		[Vector3(-3.35, 0.0, -1.55), 0.7],
		[Vector3(-3.95, 0.0, -0.75), 1.0],
		[Vector3(-3.65, 0.0,  0.45), 1.3],
		[Vector3(-4.20, 0.0,  1.45), 0.8],
		[Vector3(-3.25, 0.0,  2.35), 1.2]
	]
	for op in out_pax_pos:
		var idx = standing_passengers.size() + 1
		var sp = _build_person_model("pax%d" % idx, false)
		sp.position = op[0]
		sp.rotation.y = op[1]
		sp.visible = false
		add_child(sp)
		standing_passengers.append(sp)

	standing_sahil = _build_person_model("sahil", false)
	standing_sahil.position = pos_friends_gather + Vector3(-0.7, 0.0, 0.3)
	standing_sahil.rotation.y = 0.35
	standing_sahil.visible = false
	add_child(standing_sahil)

	standing_aashu = _build_person_model("aashu", false)
	standing_aashu.position = pos_friends_gather + Vector3(0.8, 0.0, 0.2)
	standing_aashu.rotation.y = -0.35
	standing_aashu.visible = false
	add_child(standing_aashu)

	standing_daksh = _build_person_model("daksh", false)
	standing_daksh.position = Vector3(1.5, 0.0, -7.2)
	standing_daksh.visible = false
	add_child(standing_daksh)

	# Heavy-duty Spare Battery carried by Daksh when handing to Driver!
	daksh_hand_battery = _create_battery_mesh()
	daksh_hand_battery.position = Vector3(0.0, 0.92, 0.42)
	daksh_hand_battery.visible = false
	standing_daksh.add_child(daksh_hand_battery)

	dikki_beacon = CSGCylinder3D.new()
	dikki_beacon.radius = 0.36
	dikki_beacon.height = 4.2
	dikki_beacon.visible = false
	dikki_beacon.material = _create_mat(Color(1.0, 0.55, 0.16), 0.3, 0.0, Color(1.0, 0.45, 0.14), 2.6, 0.28)
	add_child(dikki_beacon)

	standing_shivam = _build_person_model("shivam", false)
	standing_shivam.position = Vector3(3.3, 0.0, -7.2)
	standing_shivam.visible = false
	add_child(standing_shivam)

	friends_beacon = CSGCylinder3D.new()
	friends_beacon.radius = 0.45
	friends_beacon.height = 5.0
	friends_beacon.position = pos_friends_gather + Vector3(0.0, 2.5, 0.0)
	friends_beacon.material = _create_mat(Color(1.0, 0.42, 0.18), 0.3, 0.0, Color(1.0, 0.35, 0.14), 2.5, 0.28)
	friends_beacon.visible = false
	add_child(friends_beacon)

	_build_rescue_car()

func _build_rescue_car() -> void:
	daksh_car = Node3D.new()
	daksh_car.name = "DakshShivamRescueCar"
	daksh_car.position = Vector3(2.45, 0.0, 56.0)
	daksh_car.visible = false
	add_child(daksh_car)

	var mat_car = _create_mat(Color(0.08, 0.16, 0.28), 0.24, 0.65)
	var mat_cladding = _create_mat(Color(0.07, 0.07, 0.08), 0.72, 0.15)
	var mat_glass = _create_mat(Color(0.14, 0.24, 0.34), 0.08, 0.15, Color.BLACK, 0.0, 0.22)
	var mat_chrome = _create_mat(Color(0.86, 0.89, 0.94), 0.16, 0.92)
	var mat_seat_tan = _create_mat(Color(0.32, 0.18, 0.12), 0.62)
	var mat_hl = _create_mat(Color(1.0, 0.97, 0.86), 0.1, 0.0, Color(1.0, 0.94, 0.78), 5.5)
	var mat_fog = _create_mat(Color(1.0, 0.84, 0.45), 0.15, 0.0, Color(1.0, 0.80, 0.38), 3.2)
	var mat_tl = _create_mat(Color(0.95, 0.12, 0.10), 0.2, 0.0, Color(1.0, 0.15, 0.12), 3.0)
	var mat_tire = _create_mat(Color(0.055, 0.055, 0.065), 0.92)
	var mat_dash = _create_mat(Color(0.12, 0.78, 0.56), 0.2, 0.0, Color(0.15, 0.92, 0.62), 2.2)

	# --- 1. CHASSIS FLOOR PAN, HOOD, REAR CARGO & WHEEL ARCH CLADDING ---
	# Interior cabin floor pan
	var floor_pan = CSGBox3D.new()
	floor_pan.size = Vector3(1.86, 0.12, 2.55)
	floor_pan.position = Vector3(0.0, 0.34, 0.28)
	floor_pan.material = mat_cladding
	daksh_car.add_child(floor_pan)

	# Sculpted Front Hood Engine Bay (Z: -2.28 .. -0.96)
	var engine_bay = CSGBox3D.new()
	engine_bay.size = Vector3(1.90, 0.66, 1.32)
	engine_bay.position = Vector3(0.0, 0.69, -1.62)
	engine_bay.material = mat_car
	daksh_car.add_child(engine_bay)

	var hood_crest = CSGBox3D.new()
	hood_crest.size = Vector3(1.12, 0.07, 1.18)
	hood_crest.position = Vector3(0.0, 1.04, -1.60)
	hood_crest.material = mat_car
	daksh_car.add_child(hood_crest)

	# Hollow Openable Rear Boot (Dikki) Cavity (Z: +1.18 .. +2.24)
	var boot_floor = CSGBox3D.new()
	boot_floor.size = Vector3(1.66, 0.12, 1.12)
	boot_floor.position = Vector3(0.0, 0.54, 1.66)
	boot_floor.material = mat_cladding
	daksh_car.add_child(boot_floor)

	var boot_sill = CSGBox3D.new()
	boot_sill.size = Vector3(1.92, 0.24, 0.18)
	boot_sill.position = Vector3(0.0, 0.48, 2.18)
	boot_sill.material = mat_cladding
	daksh_car.add_child(boot_sill)

	for sx in [-0.86, 0.86]:
		var boot_wall = CSGBox3D.new()
		boot_wall.size = Vector3(0.18, 0.68, 1.56)
		boot_wall.position = Vector3(sx, 0.72, 1.44)
		boot_wall.material = mat_car
		daksh_car.add_child(boot_wall)

	# 3D Heavy-Duty Spare Battery sitting inside the SUV Dikki!
	car_spare_battery = _create_battery_mesh()
	car_spare_battery.position = Vector3(0.0, 0.62, 1.72)
	daksh_car.add_child(car_spare_battery)

	car_boot_light = OmniLight3D.new()
	car_boot_light.light_color = Color(1.0, 0.82, 0.45)
	car_boot_light.light_energy = 0.0
	car_boot_light.omni_range = 3.6
	car_boot_light.position = Vector3(0.0, 1.38, 1.85)
	daksh_car.add_child(car_boot_light)

	# Door Sill Rockers + Chrome Running Footboards (Left & Right)
	for sx in [-1.0, 1.0]:
		var footboard = CSGBox3D.new()
		footboard.size = Vector3(0.18, 0.06, 2.25)
		footboard.position = Vector3(sx * 1.02, 0.32, 0.20)
		footboard.material = mat_chrome
		daksh_car.add_child(footboard)

		var rear_quarter = CSGBox3D.new()
		rear_quarter.size = Vector3(0.08, 0.56, 1.45)
		rear_quarter.position = Vector3(sx * 0.90, 1.28, 1.46)
		rear_quarter.material = mat_car
		daksh_car.add_child(rear_quarter)

		# Rear Quarter Side Glass
		var q_win = CSGBox3D.new()
		q_win.size = Vector3(0.10, 0.38, 0.98)
		q_win.position = Vector3(sx * 0.90, 1.32, 1.44)
		q_win.material = mat_glass
		daksh_car.add_child(q_win)

		# Front & Rear Flared Wheel Arch Fenders
		for wz in [-1.42, 1.38]:
			var arch = CSGBox3D.new()
			arch.size = Vector3(0.14, 0.24, 0.88)
			arch.position = Vector3(sx * 0.96, 0.68, wz)
			arch.material = mat_cladding
			daksh_car.add_child(arch)

	# --- 2. ROOF, EXPEDITION RACK, OFF-ROAD LED LIGHT BAR & WINDSHIELDS ---
	var roof = CSGBox3D.new()
	roof.size = Vector3(1.78, 0.09, 2.75)
	roof.position = Vector3(0.0, 1.60, 0.56)
	roof.material = mat_car
	daksh_car.add_child(roof)

	# A-Pillars & B-Pillars & C-Pillars
	for sx in [-0.86, 0.86]:
		var a_pil = CSGBox3D.new()
		a_pil.size = Vector3(0.08, 0.64, 0.08)
		a_pil.position = Vector3(sx, 1.30, -0.82)
		a_pil.rotation_degrees = Vector3(-28.0, 0.0, 0.0)
		a_pil.material = mat_cladding
		daksh_car.add_child(a_pil)

		var b_pil = CSGBox3D.new()
		b_pil.size = Vector3(0.09, 0.62, 0.11)
		b_pil.position = Vector3(sx * 1.05, 1.29, 0.56)
		b_pil.material = mat_cladding
		daksh_car.add_child(b_pil)

		var roof_rail = CSGCylinder3D.new()
		roof_rail.radius = 0.025
		roof_rail.height = 2.45
		roof_rail.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		roof_rail.position = Vector3(sx * 0.84, 1.68, 0.60)
		roof_rail.material = mat_chrome
		daksh_car.add_child(roof_rail)

	# Off-Road Roof Light Bar (glowing forward!)
	var lightbar_housing = CSGBox3D.new()
	lightbar_housing.size = Vector3(1.36, 0.08, 0.10)
	lightbar_housing.position = Vector3(0.0, 1.68, -0.68)
	lightbar_housing.material = mat_cladding
	daksh_car.add_child(lightbar_housing)

	var lightbar_led = CSGBox3D.new()
	lightbar_led.size = Vector3(1.24, 0.05, 0.04)
	lightbar_led.position = Vector3(0.0, 1.68, -0.73)
	lightbar_led.material = mat_hl
	daksh_car.add_child(lightbar_led)

	# Angled Windshield + Wipers + Rear Tailgate Glass + Spare Tire
	var windshield = CSGBox3D.new()
	windshield.size = Vector3(1.66, 0.60, 0.05)
	windshield.position = Vector3(0.0, 1.29, -0.84)
	windshield.rotation_degrees = Vector3(-28.0, 0.0, 0.0)
	windshield.material = mat_glass
	daksh_car.add_child(windshield)

	# Hinged Openable Rear Tailgate / Dikki Door (Lifts UPWARD & OUTWARD!)
	car_boot_pivot = Node3D.new()
	car_boot_pivot.name = "CarBootPivot"
	car_boot_pivot.position = Vector3(0.0, 1.58, 2.22)
	daksh_car.add_child(car_boot_pivot)

	var rear_panel_low = CSGBox3D.new()
	rear_panel_low.size = Vector3(1.74, 0.56, 0.10)
	rear_panel_low.position = Vector3(0.0, -0.78, 0.0)
	rear_panel_low.material = mat_car
	car_boot_pivot.add_child(rear_panel_low)

	var rear_glass = CSGBox3D.new()
	rear_glass.size = Vector3(1.56, 0.46, 0.06)
	rear_glass.position = Vector3(0.0, -0.26, 0.0)
	rear_glass.material = mat_glass
	car_boot_pivot.add_child(rear_glass)

	var boot_frame_top = CSGBox3D.new()
	boot_frame_top.size = Vector3(1.74, 0.08, 0.10)
	boot_frame_top.position = Vector3(0.0, -0.02, 0.0)
	boot_frame_top.material = mat_car
	car_boot_pivot.add_child(boot_frame_top)

	var spare_tire = CSGCylinder3D.new()
	spare_tire.radius = 0.34
	spare_tire.height = 0.22
	spare_tire.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	spare_tire.position = Vector3(0.0, -0.68, 0.14)
	spare_tire.material = mat_tire
	car_boot_pivot.add_child(spare_tire)

	var spare_hub = CSGCylinder3D.new()
	spare_hub.radius = 0.20
	spare_hub.height = 0.24
	spare_hub.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	spare_hub.position = Vector3(0.0, -0.68, 0.14)
	spare_hub.material = mat_chrome
	car_boot_pivot.add_child(spare_hub)

	# --- 3. INTERIOR CABIN: DASHBOARD, STEERING, SEATS & SEATED DAKSH + SHIVAM ---
	var dash = CSGBox3D.new()
	dash.size = Vector3(1.74, 0.38, 0.42)
	dash.position = Vector3(0.0, 0.78, -0.78)
	dash.material = mat_cladding
	daksh_car.add_child(dash)

	var cluster = CSGBox3D.new()
	cluster.size = Vector3(0.36, 0.14, 0.05)
	cluster.position = Vector3(0.44, 0.94, -0.60)
	cluster.material = mat_dash
	daksh_car.add_child(cluster)

	var steer = CSGCylinder3D.new()
	steer.radius = 0.18
	steer.height = 0.03
	steer.rotation_degrees = Vector3(62.0, 0.0, 0.0)
	steer.position = Vector3(0.44, 0.92, -0.50)
	steer.material = mat_cladding
	daksh_car.add_child(steer)

	var console = CSGBox3D.new()
	console.size = Vector3(0.24, 0.28, 0.95)
	console.position = Vector3(0.0, 0.50, -0.18)
	console.material = mat_cladding
	daksh_car.add_child(console)

	# 2 Front Bucket Seats + Rear Bench Seat
	for sx in [-0.44, 0.44]:
		var s_base = CSGBox3D.new()
		s_base.size = Vector3(0.46, 0.14, 0.46)
		s_base.position = Vector3(sx, 0.54, -0.16)
		s_base.material = mat_seat_tan
		daksh_car.add_child(s_base)

		var s_back = CSGBox3D.new()
		s_back.size = Vector3(0.44, 0.60, 0.12)
		s_back.position = Vector3(sx, 0.86, 0.06)
		s_back.rotation_degrees = Vector3(-10.0, 0.0, 0.0)
		s_back.material = mat_seat_tan
		daksh_car.add_child(s_back)

	var r_bench = CSGBox3D.new()
	r_bench.size = Vector3(1.48, 0.16, 0.48)
	r_bench.position = Vector3(0.0, 0.54, 0.88)
	r_bench.material = mat_seat_tan
	daksh_car.add_child(r_bench)

	var r_back = CSGBox3D.new()
	r_back.size = Vector3(1.48, 0.56, 0.14)
	r_back.position = Vector3(0.0, 0.84, 1.12)
	r_back.material = mat_seat_tan
	daksh_car.add_child(r_back)

	# Seated Daksh (Driver Right Seat +0.44) & Shivam (Passenger Left Seat -0.44) inside car!
	car_seated_daksh = _build_person_model("daksh", true)
	car_seated_daksh.scale = Vector3(0.90, 0.90, 0.90)
	car_seated_daksh.position = Vector3(0.44, 0.18, -0.16)
	car_seated_daksh.rotation.y = PI
	daksh_car.add_child(car_seated_daksh)

	car_seated_shivam = _build_person_model("shivam", true)
	car_seated_shivam.scale = Vector3(0.90, 0.90, 0.90)
	car_seated_shivam.position = Vector3(-0.44, 0.18, -0.16)
	car_seated_shivam.rotation.y = PI
	daksh_car.add_child(car_seated_shivam)

	# --- 4. DETAILED FRAMED GLASS OPENING DOORS (WITH MIRRORS & HANDLES) ---
	car_door_l_pivot = Node3D.new()
	car_door_l_pivot.position = Vector3(-0.94, 0.36, -0.78)
	daksh_car.add_child(car_door_l_pivot)
	_populate_car_door(car_door_l_pivot, -1.0, mat_car, mat_cladding, mat_glass, mat_chrome)

	car_door_r_pivot = Node3D.new()
	car_door_r_pivot.position = Vector3(0.94, 0.36, -0.78)
	daksh_car.add_child(car_door_r_pivot)
	_populate_car_door(car_door_r_pivot, 1.0, mat_car, mat_cladding, mat_glass, mat_chrome)

	# --- 5. FRONT GRILLE, BUMPERS, SKID PLATE, NUMBER PLATE, LIGHTS & ALLOY WHEELS ---
	var f_bumper = CSGBox3D.new()
	f_bumper.size = Vector3(1.96, 0.24, 0.24)
	f_bumper.position = Vector3(0.0, 0.42, -2.26)
	f_bumper.material = mat_cladding
	daksh_car.add_child(f_bumper)

	var skid_plate = CSGBox3D.new()
	skid_plate.size = Vector3(1.18, 0.14, 0.08)
	skid_plate.position = Vector3(0.0, 0.35, -2.35)
	skid_plate.material = mat_chrome
	daksh_car.add_child(skid_plate)

	var plate_bg = CSGBox3D.new()
	plate_bg.size = Vector3(0.54, 0.14, 0.04)
	plate_bg.position = Vector3(0.0, 0.46, -2.38)
	plate_bg.material = _create_mat(Color(0.96, 0.96, 0.94), 0.4)
	daksh_car.add_child(plate_bg)

	var plate_lbl = Label3D.new()
	plate_lbl.text = "MP-46 CR 0707"
	plate_lbl.font_size = 11
	plate_lbl.modulate = Color(0.05, 0.05, 0.08)
	plate_lbl.position = Vector3(0.0, 0.46, -2.41)
	plate_lbl.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	daksh_car.add_child(plate_lbl)

	# Chrome Vertical Slat Grille
	var grille_bg = CSGBox3D.new()
	grille_bg.size = Vector3(1.16, 0.32, 0.06)
	grille_bg.position = Vector3(0.0, 0.78, -2.28)
	grille_bg.material = mat_cladding
	daksh_car.add_child(grille_bg)

	for gx in [-0.46, -0.28, -0.10, 0.10, 0.28, 0.46]:
		var slat = CSGBox3D.new()
		slat.size = Vector3(0.05, 0.28, 0.08)
		slat.position = Vector3(gx, 0.78, -2.29)
		slat.material = mat_chrome
		daksh_car.add_child(slat)

	car_headlight_spots.clear()
	for bx in [-0.74, 0.74]:
		# Projector Headlight Housing
		var hl = CSGBox3D.new()
		hl.size = Vector3(0.32, 0.18, 0.08)
		hl.position = Vector3(bx, 0.80, -2.28)
		hl.material = mat_hl
		daksh_car.add_child(hl)

		# Bumper Fog Lamp
		var fog = CSGCylinder3D.new()
		fog.radius = 0.075
		fog.height = 0.06
		fog.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		fog.position = Vector3(bx, 0.46, -2.35)
		fog.material = mat_fog
		daksh_car.add_child(fog)

		var spot = SpotLight3D.new()
		spot.light_color = Color(0.96, 0.98, 1.0)
		spot.light_energy = 10.5
		spot.spot_range = 48.0
		spot.spot_angle = 36.0
		spot.position = Vector3(bx, 0.80, -2.34)
		spot.rotation_degrees = Vector3(-5.0, 0.0, 0.0)
		daksh_car.add_child(spot)
		car_headlight_spots.append(spot)

		var tl = CSGBox3D.new()
		tl.size = Vector3(0.34, 0.16, 0.08)
		tl.position = Vector3(bx, 0.86, 2.24)
		tl.material = mat_tl
		daksh_car.add_child(tl)

	# 4 Multi-Spoke Alloy Wheels
	car_wheel_meshes.clear()
	for wx in [-0.94, 0.94]:
		for wz in [-1.42, 1.38]:
			var w_root = MeshInstance3D.new()
			var cyl = CylinderMesh.new()
			cyl.top_radius = 0.37
			cyl.bottom_radius = 0.37
			cyl.height = 0.24
			w_root.mesh = cyl
			w_root.position = Vector3(wx, 0.37, wz)
			w_root.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			w_root.material_override = mat_tire
			daksh_car.add_child(w_root)

			var rim = CSGCylinder3D.new()
			rim.radius = 0.22
			rim.height = 0.26
			rim.material = mat_chrome
			w_root.add_child(rim)

			var cap = CSGCylinder3D.new()
			cap.radius = 0.08
			cap.height = 0.28
			cap.material = mat_cladding
			w_root.add_child(cap)
			car_wheel_meshes.append(w_root)

	# Interior Warm Courtesy Dome Light (brightens when doors open!)
	car_dome_light = OmniLight3D.new()
	car_dome_light.light_color = Color(1.0, 0.88, 0.65)
	car_dome_light.light_energy = 0.9
	car_dome_light.omni_range = 4.6
	car_dome_light.position = Vector3(0.0, 1.44, 0.15)
	daksh_car.add_child(car_dome_light)

func _populate_car_door(pivot: Node3D, side_sign: float, mat_car: Material, mat_trim: Material, mat_glass: Material, mat_chrome: Material) -> void:
	# Pivot sits at front A-pillar edge (Z = -0.78); door extends backward to Z = +0.52 (len 1.30m)
	var d_len = 1.30
	var cz = d_len * 0.5

	var lower_panel = CSGBox3D.new()
	lower_panel.size = Vector3(0.07, 0.64, d_len)
	lower_panel.position = Vector3(0.0, 0.34, cz)
	lower_panel.material = mat_car
	pivot.add_child(lower_panel)

	var inner_card = CSGBox3D.new()
	inner_card.size = Vector3(0.04, 0.56, d_len - 0.08)
	inner_card.position = Vector3(-side_sign * 0.03, 0.34, cz)
	inner_card.material = mat_trim
	pivot.add_child(inner_card)

	# Upper Window Frame + Glass Pane
	var top_rail = CSGBox3D.new()
	top_rail.size = Vector3(0.06, 0.06, d_len - 0.10)
	top_rail.position = Vector3(0.0, 1.18, cz + 0.04)
	top_rail.material = mat_trim
	pivot.add_child(top_rail)

	var rear_stile = CSGBox3D.new()
	rear_stile.size = Vector3(0.06, 0.54, 0.07)
	rear_stile.position = Vector3(0.0, 0.92, d_len - 0.04)
	rear_stile.material = mat_trim
	pivot.add_child(rear_stile)

	var win_glass = CSGBox3D.new()
	win_glass.size = Vector3(0.025, 0.50, d_len - 0.16)
	win_glass.position = Vector3(0.0, 0.92, cz + 0.02)
	win_glass.material = mat_glass
	pivot.add_child(win_glass)

	# Silver Exterior Door Handle
	var handle = CSGBox3D.new()
	handle.size = Vector3(0.05, 0.045, 0.16)
	handle.position = Vector3(side_sign * 0.045, 0.54, d_len - 0.22)
	handle.material = mat_chrome
	pivot.add_child(handle)

	# Side-View Wing Mirror
	var stalk = CSGBox3D.new()
	stalk.size = Vector3(0.14, 0.04, 0.05)
	stalk.position = Vector3(side_sign * 0.08, 0.72, 0.16)
	stalk.material = mat_trim
	pivot.add_child(stalk)

	var mirror_cap = CSGBox3D.new()
	mirror_cap.size = Vector3(0.14, 0.11, 0.08)
	mirror_cap.position = Vector3(side_sign * 0.17, 0.74, 0.16)
	mirror_cap.material = mat_car
	pivot.add_child(mirror_cap)

func _create_battery_mesh() -> Node3D:
	var root = Node3D.new()
	var body = CSGBox3D.new()
	body.size = Vector3(0.42, 0.26, 0.28)
	body.position = Vector3(0.0, 0.13, 0.0)
	body.material = _create_mat(Color(0.09, 0.09, 0.11), 0.55, 0.2)
	root.add_child(body)

	var lid = CSGBox3D.new()
	lid.size = Vector3(0.43, 0.05, 0.29)
	lid.position = Vector3(0.0, 0.27, 0.0)
	lid.material = _create_mat(Color(0.75, 0.14, 0.12), 0.45)
	root.add_child(lid)

	var term_pos = CSGCylinder3D.new()
	term_pos.radius = 0.025
	term_pos.height = 0.06
	term_pos.position = Vector3(-0.14, 0.31, 0.06)
	term_pos.material = _create_mat(Color(0.95, 0.22, 0.16), 0.2, 0.8, Color(1.0, 0.3, 0.15), 1.4)
	root.add_child(term_pos)

	var term_neg = CSGCylinder3D.new()
	term_neg.radius = 0.025
	term_neg.height = 0.06
	term_neg.position = Vector3(0.14, 0.31, 0.06)
	term_neg.material = _create_mat(Color(0.85, 0.72, 0.25), 0.2, 0.9)
	root.add_child(term_neg)

	var handle = CSGBox3D.new()
	handle.size = Vector3(0.24, 0.03, 0.04)
	handle.position = Vector3(0.0, 0.33, -0.02)
	handle.material = _create_mat(Color(0.92, 0.75, 0.18), 0.4)
	root.add_child(handle)
	return root

func _make_friend_avatar_tex(border_col: Color, shirt_col: Color, has_glasses: bool) -> ImageTexture:
	var sz = 96
	var img = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center = Vector2(sz * 0.5, sz * 0.5)
	var bg_col = Color(0.10, 0.08, 0.09, 1.0)
	var skin = Color(0.84, 0.66, 0.52, 1.0)
	var hair = Color(0.10, 0.09, 0.08, 1.0)

	for y in range(sz):
		for x in range(sz):
			var d = Vector2(x, y).distance_to(center)
			if d <= 46.0 and d >= 41.5:
				img.set_pixel(x, y, border_col)
			elif d < 41.5:
				var col = bg_col
				# Shoulders / Jacket
				if y > 62 and absf(x - 48.0) < (y - 44.0) * 1.15:
					col = shirt_col
				# Head oval
				var hd = Vector2((x - 48.0) / 14.0, (y - 42.0) / 17.0).length()
				if hd <= 1.0:
					col = skin
					# Hair top
					if y < 32 or (y < 38 and absf(x - 48.0) > 10.5):
						col = hair
					# Eyes
					if y >= 40 and y <= 43 and (absf(x - 42.0) < 2.2 or absf(x - 54.0) < 2.2):
						col = Color(0.08, 0.08, 0.10)
					# Smile
					if y >= 50 and y <= 52 and absf(x - 48.0) < 5.0:
						col = Color(0.65, 0.36, 0.34)
					if has_glasses and y >= 39 and y <= 45 and ((absf(x - 42.0) < 5.0 and absf(x - 42.0) > 3.2) or (absf(x - 54.0) < 5.0 and absf(x - 54.0) > 3.2)):
						col = Color(0.15, 0.15, 0.18)
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

func _build_person_model(who: String, seated: bool) -> Node3D:
	var root = Node3D.new()
	root.name = "Char_%s_%s" % [who, "Seat" if seated else "Stand"]

	var mat_skin = _create_mat(Color(0.84, 0.66, 0.52), 0.72)
	var mat_dark = _create_mat(Color(0.08, 0.08, 0.10), 0.85)
	var mat_shoe = _create_mat(Color(0.14, 0.14, 0.16), 0.75)

	var mat_shirt: StandardMaterial3D
	var mat_pants: StandardMaterial3D
	var mat_hair: StandardMaterial3D

	if who == "sahil":
		mat_shirt = StandardMaterial3D.new()
		mat_shirt.albedo_color = Color(0.96, 0.96, 0.96)
		if tex_sahil_shirt:
			mat_shirt.albedo_texture = tex_sahil_shirt
			mat_shirt.uv1_scale = Vector3(2.5, 2.5, 2.5)
		mat_shirt.roughness = 0.65
		mat_pants = _create_mat(Color(0.40, 0.44, 0.48), 0.82)
		mat_hair = _create_mat(Color(0.09, 0.08, 0.07), 0.85)
	elif who == "aashu":
		mat_shirt = _create_mat(Color(0.46, 0.36, 0.24), 0.70)
		mat_pants = _create_mat(Color(0.18, 0.24, 0.35), 0.82)
		mat_hair = _create_mat(Color(0.13, 0.10, 0.08), 0.85)
	elif who == "player":
		mat_shirt = _create_mat(Color(0.16, 0.42, 0.48), 0.70)
		mat_pants = _create_mat(Color(0.15, 0.16, 0.20), 0.82)
		mat_hair = _create_mat(Color(0.09, 0.08, 0.07), 0.85)
	elif who == "daksh":
		mat_shirt = _create_mat(Color(0.10, 0.44, 0.38), 0.68) # Teal-Emerald Varsity Jacket
		mat_pants = _create_mat(Color(0.12, 0.13, 0.16), 0.82)
		mat_hair = _create_mat(Color(0.08, 0.07, 0.06), 0.82)
	elif who == "shivam":
		mat_shirt = _create_mat(Color(0.56, 0.16, 0.18), 0.70) # Maroon Jacket/Overshirt
		mat_pants = _create_mat(Color(0.20, 0.22, 0.26), 0.84)
		mat_hair = _create_mat(Color(0.10, 0.09, 0.08), 0.85)
	elif who == "driver":
		mat_shirt = _create_mat(Color(0.64, 0.56, 0.38), 0.78) # Khaki driver shirt
		mat_pants = _create_mat(Color(0.32, 0.28, 0.20), 0.85)
		mat_hair = _create_mat(Color(0.28, 0.28, 0.30), 0.85) # Salt-and-pepper uncle
	else:
		var palette = {
			"pax1": [Color(0.72, 0.38, 0.22), Color(0.24, 0.22, 0.20)],
			"pax2": [Color(0.78, 0.68, 0.52), Color(0.16, 0.22, 0.32)],
			"pax3": [Color(0.26, 0.44, 0.32), Color(0.20, 0.20, 0.24)],
			"pax4": [Color(0.58, 0.22, 0.38), Color(0.28, 0.18, 0.22)],
			"pax5": [Color(0.34, 0.36, 0.54), Color(0.18, 0.18, 0.22)],
			"pax6": [Color(0.64, 0.50, 0.26), Color(0.22, 0.20, 0.18)]
		}
		var pair = palette.get(who, [Color(0.45, 0.45, 0.50), Color(0.2, 0.2, 0.25)])
		mat_shirt = _create_mat(pair[0], 0.78)
		mat_pants = _create_mat(pair[1], 0.85)
		mat_hair = _create_mat(Color(0.10, 0.09, 0.08), 0.85)

	var body = Node3D.new()
	body.name = "Body"
	root.add_child(body)

	var hip_off: float = 0.0 if not seated else -0.34

	var head = CSGBox3D.new()
	head.size = Vector3(0.26, 0.28, 0.26)
	head.position = Vector3(0.0, 1.54 + hip_off, 0.02 if seated else 0.0)
	head.material = mat_skin
	body.add_child(head)

	for ex in [-0.058, 0.058]:
		var eye = CSGBox3D.new()
		eye.size = Vector3(0.04, 0.03, 0.015)
		eye.position = Vector3(ex, 0.02, 0.132)
		eye.material = mat_dark
		head.add_child(eye)

	var hair = CSGBox3D.new()
	hair.size = Vector3(0.29, 0.11, 0.29)
	hair.position = Vector3(0.0, 1.69 + hip_off, 0.02 if seated else 0.0)
	hair.material = mat_hair
	body.add_child(hair)

	var torso = CSGBox3D.new()
	torso.size = Vector3(0.42, 0.56, 0.24)
	torso.position = Vector3(0.0, 1.10 + hip_off, 0.0 if not seated else 0.02)
	torso.material = mat_shirt
	body.add_child(torso)

	if not seated and who in ["player", "sahil", "aashu"]:
		var bp_col = Color(0.45, 0.16, 0.16) if who == "sahil" else (Color(0.16, 0.38, 0.25) if who == "aashu" else Color(0.15, 0.28, 0.58))
		var bp = CSGBox3D.new()
		bp.size = Vector3(0.36, 0.44, 0.20)
		bp.position = Vector3(0.0, 1.12, -0.21)
		bp.material = _create_mat(bp_col, 0.8)
		body.add_child(bp)

	var arm_l_pivot = Node3D.new()
	arm_l_pivot.name = "ArmL_Pivot"
	arm_l_pivot.position = Vector3(-0.27, 1.33 + hip_off, 0.0)
	body.add_child(arm_l_pivot)
	var arm_l = CSGBox3D.new()
	arm_l.size = Vector3(0.12, 0.48, 0.12)
	arm_l.position = Vector3(0.0, -0.24, 0.0)
	arm_l.material = mat_shirt
	arm_l_pivot.add_child(arm_l)

	var arm_r_pivot = Node3D.new()
	arm_r_pivot.name = "ArmR_Pivot"
	arm_r_pivot.position = Vector3(0.27, 1.33 + hip_off, 0.0)
	body.add_child(arm_r_pivot)
	var arm_r = CSGBox3D.new()
	arm_r.size = Vector3(0.12, 0.48, 0.12)
	arm_r.position = Vector3(0.0, -0.24, 0.0)
	arm_r.material = mat_shirt
	arm_r_pivot.add_child(arm_r)

	if seated:
		# Hands resting comfortably on lap / steering wheel!
		var arm_ang = -1.05 if who == "driver" else -0.58
		arm_l_pivot.rotation.x = arm_ang
		arm_r_pivot.rotation.x = arm_ang

		# TRUE SEATED KNEE-BENT LEGS:
		# Thighs extend cleanly FORWARD (+Z local -> front of bus) along cushion top (Y = 0.49),
		# Shins hang vertically DOWN to bus floor (Y = 0.05..0.46), Shoes flat on deck!
		for lx in [-0.11, 0.11]:
			var thigh = CSGBox3D.new()
			thigh.size = Vector3(0.145, 0.135, 0.40)
			thigh.position = Vector3(lx, 0.50, 0.18)
			thigh.material = mat_pants
			body.add_child(thigh)

			var shin = CSGBox3D.new()
			shin.size = Vector3(0.135, 0.41, 0.14)
			shin.position = Vector3(lx, 0.27, 0.34)
			shin.material = mat_pants
			body.add_child(shin)

			var shoe = CSGBox3D.new()
			shoe.size = Vector3(0.155, 0.095, 0.23)
			shoe.position = Vector3(lx, 0.048, 0.38)
			shoe.material = mat_shoe
			body.add_child(shoe)
	else:
		# Standing walking rig
		for side_info in [[-0.12, "LegL_Pivot"], [0.12, "LegR_Pivot"]]:
			var lp = Node3D.new()
			lp.name = side_info[1]
			lp.position = Vector3(side_info[0], 0.80, 0.0)
			body.add_child(lp)

			var leg = CSGBox3D.new()
			leg.size = Vector3(0.15, 0.70, 0.16)
			leg.position = Vector3(0.0, -0.35, 0.0)
			leg.material = mat_pants
			lp.add_child(leg)

			var shoe = CSGBox3D.new()
			shoe.size = Vector3(0.17, 0.10, 0.24)
			shoe.position = Vector3(0.0, -0.73, 0.04)
			shoe.material = mat_shoe
			lp.add_child(shoe)

	return root

func _animate_limbs(model: Node3D, t: float, moving: bool) -> void:
	if not model:
		return
	var body = model.get_node_or_null("Body")
	var l_leg = model.get_node_or_null("Body/LegL_Pivot")
	var r_leg = model.get_node_or_null("Body/LegR_Pivot")
	var l_arm = model.get_node_or_null("Body/ArmL_Pivot")
	var r_arm = model.get_node_or_null("Body/ArmR_Pivot")
	if not l_leg:
		return
	if moving:
		var ang = sin(t * 7.5) * 0.42
		if body: body.position.y = abs(sin(t * 7.5)) * 0.03
		l_leg.rotation.x = ang
		r_leg.rotation.x = -ang
		if l_arm: l_arm.rotation.x = -ang * 0.75
		if r_arm: r_arm.rotation.x = ang * 0.75
	else:
		if body: body.position.y = lerpf(body.position.y, 0.0, 0.2)
		l_leg.rotation.x = lerpf(l_leg.rotation.x, 0.0, 0.2)
		r_leg.rotation.x = lerpf(r_leg.rotation.x, 0.0, 0.2)
		if l_arm: l_arm.rotation.x = lerpf(l_arm.rotation.x, 0.0, 0.2)
		if r_arm: r_arm.rotation.x = lerpf(r_arm.rotation.x, 0.0, 0.2)

# ==============================================================
# 6. UI (HAUNTED BHANGARH OBSIDIAN-GOLD-EMBER THEME)
# ==============================================================
func _h_style(variant: String, radius: int = 10, border_w: int = 2) -> StyleBox:
	if CheckpointManager and CheckpointManager.has_method("make_horror_panel"):
		return CheckpointManager.make_horror_panel(variant, radius, border_w)
	var s = StyleBoxFlat.new()
	s.bg_color = Color(0.08, 0.04, 0.04, 0.94)
	s.border_color = Color(0.84, 0.58, 0.24, 0.95)
	s.border_width_left = border_w; s.border_width_top = border_w
	s.border_width_right = border_w; s.border_width_bottom = border_w
	s.corner_radius_top_left = radius; s.corner_radius_top_right = radius
	s.corner_radius_bottom_right = radius; s.corner_radius_bottom_left = radius
	return s

func _build_ui() -> void:
	ui_root = CanvasLayer.new()
	ui_root.name = "BusJourneyHUD"
	ui_root.layer = 110
	add_child(ui_root)

	var vig_tex = load("res://textures/vignette.png")
	if vig_tex:
		var vig = TextureRect.new()
		vig.set_anchors_preset(Control.PRESET_FULL_RECT)
		vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vig.texture = vig_tex
		vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		vig.stretch_mode = TextureRect.STRETCH_SCALE
		vig.modulate = Color(1.0, 1.0, 1.0, 0.58)
		ui_root.add_child(vig)

	mission_banner = PanelContainer.new()
	mission_banner.set_anchors_preset(Control.PRESET_TOP_LEFT)
	mission_banner.offset_left = 16
	mission_banner.offset_top = 10
	mission_banner.offset_right = 530
	mission_banner.offset_bottom = 64
	mission_banner.add_theme_stylebox_override("panel", _h_style("obsidian", 10, 2))
	ui_root.add_child(mission_banner)

	var b_hb = HBoxContainer.new()
	b_hb.add_theme_constant_override("separation", 10)
	mission_banner.add_child(b_hb)

	banner_label = Label.new()
	banner_label.text = "🚍 भानगढ़ एक्सप्रेस — सफ़र की शुरुआत"
	banner_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner_label.add_theme_font_size_override("font_size", 14)
	banner_label.add_theme_color_override("font_color", Color(0.98, 0.86, 0.56))
	b_hb.add_child(banner_label)

	status_badge_lbl = Label.new()
	status_badge_lbl.text = "🚌 0 KM/H"
	status_badge_lbl.add_theme_font_size_override("font_size", 14)
	status_badge_lbl.add_theme_color_override("font_color", Color(1.0, 0.52, 0.28))
	b_hb.add_child(status_badge_lbl)

	var tools_hb = HBoxContainer.new()
	tools_hb.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tools_hb.offset_left = 16
	tools_hb.offset_top = 70
	tools_hb.offset_right = 340
	tools_hb.offset_bottom = 106
	tools_hb.add_theme_constant_override("separation", 8)
	ui_root.add_child(tools_hb)

	view_btn = Button.new()
	view_btn.text = "👁️ VIEW [V]"
	view_btn.focus_mode = Control.FOCUS_NONE
	view_btn.add_theme_font_size_override("font_size", 12)
	view_btn.add_theme_stylebox_override("normal", _h_style("gold_plaque", 8, 2))
	view_btn.add_theme_color_override("font_color", Color(0.98, 0.88, 0.64))
	view_btn.pressed.connect(_toggle_view_mode)
	tools_hb.add_child(view_btn)

	skip_btn = Button.new()
	skip_btn.text = "⏭️ SKIP DRIVE"
	skip_btn.focus_mode = Control.FOCUS_NONE
	skip_btn.visible = false
	skip_btn.add_theme_font_size_override("font_size", 12)
	skip_btn.add_theme_stylebox_override("normal", _h_style("ember_btn", 8, 2))
	skip_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.82))
	skip_btn.pressed.connect(_skip_to_breakdown)
	tools_hb.add_child(skip_btn)

	interact_btn = Button.new()
	interact_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	interact_btn.offset_left = -225
	interact_btn.offset_top = -175
	interact_btn.offset_right = 225
	interact_btn.offset_bottom = -120
	interact_btn.visible = false
	interact_btn.focus_mode = Control.FOCUS_NONE
	interact_btn.add_theme_stylebox_override("normal", _h_style("ember_btn", 12, 2))
	interact_btn.add_theme_stylebox_override("hover", _h_style("crimson_glow", 12, 3))
	interact_btn.pressed.connect(_trigger_interaction)
	ui_root.add_child(interact_btn)

	interact_label = Label.new()
	interact_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	interact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interact_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	interact_label.add_theme_font_size_override("font_size", 16)
	interact_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.82))
	interact_btn.add_child(interact_label)

	toast_panel = PanelContainer.new()
	toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_panel.offset_left = -310
	toast_panel.offset_top = 74
	toast_panel.offset_right = 310
	toast_panel.offset_bottom = 128
	toast_panel.visible = false
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.add_theme_stylebox_override("panel", _h_style("gold_plaque", 10, 2))
	ui_root.add_child(toast_panel)

	toast_label = Label.new()
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.add_theme_font_size_override("font_size", 15)
	toast_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72))
	toast_panel.add_child(toast_label)

	subtitle_panel = PanelContainer.new()
	subtitle_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	subtitle_panel.offset_left = 48
	subtitle_panel.offset_top = -156
	subtitle_panel.offset_right = -48
	subtitle_panel.offset_bottom = -18
	subtitle_panel.visible = false
	subtitle_panel.add_theme_stylebox_override("panel", _h_style("parchment_tex", 12, 2))
	subtitle_panel.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_advance_dialogue()
		elif ev is InputEventScreenTouch and ev.pressed:
			_advance_dialogue()
	)
	ui_root.add_child(subtitle_panel)

	var sub_hb = HBoxContainer.new()
	sub_hb.add_theme_constant_override("separation", 16)
	subtitle_panel.add_child(sub_hb)

	avatar_rect = TextureRect.new()
	avatar_rect.custom_minimum_size = Vector2(88, 88)
	avatar_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sub_hb.add_child(avatar_rect)

	var sub_vb = VBoxContainer.new()
	sub_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_vb.add_theme_constant_override("separation", 4)
	sub_hb.add_child(sub_vb)

	speaker_label = Label.new()
	speaker_label.add_theme_font_size_override("font_size", 16)
	sub_vb.add_child(speaker_label)

	dialogue_label = Label.new()
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.add_theme_font_size_override("font_size", 18)
	dialogue_label.add_theme_color_override("font_color", Color(0.98, 0.94, 0.88))
	sub_vb.add_child(dialogue_label)

	advance_tip = Label.new()
	advance_tip.text = "▶ [TAP / CLICK / SPACE TO CONTINUE]"
	advance_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	advance_tip.add_theme_font_size_override("font_size", 12)
	advance_tip.add_theme_color_override("font_color", Color(0.96, 0.78, 0.42))
	sub_vb.add_child(advance_tip)

	end_card = PanelContainer.new()
	end_card.set_anchors_preset(Control.PRESET_CENTER)
	end_card.offset_left = -335
	end_card.offset_top = -175
	end_card.offset_right = 335
	end_card.offset_bottom = 175
	end_card.visible = false
	end_card.add_theme_stylebox_override("panel", _h_style("parchment_tex", 14, 3))
	ui_root.add_child(end_card)

	var ec_vb = VBoxContainer.new()
	ec_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	ec_vb.add_theme_constant_override("separation", 14)
	end_card.add_child(ec_vb)

	var ec_title = Label.new()
	ec_title.text = "🔱 MISSION SUCCESS — यात्री रवाना & 5 दोस्त भानगढ़ की ओर!"
	ec_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ec_title.add_theme_font_size_override("font_size", 19)
	ec_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	ec_vb.add_child(ec_title)

	var ec_desc = Label.new()
	ec_desc.text = "दक्ष की कार की डिक्की से सही वायर कॉम्बिनेशन जोड़कर एक्स्ट्रा बैटरी निकाली और ड्राइवर चाचा को दी!\nबस ठीक होते ही सभी यात्री सुरक्षित निकल गए—और अब हम पाँचों दोस्त कार से भानगढ़ की ओर बढ़ रहे हैं!"
	ec_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ec_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ec_desc.add_theme_font_size_override("font_size", 15)
	ec_desc.add_theme_color_override("font_color", Color(0.96, 0.90, 0.82))
	ec_vb.add_child(ec_desc)

	var ec_btns = HBoxContainer.new()
	ec_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	ec_btns.add_theme_constant_override("separation", 16)
	ec_vb.add_child(ec_btns)

	var replay_btn = Button.new()
	replay_btn.text = "🔄 REPLAY CHAPTER 9"
	replay_btn.custom_minimum_size = Vector2(215, 48)
	replay_btn.add_theme_stylebox_override("normal", _h_style("gold_plaque", 10, 2))
	replay_btn.add_theme_color_override("font_color", Color(0.98, 0.88, 0.62))
	replay_btn.pressed.connect(func(): get_tree().reload_current_scene())
	ec_btns.add_child(replay_btn)

	var menu_btn = Button.new()
	menu_btn.text = "🚗 DRIVE SUV TO BHANGARH (CHAPTER 10) ➔"
	menu_btn.custom_minimum_size = Vector2(320, 48)
	menu_btn.add_theme_stylebox_override("normal", _h_style("ember_btn", 10, 2))
	menu_btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.86))
	menu_btn.pressed.connect(func():
		get_tree().change_scene_to_file("res://scenes/bhangarh_drive.tscn")
	)
	ec_btns.add_child(menu_btn)

	_build_wire_puzzle_modal()

# ==============================================================
# 7. STORY PHASES & CINEMATIC -> INTERACTIVE FLOW
# ==============================================================
func _apply_seat_camera() -> void:
	if seat_view_fp:
		# Seated in Row 3 Window Seat (-0.84, 1.08, -0.01) looking at window & friends!
		player_root.position = Vector3(-0.84, BUS_FLOOR_Y, -0.01)
		player_root.rotation.y = 0.0
		cam_pivot.position = Vector3(0.0, 1.18, 0.0)
		cam.position = Vector3.ZERO
		if seated_player: seated_player.visible = false
	else:
		# Aisle Cabin Camera showing all 3 friends properly seated + window jungle!
		player_root.position = Vector3(0.18, BUS_FLOOR_Y, 1.45)
		player_root.rotation.y = 0.16
		cam_pivot.position = Vector3(0.0, 1.28, 0.0)
		cam.position = Vector3.ZERO
		if seated_player: seated_player.visible = true

func _start_board_and_depart() -> void:
	current_phase = Phase.BOARD_AND_DEPART
	seat_view_fp = false # Start in cabin aisle angle so you see Sahil, Aashutosh & YOU sitting nicely on seats!
	look_yaw = 0.05
	look_pitch = -0.08
	_apply_seat_camera()

	# Door starts slightly ajar, then closes as bus departs!
	if door_leaf_f: door_leaf_f.rotation_degrees.y = -50.0
	if door_leaf_r: door_leaf_r.rotation_degrees.y = 50.0
	await get_tree().create_timer(0.6).timeout
	_set_bus_door_open(false)

	if audio_horn and audio_horn.stream:
		audio_horn.play()
	if audio_engine_start and audio_engine_start.stream:
		audio_engine_start.play()
	await get_tree().create_timer(0.9).timeout
	if audio_engine and audio_engine.stream:
		audio_engine.play()

	bus_speed = 8.0
	target_bus_speed = 19.0

	_run_dialogue_sequence([
		{
			"speaker": "🧢 साहिल (SAHIL) — [बगल की सीट पर बैठते हुए]",
			"avatar": tex_avatar_sahil,
			"color": Color(1.0, 0.85, 0.30),
			"voice": "bj_board_sahil",
			"text": "\"आओ भाई, तीनों विंडो के पास वाली सीटों पर बैठ जाओ! बस अब निकलने वाली है!\""
		},
		{
			"speaker": "👓 आशुतोष (AASHUTOSH) — [आगे वाली विंडो सीट से]",
			"avatar": tex_avatar_aashu,
			"color": Color(0.45, 0.82, 1.0),
			"voice": "bj_board_aashu",
			"text": "\"हाँ, मैंने बैग ऊपर रैक पर रख दिया है। खिड़की से देखो—बाहर घना जंगल शुरू होने वाला है!\""
		}
	], _begin_jungle_drive)

func _begin_jungle_drive() -> void:
	current_phase = Phase.JUNGLE_DRIVE
	drive_elapsed = 0.0
	drive_dialog_step = 0
	target_bus_speed = 23.0
	seat_view_fp = true
	look_yaw = 1.15 # Turn head left toward the barred sliding bus window + rushing forest!
	look_pitch = -0.02
	_apply_seat_camera()
	skip_btn.visible = true
	banner_label.text = "🌲 घने जंगल के रास्ते भानगढ़ की ओर (खिड़की से बाहर देखें)"
	_show_toast("👀 ड्रैग करके खिड़की के बाहर का जंगल देखें या [V] से सीट/केबिन व्यू बदलें!", 4.5)

func _skip_to_breakdown() -> void:
	if current_phase != Phase.JUNGLE_DRIVE:
		return
	_trigger_breakdown_event()

func _trigger_breakdown_event() -> void:
	if is_broken_down:
		return
	is_broken_down = true
	current_phase = Phase.BREAKDOWN_EVENT
	skip_btn.visible = false
	if subtitle_panel: subtitle_panel.visible = false
	if audio_voice: audio_voice.stop()

	banner_label.text = "⚠️ अरे! बस का इंजन खराब हो गया..."
	if audio_flicker and audio_flicker.stream:
		audio_flicker.play()

	# Sputter engine & drop speed smoothly to zero!
	if audio_engine:
		var tw_a = create_tween()
		tw_a.tween_property(audio_engine, "pitch_scale", 0.35, 2.2)
		tw_a.tween_callback(func(): audio_engine.stop())
	if audio_power_cut and audio_power_cut.stream:
		audio_power_cut.play()

	target_bus_speed = 0.0
	var tw_spd = create_tween()
	tw_spd.tween_property(self, "bus_speed", 0.0, 2.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Switch cabin lights dim & pop open smoking front hood!
	for ol in interior_lights:
		ol.light_energy = 0.45
	if hood_pivot:
		var tw_h = create_tween()
		tw_h.tween_interval(1.6)
		tw_h.tween_property(hood_pivot, "rotation_degrees:x", -24.0, 0.8)

	for sp in smoke_puffs:
		sp["node"].visible = true

	await get_tree().create_timer(2.6).timeout
	_set_bus_door_open(true)

	_run_dialogue_sequence([
		{
			"speaker": "🚌 ड्राइवर चाचा (DRIVER) — [इंजन बंद होते ही]",
			"avatar": tex_avatar_mission,
			"color": Color(1.0, 0.62, 0.28),
			"voice": "bj_breakdown_driver",
			"text": "\"अरे अरे! इंजन बहुत गरम हो गया और आगे से धुआँ निकल रहा है! लगता है रेडिएटर फट गया... सभी यात्री कृपया नीचे उतरें!\""
		},
		{
			"speaker": "👓 आशुतोष (AASHUTOSH) — [सीट से उठते हुए]",
			"avatar": tex_avatar_aashu,
			"color": Color(0.45, 0.82, 1.0),
			"voice": "bj_breakdown_aashu",
			"text": "\"क्या?! बस बीच जंगल में खराब हो गई?! चलो दरवाज़े से नीचे उतरकर देखते हैं!\""
		}
	], _enter_disembark_interactive)

func _enter_disembark_interactive() -> void:
	current_phase = Phase.DISEMBARK_AND_EXPLORE
	if CheckpointManager:
		CheckpointManager.set_controls_suppressed(false)

	# Switch seated people out -> Driver & Passengers disembarked outside on jungle roadside!
	if seated_player: seated_player.visible = false
	if seated_sahil: seated_sahil.visible = false
	if seated_aashu: seated_aashu.visible = false
	if seated_driver: seated_driver.visible = false
	for sp in seated_passengers:
		sp.visible = false

	if standing_driver: standing_driver.visible = true
	for sp in standing_passengers:
		sp.visible = true
	if standing_sahil: standing_sahil.visible = true
	if standing_aashu: standing_aashu.visible = true
	if friends_beacon: friends_beacon.visible = true

	# Place Player standing in the aisle ready to walk out the open bus door!
	is_first_person = false
	player_pos = Vector3(0.0, BUS_FLOOR_Y, -1.6)
	player_yaw = 0.0 # Facing -Z toward front open doorway
	player_root.position = player_pos
	player_root.rotation.y = player_yaw
	cam_pivot.position = Vector3(0.0, 1.56, 0.0)
	cam.position = Vector3(0.0, 0.20, 2.2)
	look_pitch = -0.10
	cam_pivot.rotation.x = look_pitch
	if player_visual: player_visual.visible = true
	if player_flashlight: player_flashlight.visible = flashlight_on

	banner_label.text = "🚪 खुले दरवाज़े से बस के नीचे उतरें और बाहर दोस्तों से बात करें"
	status_badge_lbl.text = "🔦 [E] ACTION | [F] TORCH"
	_show_toast("🚶 आगे खुले दरवाज़े की सीढ़ियों से नीचे जंगल की सड़क पर उतरें (या पास जाकर [E] दबाएँ)!", 5.0)

func _start_stuck_convo() -> void:
	current_phase = Phase.STUCK_CONVO
	if CheckpointManager:
		CheckpointManager.set_controls_suppressed(true)
	if interact_btn: interact_btn.visible = false
	if friends_beacon: friends_beacon.visible = false

	player_pos = pos_friends_gather + Vector3(0.0, 0.0, 1.55)
	player_yaw = 0.0
	player_root.position = player_pos
	player_root.rotation.y = player_yaw
	if is_first_person:
		_toggle_view_mode()
	cam.position = Vector3(0.32, 0.24, 2.75)

	standing_sahil.rotation.y = atan2(player_pos.x - standing_sahil.position.x, player_pos.z - standing_sahil.position.z)
	standing_aashu.rotation.y = atan2(player_pos.x - standing_aashu.position.x, player_pos.z - standing_aashu.position.z)

	banner_label.text = "🌲 घना जंगल — तीनों दोस्त आगे के रास्ते पर चर्चा करते हुए"
	status_badge_lbl.text = "💬 STORY"

	_run_dialogue_sequence([
		{
			"speaker": "🧢 साहिल (SAHIL) — [सड़क के चारों ओर अँधेरा देखते हुए]",
			"avatar": tex_avatar_sahil,
			"color": Color(1.0, 0.85, 0.30),
			"voice": "bj_stuck_sahil",
			"text": "\"यार... हमारी बस बीच घने जंगल में ही खराब हो गई! आसपास न कोई गाँव है, न किसी गाड़ी का नामोनिशान...\""
		},
		{
			"speaker": "👓 आशुतोष (AASHUTOSH) — [फ़ोन का नेटवर्क चेक करते हुए]",
			"avatar": tex_avatar_aashu,
			"color": Color(0.45, 0.82, 1.0),
			"voice": "bj_stuck_aashu",
			"text": "\"और फ़ोन में भी एक भी सिग्नल नहीं आ रहा! सारे यात्री भी यहीं परेशान खड़े हैं...\""
		},
		{
			"speaker": "🎒 तू (YOU / खिलाड़ी) — [गंभीर होकर]",
			"avatar": tex_avatar_player,
			"color": Color(0.35, 0.95, 1.0),
			"voice": "bj_stuck_player",
			"text": "\"भाई, अब क्या करेंगे?! हमारा आज रात को भानगढ़ पहुँचना बहुत ज़रूरी है—कृपाल अकेला उस खौफनाक जगह में फँसा है! अब हम क्या करेंगे?!\""
		}
	], _start_car_arrival_and_reunion)

func _start_car_arrival_and_reunion() -> void:
	current_phase = Phase.CAR_ARRIVAL_REUNION
	if CheckpointManager:
		CheckpointManager.set_controls_suppressed(true)
	if subtitle_panel: subtitle_panel.visible = false
	banner_label.text = "🚗 अरे?! पीछे से तेज़ हेडलाइट वाली गाड़ी कौन लेकर आ रहा है?!"
	status_badge_lbl.text = "🎬 REUNION"

	# --- 1. APPROACH & COMPLETE BRAKING STOP ---
	# Show car approaching from far behind broken bus with Daksh & Shivam seated inside!
	if daksh_car:
		daksh_car.visible = true
		daksh_car.position = Vector3(2.45, 0.0, 52.0)
		daksh_car.rotation_degrees = Vector3.ZERO
	if car_seated_daksh: car_seated_daksh.visible = true
	if car_seated_shivam: car_seated_shivam.visible = true
	if car_door_l_pivot: car_door_l_pivot.rotation_degrees.y = 0.0
	if car_door_r_pivot: car_door_r_pivot.rotation_degrees.y = 0.0
	if car_dome_light: car_dome_light.light_energy = 0.9
	for sp in car_headlight_spots:
		sp.light_energy = 10.5
	car_driving_in = true

	if audio_engine and audio_engine.stream:
		audio_engine.pitch_scale = 1.15
		audio_engine.play()
	if audio_horn and audio_horn.stream:
		audio_horn.play()

	# Turn friends & camera toward the approaching car headlights!
	player_yaw = -PI * 0.65
	var tw_cam = create_tween()
	tw_cam.set_parallel(true)
	tw_cam.tween_property(player_root, "rotation:y", player_yaw, 1.2)
	tw_cam.tween_property(cam, "position", Vector3(0.4, 0.55, 3.8), 1.2)
	standing_sahil.rotation.y = atan2(2.45 - standing_sahil.position.x, -7.0 - standing_sahil.position.z)
	standing_aashu.rotation.y = atan2(2.45 - standing_aashu.position.x, -7.0 - standing_aashu.position.z)

	_show_toast("🚗 पीछे घने जंगल से तेज़ हेडलाइट चमकती हुई एक SUV आ रही है!!", 3.5)

	# Drive SUV smoothly past the smoking bus & brake to a full stop beside the friends
	var tw_car = create_tween()
	tw_car.tween_property(daksh_car, "position", Vector3(2.35, 0.0, -7.0), 3.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_car.parallel().tween_property(daksh_car, "rotation_degrees:y", 20.0, 3.6)
	await tw_car.finished

	# Realistic brake suspension dip & settle -> engine stops completely!
	car_driving_in = false
	var tw_dip = create_tween()
	tw_dip.tween_property(daksh_car, "rotation_degrees:x", 1.8, 0.18).set_trans(Tween.TRANS_SINE)
	tw_dip.tween_property(daksh_car, "rotation_degrees:x", 0.0, 0.30).set_trans(Tween.TRANS_SINE)
	if audio_engine:
		var tw_eng = create_tween()
		tw_eng.tween_property(audio_engine, "pitch_scale", 0.45, 0.5)
		tw_eng.tween_callback(func(): audio_engine.stop())
	await tw_dip.finished

	# --- 2. CAR COMPLETELY STOPPED: ENGINE OFF -> LIGHTS DIM -> UNLOCK -> DOORS OPEN ---
	await get_tree().create_timer(0.45).timeout
	_play_click(1.45) # Central door unlock click!
	if car_dome_light:
		car_dome_light.light_energy = 2.8
	for sp in car_headlight_spots:
		sp.light_energy = 5.5

	# Smoothly frame the stationary SUV doors as they swing open
	var tw_frame_car = create_tween()
	tw_frame_car.set_parallel(true)
	tw_frame_car.tween_property(player_root, "position", Vector3(-1.85, 0.0, -6.2), 0.9)
	tw_frame_car.tween_property(player_root, "rotation:y", -PI * 0.56, 0.9)
	tw_frame_car.tween_property(cam, "position", Vector3(0.35, 0.50, 3.4), 0.9)

	await get_tree().create_timer(0.35).timeout
	if audio_door and audio_door.stream:
		audio_door.play()
	var tw_doors = create_tween()
	tw_doors.set_parallel(true)
	if car_door_l_pivot:
		tw_doors.tween_property(car_door_l_pivot, "rotation_degrees:y", -68.0, 0.85).set_trans(Tween.TRANS_SINE)
	if car_door_r_pivot:
		tw_doors.tween_property(car_door_r_pivot, "rotation_degrees:y", 68.0, 0.85).set_trans(Tween.TRANS_SINE)
	await tw_doors.finished

	# --- 3. DAKSH & SHIVAM PHYSICALLY STEP OUT OF OPEN DOORS ONTO THE ROAD ---
	await get_tree().create_timer(0.25).timeout
	if car_seated_daksh: car_seated_daksh.visible = false
	if car_seated_shivam: car_seated_shivam.visible = false

	var daksh_sill := daksh_car.to_global(Vector3(1.18, 0.24, -0.15))
	var daksh_road := daksh_car.to_global(Vector3(1.52, 0.0, -0.15))
	var shivam_sill := daksh_car.to_global(Vector3(-1.18, 0.24, -0.15))
	var shivam_road := daksh_car.to_global(Vector3(-1.52, 0.0, -0.15))

	standing_daksh.position = daksh_sill
	standing_daksh.rotation.y = atan2(daksh_road.x - daksh_sill.x, daksh_road.z - daksh_sill.z)
	standing_daksh.visible = true

	standing_shivam.position = shivam_sill
	standing_shivam.rotation.y = atan2(shivam_road.x - shivam_sill.x, shivam_road.z - shivam_sill.z)
	standing_shivam.visible = true
	daksh_walking = true
	shivam_walking = true

	var tw_step_out = create_tween()
	tw_step_out.set_parallel(true)
	tw_step_out.tween_property(standing_daksh, "position", daksh_road, 0.65).set_trans(Tween.TRANS_SINE)
	tw_step_out.tween_property(standing_shivam, "position", shivam_road, 0.65).set_trans(Tween.TRANS_SINE)
	await tw_step_out.finished

	# Close SUV doors behind them cleanly!
	if audio_door_close and audio_door_close.stream:
		audio_door_close.play()
	var tw_close = create_tween()
	tw_close.set_parallel(true)
	if car_door_l_pivot:
		tw_close.tween_property(car_door_l_pivot, "rotation_degrees:y", 0.0, 0.55)
	if car_door_r_pivot:
		tw_close.tween_property(car_door_r_pivot, "rotation_degrees:y", 0.0, 0.55)
	if car_dome_light:
		car_dome_light.light_energy = 1.0

	# --- 4. WALK ENERGETICALLY AROUND SUV & MEET THE 3 FRIENDS ---
	var daksh_bumper_wp := daksh_car.to_global(Vector3(0.85, 0.0, -2.65))
	var daksh_goal = Vector3(-1.45, 0.0, -7.35)
	var shivam_goal = Vector3(-1.65, 0.0, -8.45)

	standing_daksh.rotation.y = atan2(daksh_bumper_wp.x - standing_daksh.position.x, daksh_bumper_wp.z - standing_daksh.position.z)
	standing_shivam.rotation.y = atan2(shivam_goal.x - standing_shivam.position.x, shivam_goal.z - standing_shivam.position.z)

	var tw_walk_s = create_tween()
	tw_walk_s.tween_property(standing_shivam, "position", shivam_goal, 1.85)
	tw_walk_s.tween_callback(func(): shivam_walking = false)

	var tw_walk_d = create_tween()
	tw_walk_d.tween_property(standing_daksh, "position", daksh_bumper_wp, 0.95)
	tw_walk_d.tween_callback(func():
		standing_daksh.rotation.y = atan2(daksh_goal.x - standing_daksh.position.x, daksh_goal.z - standing_daksh.position.z)
	)
	tw_walk_d.tween_property(standing_daksh, "position", daksh_goal, 1.25)

	# Swing camera into a clean 5-friend wide circle shot showing Bus, Rescue SUV & all 5 Guys!
	var tw_c2 = create_tween()
	tw_c2.set_parallel(true)
	tw_c2.tween_property(player_root, "position", Vector3(-3.05, 0.0, -6.55), 1.6)
	tw_c2.tween_property(player_root, "rotation:y", -PI * 0.38, 1.6)
	tw_c2.tween_property(cam, "position", Vector3(0.25, 0.45, 3.6), 1.6)

	await tw_walk_d.finished
	daksh_walking = false
	shivam_walking = false
	standing_daksh.rotation.y = atan2(-3.1 - standing_daksh.position.x, -7.3 - standing_daksh.position.z)
	standing_shivam.rotation.y = atan2(-3.1 - standing_shivam.position.x, -7.6 - standing_shivam.position.z)
	standing_sahil.rotation.y = atan2(daksh_goal.x - standing_sahil.position.x, daksh_goal.z - standing_sahil.position.z)
	standing_aashu.rotation.y = atan2(shivam_goal.x - standing_aashu.position.x, shivam_goal.z - standing_aashu.position.z)

	banner_label.text = "🤝 दक्ष और शिवम गाड़ी लेकर आ गए!! (5 DOST EK SAATH)"

	_run_dialogue_sequence([
		{
			"speaker": "😎 दक्ष (DAKSH) — [गाड़ी से उतरकर मुस्कुराते हुए]",
			"avatar": tex_avatar_daksh,
			"color": Color(0.28, 0.95, 0.72),
			"voice": "bj_reunion_daksh_1",
			"text": "\"व्हाट्स अप गैंग! हमें भूल तो नहीं गए? अकेले ही निकल पड़े तीनों, हाँ? हमें बताया भी नहीं!\""
		},
		{
			"speaker": "🎒 तू (YOU / खिलाड़ी) — [खुशी से हैरान होकर]",
			"avatar": tex_avatar_player,
			"color": Color(0.35, 0.95, 1.0),
			"voice": "bj_reunion_player_1",
			"text": "\"अरे भाई!! दक्ष और शिवम, तुम लोग यहाँ कैसे आ गए?! हमें बहुत खुशी हो रही है तुम्हें देखकर! पर तुम्हें ये सब कैसे पता चला?\""
		},
		{
			"speaker": "👓 आशुतोष (AASHUTOSH)",
			"avatar": tex_avatar_aashu,
			"color": Color(0.45, 0.82, 1.0),
			"voice": "bj_reunion_aashu_1",
			"text": "\"अरे तुम दोनों शहर से बाहर थे और हमें पता नहीं था तुम कब तक आओगे... भाई अपना कृपाल बड़ी मुसीबत में है, पर तुम्हें ये कैसे पता चला और तुम यहाँ कैसे आए?\""
		},
		{
			"speaker": "🕶️ शिवम (SHIVAM) — [समझाते हुए]",
			"avatar": tex_avatar_shivam,
			"color": Color(1.0, 0.68, 0.30),
			"voice": "bj_reunion_shivam_1",
			"text": "\"भाई हम अपनी टीम का ट्रैकर खोल रहे थे ऐसे ही मस्ती में, और जब हमने देखा कि कृपाल की लोकेशन दो दिन से भानगढ़ में शो हो रही थी—और आज तो उसकी लोकेशन ही शो नहीं हो रही है!\""
		},
		{
			"speaker": "😎 दक्ष (DAKSH)",
			"avatar": tex_avatar_daksh,
			"color": Color(0.28, 0.95, 0.72),
			"voice": "bj_reunion_daksh_2",
			"text": "\"और तुम तीनों की भी लास्ट लोकेशन पुलिस स्टेशन की शो हो रही थी! तो हम समझ गए ज़रूर यहाँ कुछ न कुछ गड़बड़ है, तो हम तुरंत पानसेमल के लिए निकल गए!\""
		},
		{
			"speaker": "🕶️ शिवम (SHIVAM)",
			"avatar": tex_avatar_shivam,
			"color": Color(1.0, 0.68, 0.30),
			"voice": "bj_reunion_shivam_2",
			"text": "\"आते ही सीधे कृपाल के घर गए और वहाँ उसकी मम्मी से पूछा कि एक्चुअली हुआ क्या है। फिर उन्होंने पूरी बात बताई—हम तो डर ही गए थे!\""
		},
		{
			"speaker": "😎 दक्ष (DAKSH)",
			"avatar": tex_avatar_daksh,
			"color": Color(0.28, 0.95, 0.72),
			"voice": "bj_reunion_daksh_3",
			"text": "\"फिर उन्होंने बताया कि तुम तीनों बस से उसे ढूंढने गए हो! फिर हमने ट्रैकर निकाला और तुम्हारी लोकेशन देखने लगे...\""
		},
		{
			"speaker": "🕶️ शिवम (SHIVAM)",
			"avatar": tex_avatar_shivam,
			"color": Color(1.0, 0.68, 0.30),
			"voice": "bj_reunion_shivam_3",
			"text": "\"फिर हमको तुम्हारी लोकेशन एक घंटे से जंगल के बीचों-बीच रुकी हुई दिखी! हमें लगा ज़रूर कोई बात है—तो बस फिर हमने अंकल-आंटी को ये बात बताई, उनसे गाड़ी की चाबी माँगी और निकल पड़े तुम्हारे पीछे!\""
		},
		{
			"speaker": "🧢 साहिल (SAHIL) — [जोश से]",
			"avatar": tex_avatar_sahil,
			"color": Color(1.0, 0.85, 0.30),
			"voice": "bj_reunion_sahil_final",
			"text": "\"तुम दोनों सही वक्त पर आ गए भाई! अब हम पांचों साथ हैं—चलो गाड़ी में बैठते हैं और सीधे भानगढ़ चलते हैं!\""
		}
	], _start_dikki_battery_sequence)

func _start_dikki_battery_sequence() -> void:
	_run_dialogue_sequence([
		{
			"speaker": "😎 दक्ष (DAKSH) — [रुकते हुए बस के यात्रियों की तरफ देखकर]",
			"avatar": tex_avatar_daksh,
			"color": Color(0.28, 0.95, 0.72),
			"voice": "bj_battery_daksh_offer",
			"text": "\"एक मिनट भाई! इस खराब बस में इतने यात्री फँसे हैं। मेरी कार की डिक्की में एक एक्स्ट्रा बैटरी रखी है—अगर सही वायर जोड़कर वो निकाल दें तो बस ठीक हो जाएगी और बाकी यात्री भी जा सकेंगे!\""
		},
		{
			"speaker": "🎒 तू (YOU / खिलाड़ी)",
			"avatar": tex_avatar_player,
			"color": Color(0.35, 0.95, 1.0),
			"voice": "bj_battery_player_go",
			"text": "\"बहुत बढ़िया दक्ष! चलो कार की डिक्की से सही वायर कॉम्बिनेशन जोड़कर बैटरी निकालते हैं और ड्राइवर चाचा को देते हैं!\""
		}
	], _open_dikki_and_allow_walk)

func _open_dikki_and_allow_walk() -> void:
	current_phase = Phase.DIKKI_PUZZLE_READY
	if CheckpointManager:
		CheckpointManager.set_controls_suppressed(false)
	pos_dikki_interact = daksh_car.to_global(Vector3(0.0, 0.0, 3.05))
	if dikki_beacon:
		dikki_beacon.position = pos_dikki_interact + Vector3(0.0, 2.1, 0.0)
		dikki_beacon.visible = true

	# Daksh walks to rear boot (Dikki) & opens the SUV Tailgate upward!
	var daksh_wp := daksh_car.to_global(Vector3(-1.35, 0.0, 0.2))
	var daksh_rear := daksh_car.to_global(Vector3(-0.65, 0.0, 2.85))
	daksh_walking = true
	standing_daksh.rotation.y = atan2(daksh_wp.x - standing_daksh.position.x, daksh_wp.z - standing_daksh.position.z)

	var tw_d = create_tween()
	tw_d.tween_property(standing_daksh, "position", daksh_wp, 0.95)
	tw_d.tween_callback(func():
		standing_daksh.rotation.y = atan2(daksh_rear.x - standing_daksh.position.x, daksh_rear.z - standing_daksh.position.z)
	)
	tw_d.tween_property(standing_daksh, "position", daksh_rear, 1.15)
	tw_d.tween_callback(func():
		daksh_walking = false
		standing_daksh.rotation.y = atan2(daksh_car.position.x - standing_daksh.position.x, daksh_car.position.z - standing_daksh.position.z)
		if audio_door and audio_door.stream: audio_door.play()
		if car_boot_light: car_boot_light.light_energy = 2.6
		if car_boot_pivot:
			var tw_b = create_tween()
			tw_b.tween_property(car_boot_pivot, "rotation_degrees:x", -90.0, 0.9).set_trans(Tween.TRANS_SINE)
	)

	player_pos = Vector3(-0.35, 0.0, -4.8)
	player_yaw = -PI * 0.68
	player_root.position = player_pos
	player_root.rotation.y = player_yaw
	cam.position = Vector3(0.0, 0.20, 2.2)

	banner_label.text = "🔋 SUV की खुली डिक्की (Dikki) के पास जाएँ और [E] दबाकर वायर जोड़ें"
	status_badge_lbl.text = "🔌 [E] WIRE PUZZLE"
	_show_toast("🔋 दक्ष ने SUV की डिक्की खोल दी है! पीछे जाकर [E] / ACTION दबाकर सही वायर जोड़ें!", 5.0)

# ==============================================================
# 7B. HAUNTED BHANGARH THEME — SUV BATTERY WIRE COMBINATION PUZZLE
# ==============================================================
const WIRE_DEFS = [
	{"id": "RED",    "label": "🔴 RED (+12V)",    "col": Color(0.95, 0.22, 0.18), "target": "PORT A"},
	{"id": "BLUE",   "label": "🔵 BLUE (IGN)",    "col": Color(0.24, 0.58, 0.98), "target": "PORT B"},
	{"id": "YELLOW", "label": "🟡 YLW (START)",   "col": Color(0.96, 0.78, 0.16), "target": "PORT D"},
	{"id": "GREEN",  "label": "🟢 GRN (EARTH)",   "col": Color(0.24, 0.88, 0.44), "target": "PORT E"},
	{"id": "PURPLE", "label": "🟣 PRP (RELAY)",   "col": Color(0.76, 0.34, 0.96), "target": "PORT C"}
]
const PORT_DEFS = [
	{"id": "PORT A", "sub": "+12V BUS"},
	{"id": "PORT B", "sub": "IGNITION"},
	{"id": "PORT C", "sub": "AUX RELAY"},
	{"id": "PORT D", "sub": "STARTER"},
	{"id": "PORT E", "sub": "GROUND"}
]

func _build_wire_puzzle_modal() -> void:
	wire_overlay = ColorRect.new()
	wire_overlay.name = "WirePuzzleOverlay"
	wire_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	wire_overlay.color = Color(0.02, 0.01, 0.015, 0.96)
	wire_overlay.visible = false
	wire_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_root.add_child(wire_overlay)

	var bg_tex = CheckpointManager.tex_ui_backdrop if CheckpointManager and CheckpointManager.tex_ui_backdrop else load("res://textures/ui_bhangarh_backdrop.jpg")
	if bg_tex:
		var bg_rect = TextureRect.new()
		bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_rect.texture = bg_tex
		bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_rect.modulate = Color(0.92, 0.88, 0.86, 1.0)
		bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wire_overlay.add_child(bg_rect)

	var vig_dark = ColorRect.new()
	vig_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig_dark.color = Color(0.03, 0.015, 0.015, 0.32)
	vig_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wire_overlay.add_child(vig_dark)

	var layout = Control.new()
	layout.set_anchors_preset(Control.PRESET_FULL_RECT)
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wire_overlay.add_child(layout)

	# Top Trishul + Ornate Gold Title Plaque
	var trishul = Label.new()
	trishul.text = "🔱"
	trishul.set_anchors_preset(Control.PRESET_CENTER_TOP)
	trishul.offset_left = -30; trishul.offset_top = 6; trishul.offset_right = 30; trishul.offset_bottom = 36
	trishul.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	trishul.add_theme_font_size_override("font_size", 24)
	trishul.add_theme_color_override("font_color", Color(1.0, 0.24, 0.14))
	layout.add_child(trishul)

	var title_plaque = PanelContainer.new()
	title_plaque.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title_plaque.offset_left = -290; title_plaque.offset_top = 30; title_plaque.offset_right = 290; title_plaque.offset_bottom = 112
	title_plaque.add_theme_stylebox_override("panel", _h_style("gold_plaque", 12, 3))
	layout.add_child(title_plaque)

	var tvb = VBoxContainer.new()
	tvb.alignment = BoxContainer.ALIGNMENT_CENTER
	title_plaque.add_child(tvb)

	var t1 = Label.new()
	t1.text = "SUV DIKKI — SPARE BATTERY HARNESS"
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t1.add_theme_font_size_override("font_size", 20)
	t1.add_theme_color_override("font_color", Color(0.98, 0.89, 0.68))
	t1.add_theme_color_override("font_outline_color", Color(0.05, 0.02, 0.01, 1.0))
	t1.add_theme_constant_override("outline_size", 4)
	tvb.add_child(t1)

	var t2 = Label.new()
	t2.text = "── WIRE COMBINATION PUZZLE ──"
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t2.add_theme_font_size_override("font_size", 13)
	t2.add_theme_color_override("font_color", Color(0.95, 0.72, 0.36))
	tvb.add_child(t2)

	# Upper-Right Linked Count Pill
	var cnt_pill = PanelContainer.new()
	cnt_pill.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	cnt_pill.offset_left = -265; cnt_pill.offset_top = 60; cnt_pill.offset_right = -14; cnt_pill.offset_bottom = 104
	cnt_pill.add_theme_stylebox_override("panel", _h_style("crimson_glow", 10, 2))
	layout.add_child(cnt_pill)

	wire_count_lbl = Label.new()
	wire_count_lbl.text = "🔋 WIRES: 0 / 5 LINKED"
	wire_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wire_count_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wire_count_lbl.add_theme_font_size_override("font_size", 14)
	wire_count_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.38))
	cnt_pill.add_child(wire_count_lbl)

	# Main Twin Panels Area
	var stage_hb = HBoxContainer.new()
	stage_hb.set_anchors_preset(Control.PRESET_FULL_RECT)
	stage_hb.offset_left = 138; stage_hb.offset_top = 130; stage_hb.offset_right = -138; stage_hb.offset_bottom = -64
	stage_hb.add_theme_constant_override("separation", 18)
	layout.add_child(stage_hb)

	# Left Panel: Ornate Parchment Wiring Guide Clues
	var clues_frame = PanelContainer.new()
	clues_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clues_frame.size_flags_stretch_ratio = 1.45
	clues_frame.add_theme_stylebox_override("panel", _h_style("parchment_tex", 12, 3))
	stage_hb.add_child(clues_frame)

	var cvb = VBoxContainer.new()
	cvb.alignment = BoxContainer.ALIGNMENT_CENTER
	cvb.add_theme_constant_override("separation", 9)
	clues_frame.add_child(cvb)

	var chdr = Label.new()
	chdr.text = "🔌 BATTERY WIRING MANUAL (सही तार जोड़ने के नियम)"
	chdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chdr.add_theme_font_size_override("font_size", 15)
	chdr.add_theme_color_override("font_color", Color(0.98, 0.88, 0.64))
	chdr.add_theme_color_override("font_outline_color", Color(0.06, 0.02, 0.01, 1.0))
	chdr.add_theme_constant_override("outline_size", 3)
	cvb.add_child(chdr)

	var rules = [
		{"tag": "1. 🔴 RED",    "desc": "सीधा 'PORT A (+12V BUS)' टर्मिनल में जुड़ेगा!", "var": "emerald_glow",   "col": Color(0.72, 1.0, 0.78)},
		{"tag": "2. 🟢 GREEN",  "desc": "हमेशा सबसे आखिरी 'PORT E (GROUND)' में लगाएँ।", "var": "parchment_flat", "col": Color(0.98, 0.90, 0.74)},
		{"tag": "3. 🟡 YELLOW", "desc": "'PORT C' के ठीक नीचे 'PORT D (STARTER)' में जाएगा।", "var": "parchment_flat", "col": Color(0.98, 0.90, 0.74)},
		{"tag": "4. ⚠️ DANGER", "desc": "🔵 BLUE को कभी PORT C या D में न लगाएँ ❌", "var": "crimson_glow",   "col": Color(1.0, 0.72, 0.68)},
		{"tag": "5. 🟣 PURPLE", "desc": "बीच के 'PORT C' में और बाकी 🔵 BLUE -> 'PORT B' में!", "var": "parchment_flat", "col": Color(0.98, 0.90, 0.74)}
	]
	for r in rules:
		var rp = PanelContainer.new()
		rp.add_theme_stylebox_override("panel", _h_style(r["var"], 8, 2))
		cvb.add_child(rp)
		var rhb = HBoxContainer.new()
		rhb.add_theme_constant_override("separation", 10)
		rp.add_child(rhb)
		var rl = Label.new()
		rl.text = r["tag"]
		rl.custom_minimum_size = Vector2(118, 0)
		rl.add_theme_font_size_override("font_size", 15)
		rl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.88))
		rhb.add_child(rl)
		var rd = Label.new()
		rd.text = "➔ " + r["desc"]
		rd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rd.add_theme_font_size_override("font_size", 14)
		rd.add_theme_color_override("font_color", r["col"])
		rhb.add_child(rd)

	wire_hint_lbl = Label.new()
	wire_hint_lbl.text = "💡 बाईं ओर से एक रंग का वायर चुनें, फिर दाहिनी ओर सही PORT पर क्लिक करें!"
	wire_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wire_hint_lbl.add_theme_font_size_override("font_size", 13)
	wire_hint_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	cvb.add_child(wire_hint_lbl)

	# Right Panel: Carved Temple-Stone Shrine Wire Switchboard
	var shrine = PanelContainer.new()
	shrine.custom_minimum_size = Vector2(390, 0)
	shrine.add_theme_stylebox_override("panel", _h_style("shrine_tex", 12, 2))
	stage_hb.add_child(shrine)

	var svb = VBoxContainer.new()
	svb.alignment = BoxContainer.ALIGNMENT_CENTER
	svb.add_theme_constant_override("separation", 10)
	shrine.add_child(svb)

	var p_hdr = Label.new()
	p_hdr.text = "⚡ BATTERY TERMINAL BOX"
	p_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_hdr.add_theme_font_size_override("font_size", 15)
	p_hdr.add_theme_color_override("font_color", Color(0.98, 0.88, 0.66))
	svb.add_child(p_hdr)

	# Fixed Coordinate Board so Line2D cables align pixel-perfectly on every screen!
	var board = Control.new()
	board.custom_minimum_size = Vector2(316, 224)
	svb.add_child(board)

	wire_lines_layer = Control.new()
	wire_lines_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	wire_lines_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	board.add_child(wire_lines_layer)

	wire_plug_btns.clear()
	wire_port_btns.clear()
	for i in range(WIRE_DEFS.size()):
		var wd = WIRE_DEFS[i]
		var wid: String = wd["id"]
		var pb = Button.new()
		pb.text = wd["label"]
		pb.position = Vector2(0, i * 44)
		pb.size = Vector2(124, 38)
		pb.focus_mode = Control.FOCUS_NONE
		pb.add_theme_font_size_override("font_size", 12)
		pb.add_theme_color_override("font_color", Color(1.0, 0.96, 0.90))
		pb.add_theme_stylebox_override("normal", _h_style("obsidian", 8, 2))
		pb.pressed.connect(_on_wire_plug_pressed.bind(wid))
		board.add_child(pb)
		wire_plug_btns[wid] = pb

	for j in range(PORT_DEFS.size()):
		var pd = PORT_DEFS[j]
		var pid: String = pd["id"]
		var tb = Button.new()
		tb.text = "%s\n%s" % [pid, pd["sub"]]
		tb.position = Vector2(198, j * 44)
		tb.size = Vector2(118, 38)
		tb.focus_mode = Control.FOCUS_NONE
		tb.add_theme_font_size_override("font_size", 11)
		tb.add_theme_color_override("font_color", Color(0.98, 0.88, 0.64))
		tb.add_theme_stylebox_override("normal", _h_style("stone_slot", 8, 2))
		tb.pressed.connect(_on_wire_port_pressed.bind(pid))
		board.add_child(tb)
		wire_port_btns[pid] = tb

	var btn_row = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 10)
	svb.add_child(btn_row)

	var test_btn = Button.new()
	test_btn.text = "⚡ TEST & EXTRACT"
	test_btn.custom_minimum_size = Vector2(196, 44)
	test_btn.focus_mode = Control.FOCUS_NONE
	test_btn.add_theme_font_size_override("font_size", 14)
	test_btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.86))
	test_btn.add_theme_stylebox_override("normal", _h_style("ember_btn", 10, 2))
	test_btn.add_theme_stylebox_override("hover", _h_style("crimson_glow", 10, 3))
	test_btn.pressed.connect(_test_wire_combination)
	btn_row.add_child(test_btn)

	var rst_btn = Button.new()
	rst_btn.text = "🔄 RESET"
	rst_btn.custom_minimum_size = Vector2(106, 44)
	rst_btn.focus_mode = Control.FOCUS_NONE
	rst_btn.add_theme_font_size_override("font_size", 13)
	rst_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	rst_btn.add_theme_stylebox_override("normal", _h_style("gold_plaque", 8, 2))
	rst_btn.pressed.connect(_reset_wire_puzzle)
	btn_row.add_child(rst_btn)

	# Bottom Crimson Status Capsule
	var st_pill = PanelContainer.new()
	st_pill.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	st_pill.offset_left = -380; st_pill.offset_top = -54; st_pill.offset_right = 380; st_pill.offset_bottom = -14
	st_pill.add_theme_stylebox_override("panel", _h_style("crimson_glow", 14, 2))
	layout.add_child(st_pill)

	wire_status_lbl = Label.new()
	wire_status_lbl.text = "ⓘ सभी 5 तारों को सही टर्मिनल पोर्ट से जोड़ें, फिर 'TEST & EXTRACT' दबाएँ!"
	wire_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wire_status_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	wire_status_lbl.add_theme_font_size_override("font_size", 14)
	wire_status_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.64))
	st_pill.add_child(wire_status_lbl)

func _open_wire_puzzle() -> void:
	current_phase = Phase.WIRE_PUZZLE_OPEN
	if CheckpointManager:
		CheckpointManager.set_controls_suppressed(true)
	if interact_btn: interact_btn.visible = false
	if subtitle_panel: subtitle_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_reset_wire_puzzle()
	wire_overlay.visible = true

func _reset_wire_puzzle() -> void:
	wire_puzzle_locked = false
	selected_wire_color = ""
	wire_connections.clear()
	for wd in WIRE_DEFS:
		wire_connections[wd["id"]] = ""
	wire_status_lbl.text = "ⓘ सभी 5 तारों को सही टर्मिनल पोर्ट से जोड़ें, फिर 'TEST & EXTRACT' दबाएँ!"
	wire_status_lbl.add_theme_color_override("font_color", Color(0.98, 0.88, 0.64))
	_refresh_wire_ui()

func _on_wire_plug_pressed(wid: String) -> void:
	if wire_puzzle_locked:
		return
	_play_click(1.25)
	selected_wire_color = "" if selected_wire_color == wid else wid
	_refresh_wire_ui()

func _on_wire_port_pressed(pid: String) -> void:
	if wire_puzzle_locked:
		return
	_play_click(1.1)
	if selected_wire_color != "":
		# Unplug any existing wire currently attached to pid
		for k in wire_connections.keys():
			if wire_connections[k] == pid:
				wire_connections[k] = ""
		wire_connections[selected_wire_color] = pid
		selected_wire_color = ""
	else:
		# Allow tapping a connected port to unplug it cleanly
		for k in wire_connections.keys():
			if wire_connections[k] == pid:
				wire_connections[k] = ""
				selected_wire_color = k
				break
	_refresh_wire_ui()

func _refresh_wire_ui() -> void:
	for ch in wire_lines_layer.get_children():
		ch.queue_free()

	var linked_cnt: int = 0
	for i in range(WIRE_DEFS.size()):
		var wd = WIRE_DEFS[i]
		var wid: String = wd["id"]
		var pid: String = wire_connections.get(wid, "")
		var btn: Button = wire_plug_btns[wid]
		if selected_wire_color == wid:
			btn.add_theme_stylebox_override("normal", _h_style("ember_btn", 8, 3))
		elif pid != "":
			linked_cnt += 1
			btn.add_theme_stylebox_override("normal", _h_style("gold_plaque", 8, 2))
		else:
			btn.add_theme_stylebox_override("normal", _h_style("obsidian", 8, 2))

		if pid != "":
			var p_idx: int = -1
			for j in range(PORT_DEFS.size()):
				if PORT_DEFS[j]["id"] == pid:
					p_idx = j
					break
			if p_idx >= 0:
				var y0: float = float(i) * 44.0 + 19.0
				var y1: float = float(p_idx) * 44.0 + 19.0
				var ln = Line2D.new()
				ln.width = 5.0
				ln.default_color = wd["col"]
				ln.add_point(Vector2(124.0, y0))
				ln.add_point(Vector2(150.0, y0))
				ln.add_point(Vector2(172.0, y1))
				ln.add_point(Vector2(198.0, y1))
				wire_lines_layer.add_child(ln)

	for j in range(PORT_DEFS.size()):
		var pid: String = PORT_DEFS[j]["id"]
		var tb: Button = wire_port_btns[pid]
		var connected_w := ""
		for k in wire_connections.keys():
			if wire_connections[k] == pid:
				connected_w = k
				break
		if connected_w != "":
			tb.add_theme_stylebox_override("normal", _h_style("gold_plaque", 8, 2))
			tb.text = "%s ✓\n[%s]" % [pid, connected_w]
		elif selected_wire_color != "":
			tb.add_theme_stylebox_override("normal", _h_style("crimson_glow", 8, 2))
			tb.text = "%s\n➕ %s" % [pid, PORT_DEFS[j]["sub"]]
		else:
			tb.add_theme_stylebox_override("normal", _h_style("stone_slot", 8, 2))
			tb.text = "%s\n%s" % [pid, PORT_DEFS[j]["sub"]]

	wire_count_lbl.text = "🔋 WIRES: %d / 5 LINKED" % linked_cnt

func _test_wire_combination() -> void:
	if wire_puzzle_locked:
		return
	var linked_all = true
	var wrong_list: Array[String] = []
	for wd in WIRE_DEFS:
		var wid: String = wd["id"]
		var cur_p: String = wire_connections.get(wid, "")
		if cur_p == "":
			linked_all = false
		elif cur_p != wd["target"]:
			wrong_list.append(wid)

	if not linked_all:
		_play_click(0.65)
		wire_status_lbl.text = "⚠️ पहले सभी 5 रंगों के तार किसी न किसी PORT से जोड़ें!"
		wire_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.30))
		return

	if wrong_list.size() > 0:
		_play_click(0.55)
		if audio_flicker and audio_flicker.stream: audio_flicker.play()
		wire_status_lbl.text = "❌ शॉर्ट सर्किट! %d तार गलत जुड़े हैं (%s) — बाईं तरफ नियम देखें!" % [wrong_list.size(), ", ".join(wrong_list)]
		wire_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.38, 0.32))
		return

	# SUCCESS!
	wire_puzzle_locked = true
	battery_solved = true
	_play_click(1.45)
	if audio_engine_start and audio_engine_start.stream:
		audio_engine_start.play()
	wire_status_lbl.text = "🔋 PERFECT WIRING! एक्स्ट्रा बैटरी सुरक्षित निकल गई! ड्राइवर चाचा को दें..."
	wire_status_lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.58))
	await get_tree().create_timer(1.5).timeout
	wire_overlay.visible = false
	_complete_battery_handover()

func _complete_battery_handover() -> void:
	current_phase = Phase.BATTERY_HANDOVER
	if CheckpointManager:
		CheckpointManager.set_controls_suppressed(true)
	if dikki_beacon: dikki_beacon.visible = false
	if car_spare_battery: car_spare_battery.visible = false
	if car_boot_light: car_boot_light.light_energy = 0.0
	if car_boot_pivot:
		var tw_bc = create_tween()
		tw_bc.tween_property(car_boot_pivot, "rotation_degrees:x", 0.0, 0.7)
	if daksh_hand_battery:
		daksh_hand_battery.visible = true

	banner_label.text = "🔋 दक्ष बैटरी लेकर बस ड्राइवर चाचा के पास जा रहा है..."
	status_badge_lbl.text = "🔧 BUS FIX"

	# Move Camera cleanly to front-left of bus so player watches Daksh deliver battery & Bus recover!
	var tw_cam = create_tween()
	tw_cam.set_parallel(true)
	tw_cam.tween_property(player_root, "position", Vector3(-2.65, 0.0, -7.85), 1.4)
	tw_cam.tween_property(player_root, "rotation:y", -PI * 0.74, 1.4)
	tw_cam.tween_property(cam, "position", Vector3(0.3, 0.45, 3.3), 1.4)

	# Daksh walks cleanly around left side of bus front to Driver Uncle
	var wp1 = Vector3(-1.85, 0.0, -5.85)
	var goal_drv = pos_driver_out + Vector3(-0.78, 0.0, 0.08)
	daksh_walking = true
	standing_daksh.rotation.y = atan2(wp1.x - standing_daksh.position.x, wp1.z - standing_daksh.position.z)
	var tw_dw = create_tween()
	tw_dw.tween_property(standing_daksh, "position", wp1, 1.2)
	tw_dw.tween_callback(func():
		standing_daksh.rotation.y = atan2(goal_drv.x - standing_daksh.position.x, goal_drv.z - standing_daksh.position.z)
	)
	tw_dw.tween_property(standing_daksh, "position", goal_drv, 1.1)
	await tw_dw.finished
	daksh_walking = false
	standing_daksh.rotation.y = atan2(standing_driver.position.x - standing_daksh.position.x, standing_driver.position.z - standing_daksh.position.z)
	standing_driver.rotation.y = atan2(standing_daksh.position.x - standing_driver.position.x, standing_daksh.position.z - standing_driver.position.z)

	_run_dialogue_sequence([
		{
			"speaker": "😎 दक्ष (DAKSH) — [बैटरी ड्राइवर चाचा को सौंपते हुए]",
			"avatar": tex_avatar_daksh,
			"color": Color(0.28, 0.95, 0.72),
			"voice": "bj_give_bat_daksh",
			"text": "\"चाचा, ये हमारी गाड़ी की एक्स्ट्रा बैटरी रख लो! अब बस स्टार्ट हो जाएगी और आप सभी यात्रियों को लेकर सुरक्षित निकल सकते हो!\""
		},
		{
			"speaker": "🧑‍✈️ ड्राइवर चाचा (DRIVER) — [खुशी से बैटरी लगाते हुए]",
			"avatar": tex_avatar_mission,
			"color": Color(1.0, 0.72, 0.30),
			"voice": "bj_give_bat_driver",
			"text": "\"अरे वाह बेटा, भगवान तुम्हारा भला करे! लो बैटरी लग गई और बस भी चालू हो गई! तुम पांचों बच्चे भी भानगढ़ संभलकर जाना!\""
		}
	], _fix_bus_and_finish)

func _fix_bus_and_finish() -> void:
	if daksh_hand_battery:
		daksh_hand_battery.visible = false
	is_broken_down = false
	for sp in smoke_puffs:
		sp["node"].visible = false
	for hl in hazard_lights:
		hl.light_energy = 0.0
	for ol in interior_lights:
		ol.light_energy = 1.15
	if hood_pivot:
		var tw_h = create_tween()
		tw_h.tween_property(hood_pivot, "rotation_degrees:x", 0.0, 0.7)
	if audio_engine_start and audio_engine_start.stream:
		audio_engine_start.play()
	await get_tree().create_timer(0.85).timeout
	if audio_horn and audio_horn.stream:
		audio_horn.play()
	# Fellow passengers head back into the fixed bus!
	for p in standing_passengers:
		var tw_p = create_tween()
		tw_p.tween_property(p, "position", Vector3(-1.85, 0.0, -4.0), 1.4)
		tw_p.tween_callback(func(): p.visible = false)
	await get_tree().create_timer(1.5).timeout
	_set_bus_door_open(false)
	await get_tree().create_timer(0.6).timeout
	_finish_chapter()

func _finish_chapter() -> void:
	current_phase = Phase.MISSION_COMPLETE
	if CheckpointManager:
		CheckpointManager.set_controls_suppressed(true)
	end_card.visible = true

# ==============================================================
# 8. DIALOGUE ENGINE & TOASTS
# ==============================================================
func _run_dialogue_sequence(lines: Array[Dictionary], on_done: Callable) -> void:
	active_dialogues = lines
	dialogue_idx = 0
	dialogue_done_callback = on_done
	_show_current_dialogue()

func _show_current_dialogue() -> void:
	if dialogue_idx >= active_dialogues.size():
		if subtitle_panel: subtitle_panel.visible = false
		if audio_voice: audio_voice.stop()
		can_advance_dialogue = false
		if dialogue_done_callback.is_valid():
			dialogue_done_callback.call()
		return

	can_advance_dialogue = false
	var d = active_dialogues[dialogue_idx]
	subtitle_panel.visible = true
	speaker_label.text = d["speaker"]
	speaker_label.add_theme_color_override("font_color", d["color"])
	dialogue_label.text = d["text"]
	avatar_rect.texture = d["avatar"]

	if d.get("voice", "") != "":
		_play_voice(d["voice"])
	else:
		_play_click(1.05)

	await get_tree().create_timer(0.35).timeout
	can_advance_dialogue = true

func _advance_dialogue() -> void:
	if not can_advance_dialogue:
		return
	dialogue_idx += 1
	_show_current_dialogue()

func _show_toast(msg: String, duration: float = 3.5) -> void:
	if not toast_panel or not toast_label:
		return
	toast_label.text = msg
	toast_panel.visible = true
	toast_timer = duration

# ==============================================================
# 9. INPUT, CAMERA LOOK, DRIVING LOOP & WALKABLE BUS/FOREST PHYSICS
# ==============================================================
func _input(event: InputEvent) -> void:
	if subtitle_panel and subtitle_panel.visible and can_advance_dialogue:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER]:
			_advance_dialogue()
			get_viewport().set_input_as_handled()
			return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_V:
			_toggle_view_mode()
		elif event.keycode == KEY_E and current_phase in [Phase.DISEMBARK_AND_EXPLORE, Phase.DIKKI_PUZZLE_READY]:
			_trigger_interaction()
		elif event.keycode == KEY_F and current_phase in [Phase.DISEMBARK_AND_EXPLORE, Phase.DIKKI_PUZZLE_READY]:
			flashlight_on = not flashlight_on
			if player_flashlight: player_flashlight.visible = flashlight_on
			_play_click(1.25)

	if current_phase in [Phase.JUNGLE_DRIVE, Phase.DISEMBARK_AND_EXPLORE, Phase.DIKKI_PUZZLE_READY]:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and event.position.y > 110 and event.position.y < 540:
				is_dragging_look = true
			elif not event.pressed:
				is_dragging_look = false
		elif event is InputEventMouseMotion and is_dragging_look:
			if current_phase == Phase.JUNGLE_DRIVE:
				look_yaw = clampf(look_yaw - event.relative.x * 0.0045, -1.6, 1.8)
				look_pitch = clampf(look_pitch - event.relative.y * 0.0035, -0.45, 0.35)
			else:
				player_yaw -= event.relative.x * 0.0045
				look_pitch = clampf(look_pitch - event.relative.y * 0.0035, -0.55, 0.38)
		elif event is InputEventScreenTouch:
			if event.pressed and drag_touch_id == -1 and event.position.x > 290 and event.position.x < 940 and event.position.y > 110:
				drag_touch_id = event.index
			elif not event.pressed and event.index == drag_touch_id:
				drag_touch_id = -1
		elif event is InputEventScreenDrag and event.index == drag_touch_id:
			if current_phase == Phase.JUNGLE_DRIVE:
				look_yaw = clampf(look_yaw - event.relative.x * 0.0055, -1.6, 1.8)
				look_pitch = clampf(look_pitch - event.relative.y * 0.004, -0.45, 0.35)
			else:
				player_yaw -= event.relative.x * 0.0055
				look_pitch = clampf(look_pitch - event.relative.y * 0.004, -0.55, 0.38)

func _toggle_view_mode() -> void:
	if current_phase in [Phase.BOARD_AND_DEPART, Phase.JUNGLE_DRIVE]:
		seat_view_fp = not seat_view_fp
		_apply_seat_camera()
	elif current_phase in [Phase.DISEMBARK_AND_EXPLORE, Phase.DIKKI_PUZZLE_READY]:
		is_first_person = not is_first_person
		if player_visual:
			player_visual.visible = not is_first_person
		cam.position = Vector3(0.0, 0.04, -0.05) if is_first_person else Vector3(0.0, 0.20, 2.2)

func _process(delta: float) -> void:
	anim_time += delta

	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0 and toast_panel:
			toast_panel.visible = false

	# Scroll Night Jungle chunks smoothly past the bus!
	if bus_speed > 0.05:
		bus_speed = lerpf(bus_speed, target_bus_speed, delta * 1.4)
		var dz = bus_speed * delta
		for ch in jungle_chunks:
			ch.position.z += dz
			if ch.position.z > 96.0:
				ch.position.z -= float(CHUNK_COUNT) * CHUNK_LEN
		# Spin bus wheels realistically
		for wm in wheel_meshes:
			wm.rotate_x(-dz / 0.48)
		# Gentle suspension sway
		if bus_body:
			bus_body.position.y = sin(anim_time * 9.5) * 0.018
			bus_body.rotation.z = sin(anim_time * 3.1) * 0.008
		if steering_wheel:
			steering_wheel.rotation.y = sin(anim_time * 1.6) * 0.14
	else:
		if bus_body:
			bus_body.position.y = lerpf(bus_body.position.y, 0.0, delta * 4.0)
			bus_body.rotation.z = lerpf(bus_body.rotation.z, 0.0, delta * 4.0)

	# Breakdown Hazard Blinkers + Radiator Smoke Puffs!
	if is_broken_down:
		hazard_timer += delta
		if hazard_timer >= 0.45:
			hazard_timer = 0.0
			hazard_on = not hazard_on
			for hm in hazard_meshes:
				hm.material = _create_mat(
					Color(1.0, 0.55, 0.08) if hazard_on else Color(0.28, 0.10, 0.02),
					0.2, 0.0,
					Color(1.0, 0.45, 0.04) if hazard_on else Color.BLACK,
					3.5 if hazard_on else 0.0
				)
			for hl in hazard_lights:
				hl.light_energy = 2.4 if hazard_on else 0.0

		for sp in smoke_puffs:
			sp["t"] += delta * 0.85
			if sp["t"] > 2.6:
				sp["t"] = 0.0
			var p_node: CSGSphere3D = sp["node"]
			var frac = sp["t"] / 2.6
			p_node.position = Vector3(sp["ox"] + sin(anim_time * 2.0 + sp["ox"]) * 0.25, 1.38 + frac * 2.2, -5.50 - frac * 0.45)
			var sc = 0.45 + frac * 1.45
			p_node.scale = Vector3(sc, sc, sc)

	if friends_beacon and friends_beacon.visible:
		friends_beacon.scale.x = 1.0 + sin(anim_time * 3.5) * 0.14
		friends_beacon.scale.z = friends_beacon.scale.x
	if dikki_beacon and dikki_beacon.visible:
		dikki_beacon.scale.x = 1.0 + sin(anim_time * 3.5) * 0.14
		dikki_beacon.scale.z = dikki_beacon.scale.x

	if car_driving_in:
		for cwm in car_wheel_meshes:
			cwm.rotate_x(-delta * 18.0)
	if daksh_walking:
		_animate_limbs(standing_daksh, anim_time, true)
	elif standing_daksh and standing_daksh.visible:
		_animate_limbs(standing_daksh, anim_time, false)
	if shivam_walking:
		_animate_limbs(standing_shivam, anim_time + 0.35, true)
	elif standing_shivam and standing_shivam.visible:
		_animate_limbs(standing_shivam, anim_time, false)

	# Phase-specific updates
	if current_phase in [Phase.BOARD_AND_DEPART, Phase.JUNGLE_DRIVE]:
		player_root.rotation.y = look_yaw
		cam_pivot.rotation.x = look_pitch
		if current_phase == Phase.JUNGLE_DRIVE:
			drive_elapsed += delta
			status_badge_lbl.text = "🌲 %d KM/H | %ds" % [int(bus_speed * 2.4), max(0, 15 - int(drive_elapsed))]
			if drive_elapsed >= 2.8 and drive_dialog_step == 0:
				drive_dialog_step = 1
				_trigger_single_bubble("🎒 तू (YOU / खिलाड़ी)", tex_avatar_player, Color(0.35, 0.95, 1.0), "bj_drive_player", "\"देखो भाई! शहर छूट गया और अब दोनों तरफ सिर्फ़ घना अँधेरा जंगल है... हवा भी कितनी ठंडी हो गई है!\"")
			elif drive_elapsed >= 8.5 and drive_dialog_step == 1:
				drive_dialog_step = 2
				_trigger_single_bubble("🧢 साहिल (SAHIL)", tex_avatar_sahil, Color(1.0, 0.85, 0.30), "bj_drive_sahil", "\"भानगढ़ वाला हाईवे सुनसान होता है भाई... बस इसी तरह चलती रहे तो आधी रात से पहले ही पहुँच जाएंगे!\"")
			elif drive_elapsed >= 14.5:
				_trigger_breakdown_event()

	elif current_phase in [Phase.DISEMBARK_AND_EXPLORE, Phase.DIKKI_PUZZLE_READY]:
		_handle_explore_movement(delta)
		_update_explore_prompts()

func _trigger_single_bubble(spk: String, av: Texture2D, col: Color, v_key: String, txt: String) -> void:
	if not subtitle_panel:
		return
	subtitle_panel.visible = true
	speaker_label.text = spk
	speaker_label.add_theme_color_override("font_color", col)
	dialogue_label.text = txt
	avatar_rect.texture = av
	can_advance_dialogue = false
	_play_voice(v_key)
	await get_tree().create_timer(4.6).timeout
	if current_phase == Phase.JUNGLE_DRIVE and dialogue_label.text == txt:
		subtitle_panel.visible = false

func _handle_explore_movement(delta: float) -> void:
	var input_dir = Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or Input.is_action_pressed("move_left") or Input.is_action_pressed("ui_left"):
		input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or Input.is_action_pressed("move_right") or Input.is_action_pressed("ui_right"):
		input_dir.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_action_pressed("move_forward") or Input.is_action_pressed("ui_up"):
		input_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Input.is_action_pressed("move_backward") or Input.is_action_pressed("ui_down"):
		input_dir.y += 1.0

	player_root.rotation.y = player_yaw
	cam_pivot.rotation.x = look_pitch

	var is_moving = input_dir.length() > 0.05
	if is_moving:
		input_dir = input_dir.normalized()
		var basis_fwd = player_root.transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)
		var spd = SPRINT_SPEED if (Input.is_key_pressed(KEY_SHIFT) or Input.is_action_pressed("sprint")) else WALK_SPEED
		var next_pos = player_pos + basis_fwd * spd * delta
		player_pos = _clamp_bus_and_forest_walk(next_pos)
		player_root.position = player_pos

		if not is_first_person:
			var move_yaw = atan2(basis_fwd.x, basis_fwd.z) - player_yaw
			player_visual.rotation.y = lerp_angle(player_visual.rotation.y, move_yaw, delta * 10.0)

		if audio_footstep and audio_footstep.stream and not audio_footstep.playing:
			audio_footstep.pitch_scale = randf_range(0.92, 1.08)
			audio_footstep.play()

		if not player_exited_bus and player_pos.y < 0.20 and player_pos.x < -1.45:
			player_exited_bus = true
			banner_label.text = "🌲 यात्री व ड्राइवर से बात करें — फिर साहिल और आशुतोष के पास जाएँ!"
			_show_toast("🔦 जंगल में बस के आगे खड़े साहिल और आशुतोष से बात करें (या पहले ड्राइवर/यात्रियों से पूछें)!", 4.5)
	else:
		if not is_first_person:
			player_visual.rotation.y = lerp_angle(player_visual.rotation.y, PI, delta * 6.0)

	_animate_limbs(player_visual, anim_time, is_moving)

func _clamp_bus_and_forest_walk(pos: Vector3) -> Vector3:
	var p2 = Vector2(pos.x, pos.z)
	var cur_on_bus = (player_pos.y > 0.35) or (p2.x > -1.35 and p2.x < 0.35 and p2.y > -4.6 and p2.y < 3.4)

	# Doorway Stairwell Ramp Zone (seamlessly bridges Aisle X=-0.22 down to Road X=-1.65)
	var ramp_zone := Rect2(-1.65, DOOR_Z_MIN, 1.45, DOOR_Z_MAX - DOOR_Z_MIN)
	if ramp_zone.has_point(p2) and (player_pos.y > 0.05 or p2.x > -1.55):
		var t = clampf((p2.x - (-1.65)) / (-0.22 - (-1.65)), 0.0, 1.0)
		return Vector3(p2.x, t * BUS_FLOOR_Y, p2.y)

	# Inside Bus Aisle Zone
	var aisle_zone := Rect2(-0.24, -4.45, 0.48, 7.65)
	if player_pos.y > 0.72 and not player_exited_bus:
		if ramp_zone.has_point(p2):
			var t = clampf((p2.x - (-1.65)) / (-0.22 - (-1.65)), 0.0, 1.0)
			return Vector3(p2.x, t * BUS_FLOOR_Y, p2.y)
		var cx = clampf(p2.x, aisle_zone.position.x, aisle_zone.end.x)
		var cz = clampf(p2.y, aisle_zone.position.y, aisle_zone.end.y)
		return Vector3(cx, BUS_FLOOR_Y, cz)

	# Outside Dark Forest Road Zone (collides cleanly around Bus Body)
	p2.x = clampf(p2.x, ROAD_WALK_BOUNDS.position.x, ROAD_WALK_BOUNDS.end.x)
	p2.y = clampf(p2.y, ROAD_WALK_BOUNDS.position.y, ROAD_WALK_BOUNDS.end.y)

	if BUS_OUTSIDE_COLLIDER.has_point(p2) and not cur_on_bus:
		var d_left = absf(p2.x - BUS_OUTSIDE_COLLIDER.position.x)
		var d_right = absf(p2.x - BUS_OUTSIDE_COLLIDER.end.x)
		var d_top = absf(p2.y - BUS_OUTSIDE_COLLIDER.position.y)
		var d_bot = absf(p2.y - BUS_OUTSIDE_COLLIDER.end.y)
		var m = minf(minf(d_left, d_right), minf(d_top, d_bot))
		if m == d_left: p2.x = BUS_OUTSIDE_COLLIDER.position.x - 0.05
		elif m == d_right: p2.x = BUS_OUTSIDE_COLLIDER.end.x + 0.05
		elif m == d_top: p2.y = BUS_OUTSIDE_COLLIDER.position.y - 0.05
		else: p2.y = BUS_OUTSIDE_COLLIDER.end.y + 0.05

	if daksh_car and daksh_car.visible:
		var local_c := daksh_car.to_local(Vector3(p2.x, 0.0, p2.y))
		var suv_box := Rect2(-1.12, -2.35, 2.24, 4.55)
		if suv_box.has_point(Vector2(local_c.x, local_c.z)):
			var dx = (suv_box.position.x - 0.05) if local_c.x < 0.0 else (suv_box.end.x + 0.05)
			var dz = (suv_box.position.y - 0.05) if local_c.z < 0.0 else (suv_box.end.y + 0.05)
			if absf(local_c.x - dx) < absf(local_c.z - dz):
				local_c.x = dx
			else:
				local_c.z = dz
			var w_c := daksh_car.to_global(local_c)
			p2 = Vector2(w_c.x, w_c.z)

	return Vector3(p2.x, 0.0, p2.y)

func _update_explore_prompts() -> void:
	active_interact_id = ""
	var p_txt = ""

	if current_phase == Phase.DIKKI_PUZZLE_READY:
		if player_pos.distance_to(pos_dikki_interact) < 3.4:
			active_interact_id = "open_dikki_wires"
			p_txt = "🔌 [E] डिक्की से बैटरी के वायर जोड़ें (MINI-GAME)"
	elif not player_exited_bus and player_pos.distance_to(Vector3(-0.9, BUS_FLOOR_Y, -4.0)) < 2.2:
		active_interact_id = "exit_door"
		p_txt = "🚪 [E] बस से नीचे जंगल की सड़क पर उतरें"
	elif player_exited_bus:
		if player_pos.distance_to(pos_friends_gather) < 2.8:
			active_interact_id = "talk_friends"
			p_txt = "🗣️ [E] साहिल और आशुतोष से बात करें (आगे क्या करें?)"
		elif player_pos.distance_to(pos_driver_out) < 2.5:
			active_interact_id = "talk_driver"
			p_txt = "🧑‍✈️ [E] ड्राइवर चाचा से पूछें (बस कैसे खराब हुई?)"
		elif player_pos.distance_to(pos_passengers_out) < 2.8:
			active_interact_id = "talk_passengers"
			p_txt = "👥 [E] परेशान यात्रियों से बात करें"
		elif player_pos.distance_to(pos_hood_out) < 2.5:
			active_interact_id = "check_engine"
			p_txt = "🔧 [E] धुआँ देते इंजन को देखें"

	if active_interact_id != "":
		interact_btn.visible = true
		interact_label.text = p_txt
	else:
		interact_btn.visible = false

func _trigger_interaction() -> void:
	if active_interact_id == "":
		return
	_play_click(1.15)
	if active_interact_id == "exit_door":
		player_exited_bus = true
		player_pos = Vector3(-2.15, 0.0, -4.0)
		player_root.position = player_pos
		banner_label.text = "🌲 यात्री व ड्राइवर से बात करें — फिर साहिल और आशुतोष के पास जाएँ!"
		_show_toast("🔦 आगे हेडलाइट के पास साहिल और आशुतोष खड़े हैं—या ड्राइवर/यात्रियों से बात करें!", 4.2)
	elif active_interact_id == "talk_driver":
		talked_driver = true
		_play_voice("bj_npc_driver")
		_show_toast("🧑‍✈️ ड्राइवर: \"बेटा रेडिएटर फट गया और नेटवर्क भी नहीं है! सुबह से पहले कोई मदद नहीं मिलेगी!\"", 5.0)
	elif active_interact_id == "talk_passengers":
		talked_passenger = true
		_play_voice("bj_npc_passenger")
		_show_toast("👩 यात्री: \"हे भगवान! यह भानगढ़ वाला घना जंगल है... रात के समय यहाँ फँसना बहुत डरावना है!\"", 5.0)
	elif active_interact_id == "check_engine":
		checked_engine = true
		_show_toast("🔧 इंजन से तेज़ भाप और काला धुआँ निकल रहा है — बस अब आगे एक इंच भी नहीं चल सकती!", 4.0)
	elif active_interact_id == "talk_friends":
		_start_stuck_convo()
	elif active_interact_id == "open_dikki_wires":
		_open_wire_puzzle()
