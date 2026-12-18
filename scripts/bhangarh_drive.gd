extends Node3D

# ==============================================================
# BHANGARH_DRIVE.GD — CHAPTER 10
# 1. All 5 Friends (Player, Daksh, Shivam, Sahil, Aashutosh) board the Rescue SUV
#    - Protagonist sits in Driver Seat (+X), Daksh beside, Sahil/Aashutosh/Shivam rear bench
# 2. Playable Haunted Night Jungle Highway Driving (Vehicle controls + 1st/3rd Person POV)
# 3. Dramatic "⏳ 5 HOURS LATER" time-skip sequence -> Bhangarh Outskirts cliffhanger
# ==============================================================

enum Phase {
	BOARD_CAR,
	PLAYABLE_DRIVE,
	TIME_SKIP_5HR,
	BHANGARH_APPROACH,
	MISSION_COMPLETE
}

var current_phase: Phase = Phase.BOARD_CAR

# --- DRIVING PHYSICS CONSTANTS ---
const DRIVE_MAX_SPEED: float = 28.0
const DRIVE_ACCEL: float = 12.5
const DRIVE_BRAKE: float = 20.0
const DRIVE_TARGET_Z: float = -245.0
const APPROACH_START_Z: float = -305.0
const SIGN_500M_Z: float = -345.0
const JUNCTION_Z: float = -668.0
const LEFT_ROAD_GOAL_X_OFF: float = -44.0

var junction_x: float = 0.0
var approach_stage: int = 0
var blood_board_light: OmniLight3D

var car_pos: Vector3 = Vector3(0.0, 0.0, 0.0)
var car_yaw: float = 0.0
var car_speed: float = 0.0
var steer_input: float = 0.0
var is_cockpit_pov: bool = true
var look_yaw_off: float = 0.0
var look_pitch_off: float = -0.04
var is_dragging_look: bool = false
var drag_touch_id: int = -1
var anim_time: float = 0.0
var drive_chat_stage: int = 0

# --- NODES ---
var world_env: WorldEnvironment
var moon_light: DirectionalLight3D

var suv_root: Node3D
var suv_body: Node3D
var steering_wheel: Node3D
var door_l_pivot: Node3D
var door_r_pivot: Node3D
var wheel_meshes: Array[MeshInstance3D] = []
var cam_pivot: Node3D
var cam: Camera3D

var seat_player: Node3D
var seat_daksh: Node3D
var seat_sahil: Node3D
var seat_aashu: Node3D
var seat_shivam: Node3D

var out_friends: Array[Node3D] = []
var standing_walking: bool = false

# --- AUDIO ---
var audio_engine: AudioStreamPlayer
var audio_engine_start: AudioStreamPlayer
var audio_door_open: AudioStreamPlayer
var audio_door_close: AudioStreamPlayer
var audio_horn: AudioStreamPlayer
var audio_ambience: AudioStreamPlayer
var audio_boom: AudioStreamPlayer
var audio_click: AudioStreamPlayer
var audio_voice: AudioStreamPlayer
var voice_streams: Dictionary = {}

# --- UI ---
var ui_root: CanvasLayer
var mission_banner: PanelContainer
var banner_label: Label
var speed_label: Label
var view_btn: Button
var skip_btn: Button
var subtitle_panel: PanelContainer
var avatar_rect: TextureRect
var speaker_label: Label
var dialogue_label: Label
var advance_tip: Label
var toast_panel: PanelContainer
var toast_label: Label
var toast_timer: float = 0.0

var fade_overlay: ColorRect
var time_skip_card: PanelContainer
var time_skip_title: Label
var time_skip_sub: Label
var end_card: PanelContainer

var active_dialogues: Array[Dictionary] = []
var dialogue_idx: int = 0
var can_advance_dialogue: bool = false
var dialogue_done_callback: Callable

var tex_avatar_player: Texture2D
var tex_avatar_sahil: Texture2D
var tex_avatar_aashu: Texture2D
var tex_avatar_daksh: Texture2D
var tex_avatar_shivam: Texture2D
var tex_sahil_shirt: Texture2D

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if CheckpointManager:
		CheckpointManager.set_money(3000, false)
		CheckpointManager.set_control_mode("vehicle")
		CheckpointManager.set_controls_suppressed(true)

	tex_avatar_player = load("res://textures/avatar_player.png")
	tex_avatar_sahil = load("res://textures/avatar_sahil.png")
	tex_avatar_aashu = load("res://textures/avatar_aashutosh.png")
	tex_sahil_shirt = load("res://textures/tex_sahil_shirt.png")
	tex_avatar_daksh = _make_friend_avatar_tex(Color(0.12, 0.78, 0.62), Color(0.12, 0.42, 0.36), false)
	tex_avatar_shivam = _make_friend_avatar_tex(Color(1.0, 0.62, 0.22), Color(0.54, 0.14, 0.18), true)

	_setup_atmosphere()
	_setup_audio()
	_build_highway_world()
	_build_playable_suv()
	_build_outside_cast()
	_build_ui()

	_start_boarding_sequence()

# ==============================================================
# 1. ATMOSPHERE & AUDIO
# ==============================================================
func _road_center_x(z_pos: float) -> float:
	if z_pos < -280.0:
		return sin(-280.0 * 0.022) * 5.2
	return sin(z_pos * 0.022) * 5.2

func _setup_atmosphere() -> void:
	world_env = WorldEnvironment.new()
	var env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.018, 0.032)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.20, 0.21, 0.30)
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.045, 0.08)
	env.fog_density = 0.022
	env.glow_enabled = true
	env.glow_intensity = 0.75
	env.glow_bloom = 0.18
	world_env.environment = env
	add_child(world_env)

	moon_light = DirectionalLight3D.new()
	moon_light.light_color = Color(0.75, 0.80, 1.0)
	moon_light.light_energy = 0.58
	moon_light.rotation_degrees = Vector3(-36.0, 26.0, 0.0)
	add_child(moon_light)

	var moon = CSGSphere3D.new()
	moon.radius = 5.5
	moon.position = Vector3(-42.0, 38.0, -320.0)
	moon.material = _create_mat(Color(1.0, 0.35, 0.22), 0.2, 0.0, Color(1.0, 0.28, 0.16), 2.8)
	add_child(moon)

func _load_audio_safe(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		return load(path)
	return null

func _setup_audio() -> void:
	var a_root = Node.new()
	a_root.name = "DriveAudio"
	add_child(a_root)

	audio_ambience = AudioStreamPlayer.new()
	audio_ambience.stream = _load_audio_safe("res://audio/bhangarh_ambience.wav")
	audio_ambience.volume_db = -12.0
	a_root.add_child(audio_ambience)
	if audio_ambience.stream: audio_ambience.play()

	audio_engine = AudioStreamPlayer.new()
	audio_engine.stream = _load_audio_safe("res://audio/car_engine_loop.wav")
	audio_engine.volume_db = -10.0
	audio_engine.pitch_scale = 0.90
	a_root.add_child(audio_engine)

	audio_engine_start = AudioStreamPlayer.new()
	audio_engine_start.stream = _load_audio_safe("res://audio/car_engine_start.wav")
	audio_engine_start.volume_db = -3.0
	a_root.add_child(audio_engine_start)

	audio_door_open = AudioStreamPlayer.new()
	audio_door_open.stream = _load_audio_safe("res://audio/car_door_open.wav")
	audio_door_open.volume_db = -2.0
	a_root.add_child(audio_door_open)

	audio_door_close = AudioStreamPlayer.new()
	audio_door_close.stream = _load_audio_safe("res://audio/car_door_close.wav")
	audio_door_close.volume_db = -2.0
	a_root.add_child(audio_door_close)

	audio_horn = AudioStreamPlayer.new()
	audio_horn.stream = _load_audio_safe("res://audio/van_horn.wav")
	audio_horn.volume_db = -5.0
	a_root.add_child(audio_horn)

	audio_boom = AudioStreamPlayer.new()
	audio_boom.stream = _load_audio_safe("res://audio/chapter_boom.wav")
	audio_boom.volume_db = -1.0
	a_root.add_child(audio_boom)

	audio_click = AudioStreamPlayer.new()
	audio_click.stream = _load_audio_safe("res://audio/fir_stamp.wav")
	audio_click.volume_db = -8.0
	a_root.add_child(audio_click)

	audio_voice = AudioStreamPlayer.new()
	audio_voice.volume_db = 4.5
	a_root.add_child(audio_voice)

	for k in ["bd_board_daksh", "bd_drive_daksh", "bd_drive_aashu", "bd_5hr_later", "bd_500m_sign", "bd_warn_board", "bd_left_turn"]:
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
# 2. MATERIALS & WINDING JUNGLE-TO-BHANGARH HIGHWAY WORLD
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

func _make_highway_500m_tex() -> ImageTexture:
	var w = 512
	var h = 256
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 5005
	for y in range(h):
		for x in range(w):
			var edge = x < 14 or x >= w - 14 or y < 14 or y >= h - 14
			var inner = x < 22 or x >= w - 22 or y < 22 or y >= h - 22
			var col = Color(0.05, 0.30, 0.14)
			if not edge and inner:
				col = Color(0.90, 0.90, 0.86)
			elif edge:
				col = Color(0.04, 0.20, 0.09)
			var grime = rng.randf_range(-0.03, 0.03)
			if y > h - 55 and rng.randf() < 0.35:
				col = col.lerp(Color(0.16, 0.13, 0.09), 0.35)
			img.set_pixel(x, y, Color(clampf(col.r + grime, 0.0, 1.0), clampf(col.g + grime, 0.0, 1.0), clampf(col.b + grime, 0.0, 1.0), 1.0))
	return ImageTexture.create_from_image(img)

func _make_blood_warning_tex() -> ImageTexture:
	var w = 512
	var h = 256
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 6669
	# Weathered rusted pale-yellow steel background
	for y in range(h):
		for x in range(w):
			var dist_edge = mini(mini(x, w - 1 - x), mini(y, h - 1 - y))
			var col = Color(0.68, 0.62, 0.46)
			if dist_edge < 10:
				col = Color(0.16, 0.08, 0.06)
			elif dist_edge < 18:
				col = Color(0.52, 0.05, 0.05)
			var rust = rng.randf_range(-0.05, 0.04)
			if dist_edge < 42 and rng.randf() < 0.45:
				col = col.lerp(Color(0.24, 0.12, 0.08), 0.42)
			img.set_pixel(x, y, Color(clampf(col.r + rust, 0.0, 1.0), clampf(col.g + rust, 0.0, 1.0), clampf(col.b + rust, 0.0, 1.0), 1.0))

	# Draw blood splatters along edges/top/bottom so text & arrow stay terrifying & legible
	for _s in range(36):
		var cx = rng.randi_range(16, w - 16)
		var cy = rng.randi_range(10, 62) if rng.randf() < 0.65 else rng.randi_range(h - 70, h - 18)
		if rng.randf() < 0.35:
			cx = rng.randi_range(14, 72) if rng.randf() < 0.5 else rng.randi_range(w - 72, w - 14)
			cy = rng.randi_range(16, h - 24)
		var rad = rng.randi_range(6, 20)
		for dy in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				var px = cx + dx
				var py = cy + dy
				if px >= 0 and px < w and py >= 0 and py < h:
					var d = sqrt(float(dx * dx + dy * dy))
					if d <= float(rad) * rng.randf_range(0.65, 1.05):
						var dark = rng.randf_range(0.0, 0.18)
						img.set_pixel(px, py, Color(0.56 - dark, 0.02, 0.02, 1.0))
		# Vertical blood drip from splatter
		var drip_len = rng.randi_range(24, 98)
		var drip_w = rng.randi_range(2, 5)
		for dy in range(drip_len):
			var py = cy + dy
			if py >= h - 4: break
			for dx in range(-drip_w / 2, drip_w / 2 + 1):
				var px = cx + dx
				if px >= 0 and px < w:
					var fade = clampf(1.0 - float(dy) / float(drip_len) * 0.4, 0.45, 1.0)
					img.set_pixel(px, py, Color(0.48 * fade, 0.015, 0.015, 1.0))

	# Painted huge 90-degree Crimson Blood LEFT-TURN ARROW on bottom-left (stem up, turns LEFT)
	for y in range(154, 242):
		for x in range(44, 184):
			var in_vert_stem = x >= 138 and x <= 162 and y >= 186 and y <= 238
			var in_horiz_arm = y >= 184 and y <= 208 and x >= 88 and x <= 162
			var in_tip = x >= 46 and x <= 96 and absf(float(y - 196)) <= float(x - 46) * 0.68
			if in_vert_stem or in_horiz_arm or in_tip:
				img.set_pixel(x, y, Color(0.84, 0.03, 0.03, 1.0))
				if y > 205 and rng.randf() < 0.14:
					for dy in range(rng.randi_range(8, 28)):
						if y + dy < h - 2:
							img.set_pixel(x, y + dy, Color(0.50, 0.015, 0.015, 1.0))

	return ImageTexture.create_from_image(img)

func _build_highway_world() -> void:
	junction_x = _road_center_x(APPROACH_START_Z)

	var mat_asphalt = _create_noise_pbr_mat(Color(0.08, 0.08, 0.095), 0.16, 2.8, 0.88)
	var mat_dirt = _create_noise_pbr_mat(Color(0.11, 0.085, 0.065), 0.18, 2.4, 0.95)
	var mat_dash = _create_mat(Color(0.88, 0.72, 0.24), 0.7)
	var mat_edge = _create_mat(Color(0.75, 0.75, 0.78), 0.7)
	var mat_bark = _create_noise_pbr_mat(Color(0.14, 0.10, 0.07), 0.22, 3.0, 0.92)
	var mat_fol1 = _create_mat(Color(0.05, 0.13, 0.06), 0.92)
	var mat_fol2 = _create_mat(Color(0.03, 0.09, 0.05), 0.95)
	var mat_refl = _create_mat(Color(1.0, 0.45, 0.12), 0.2, 0.0, Color(1.0, 0.42, 0.12), 2.5)
	var mat_stone = _create_noise_pbr_mat(Color(0.24, 0.20, 0.17), 0.22, 2.0, 0.92)
	var mat_steel = _create_mat(Color(0.22, 0.23, 0.26), 0.48, 0.75)

	var w_root = Node3D.new()
	w_root.name = "JungleHighwayWorld"
	add_child(w_root)

	var rng = RandomNumberGenerator.new()
	rng.seed = 7731

	# 96 road segments from Z = +24 down to Z = -744 (highway continues straight past JUNCTION_Z!)
	var seg_len = 8.0
	for i in range(96):
		var z0 = 24.0 - float(i) * seg_len
		var z1 = z0 - seg_len
		var zc = (z0 + z1) * 0.5
		var x0 = _road_center_x(z0)
		var x1 = _road_center_x(z1)
		var xc = (x0 + x1) * 0.5
		var seg_ang = atan2(x0 - x1, z0 - z1)

		var seg = Node3D.new()
		seg.position = Vector3(xc, 0.0, zc)
		seg.rotation.y = seg_ang
		w_root.add_child(seg)

		var road = CSGBox3D.new()
		road.size = Vector3(9.4, 0.12, seg_len + 0.45)
		road.position = Vector3(0.0, -0.06, 0.0)
		road.material = mat_asphalt
		seg.add_child(road)

		for side in [-1.0, 1.0]:
			var at_left_turn = side < 0.0 and i >= 85 and i <= 87
			if not (side < 0.0 and i == 86):
				var g = CSGBox3D.new()
				g.size = Vector3(24.0, 0.16, seg_len + 0.6)
				g.position = Vector3(side * 16.5, -0.10, 0.0)
				g.material = mat_dirt
				seg.add_child(g)

				var el = CSGBox3D.new()
				el.size = Vector3(0.14, 0.02, seg_len + 0.2)
				el.position = Vector3(side * 4.3, 0.01, 0.0)
				el.material = mat_edge
				seg.add_child(el)

			# Reflective roadside guide bollard every 2 segments (skip junction mouth)
			if i % 2 == 0 and not at_left_turn:
				var bol = CSGCylinder3D.new()
				bol.radius = 0.08
				bol.height = 0.72
				bol.position = Vector3(side * 4.9, 0.36, 0.0)
				bol.material = mat_edge
				seg.add_child(bol)

				var ref = CSGBox3D.new()
				ref.size = Vector3(0.18, 0.12, 0.18)
				ref.position = Vector3(side * 4.9, 0.60, 0.0)
				ref.material = mat_refl
				seg.add_child(ref)

		var dash = CSGBox3D.new()
		dash.size = Vector3(0.16, 0.02, 3.6)
		dash.position = Vector3(0.0, 0.01, 0.0)
		dash.material = mat_dash
		seg.add_child(dash)

		# Dense forest trees along both sides (keep Left Turn junction clear!)
		for side in [-1.0, 1.0]:
			if side < 0.0 and i >= 85 and i <= 87:
				continue
			for t in range(3):
				var tx = side * rng.randf_range(6.2, 17.5)
				var tz = rng.randf_range(-3.6, 3.6)
				var th = rng.randf_range(6.8, 12.8)
				var tr = rng.randf_range(0.22, 0.44)

				var trunk = CSGCylinder3D.new()
				trunk.radius = tr
				trunk.height = th
				trunk.position = Vector3(tx, th * 0.48, tz)
				trunk.material = mat_bark
				seg.add_child(trunk)

				var cr = CSGSphere3D.new()
				cr.radius = rng.randf_range(1.9, 3.2)
				cr.position = Vector3(tx, th * 0.85, tz)
				cr.scale = Vector3(1.25, 0.85, 1.25)
				cr.material = mat_fol1 if (i + t) % 2 == 0 else mat_fol2
				seg.add_child(cr)

		if zc < -290.0 and i % 3 == 0 and not (i >= 84 and i <= 88):
			for side in [-1.0, 1.0]:
				var hill = CSGBox3D.new()
				hill.size = Vector3(11.0, rng.randf_range(8.0, 17.0), 10.0)
				hill.position = Vector3(side * 20.5, 5.0, 0.0)
				hill.material = mat_stone
				seg.add_child(hill)

	# --------------------------------------------------------------
	# BOARD 1: "BHANGARH FORT — 500 M" Large Highway Board at SIGN_500M_Z (-345)
	# --------------------------------------------------------------
	var tex_500m = _make_highway_500m_tex()
	var mat_500m_board = StandardMaterial3D.new()
	mat_500m_board.albedo_texture = tex_500m
	mat_500m_board.roughness = 0.45

	var b500_x = junction_x - 5.9
	for px in [-1.6, 1.6]:
		var p = CSGCylinder3D.new()
		p.radius = 0.085; p.height = 3.7
		p.position = Vector3(b500_x + px, 1.85, SIGN_500M_Z)
		p.material = mat_steel
		w_root.add_child(p)

	var board_500 = CSGBox3D.new()
	board_500.size = Vector3(5.4, 2.55, 0.12)
	board_500.position = Vector3(b500_x - 0.25, 2.95, SIGN_500M_Z)
	board_500.rotation_degrees = Vector3(0.0, 18.0, 0.0)
	board_500.material = mat_500m_board
	w_root.add_child(board_500)

	var lbl_500_top = Label3D.new()
	lbl_500_top.text = "BHANGARH FORT - 500 M"
	lbl_500_top.font_size = 64
	lbl_500_top.outline_size = 10
	lbl_500_top.modulate = Color(1.0, 0.96, 0.85)
	lbl_500_top.outline_modulate = Color(0.03, 0.10, 0.05)
	lbl_500_top.position = Vector3(0.0, 0.56, 0.08)
	board_500.add_child(lbl_500_top)

	var lbl_500_hi = Label3D.new()
	lbl_500_hi.text = "भानगढ़ किला - 500 मीटर"
	lbl_500_hi.font_size = 54
	lbl_500_hi.outline_size = 9
	lbl_500_hi.modulate = Color(1.0, 0.88, 0.42)
	lbl_500_hi.outline_modulate = Color(0.04, 0.12, 0.06)
	lbl_500_hi.position = Vector3(0.0, -0.04, 0.08)
	board_500.add_child(lbl_500_hi)

	var lbl_500_sub = Label3D.new()
	lbl_500_sub.text = "सूर्यास्त के बाद प्रवेश वर्जित"
	lbl_500_sub.font_size = 38
	lbl_500_sub.outline_size = 7
	lbl_500_sub.modulate = Color(0.95, 0.95, 0.90)
	lbl_500_sub.outline_modulate = Color(0.04, 0.12, 0.06)
	lbl_500_sub.position = Vector3(0.0, -0.62, 0.08)
	board_500.add_child(lbl_500_sub)

	# Milestone Stone on right shoulder (500 M) + warm roadside lamp
	var ms = CSGBox3D.new()
	ms.size = Vector3(0.85, 1.15, 0.34)
	ms.position = Vector3(junction_x + 5.1, 0.58, SIGN_500M_Z)
	ms.material = _create_mat(Color(0.86, 0.86, 0.82), 0.75)
	w_root.add_child(ms)
	var ms_top = CSGBox3D.new()
	ms_top.size = Vector3(0.86, 0.36, 0.36)
	ms_top.position = Vector3(0.0, 0.40, 0.0)
	ms_top.material = _create_mat(Color(0.92, 0.72, 0.14), 0.65)
	ms.add_child(ms_top)
	var ms_lbl = Label3D.new()
	ms_lbl.text = "BHANGARH\n500 M"
	ms_lbl.font_size = 30
	ms_lbl.outline_size = 4
	ms_lbl.modulate = Color(0.08, 0.08, 0.10)
	ms_lbl.outline_modulate = Color(0.95, 0.95, 0.92)
	ms_lbl.position = Vector3(0.0, 0.06, 0.19)
	ms.add_child(ms_lbl)

	var lamp_500 = OmniLight3D.new()
	lamp_500.light_color = Color(1.0, 0.82, 0.48)
	lamp_500.light_energy = 4.6
	lamp_500.omni_range = 16.0
	lamp_500.position = Vector3(b500_x + 1.0, 4.3, SIGN_500M_Z + 2.0)
	w_root.add_child(lamp_500)

	# --------------------------------------------------------------
	# T-JUNCTION: STRAIGHT HIGHWAY CONTINUES + LEFT TURN ARROW + BLOOD BOARD ON LEFT!
	# --------------------------------------------------------------
	var junc_pad = CSGBox3D.new()
	junc_pad.size = Vector3(13.0, 0.12, 13.0)
	junc_pad.position = Vector3(junction_x, -0.06, JUNCTION_Z)
	junc_pad.material = mat_asphalt
	w_root.add_child(junc_pad)

	# Crisp 90-degree Left-Turn Arrow on asphalt pointing straight into -X Left Road!
	var arr_stem = CSGBox3D.new()
	arr_stem.size = Vector3(0.46, 0.02, 2.8)
	arr_stem.position = Vector3(junction_x - 0.9, 0.015, JUNCTION_Z + 1.8)
	arr_stem.material = mat_dash
	w_root.add_child(arr_stem)

	var arr_arm = CSGBox3D.new()
	arr_arm.size = Vector3(2.2, 0.02, 0.46)
	arr_arm.position = Vector3(junction_x - 1.77, 0.015, JUNCTION_Z + 0.4)
	arr_arm.material = mat_dash
	w_root.add_child(arr_arm)

	var arr_tip_t = CSGBox3D.new()
	arr_tip_t.size = Vector3(1.2, 0.02, 0.42)
	arr_tip_t.position = Vector3(junction_x - 2.71, 0.015, JUNCTION_Z + 0.06)
	arr_tip_t.rotation_degrees = Vector3(0.0, 35.0, 0.0)
	arr_tip_t.material = mat_dash
	w_root.add_child(arr_tip_t)

	var arr_tip_b = CSGBox3D.new()
	arr_tip_b.size = Vector3(1.2, 0.02, 0.42)
	arr_tip_b.position = Vector3(junction_x - 2.71, 0.015, JUNCTION_Z + 0.74)
	arr_tip_b.rotation_degrees = Vector3(0.0, -35.0, 0.0)
	arr_tip_b.material = mat_dash
	w_root.add_child(arr_tip_b)

	# BLOOD-STAINED WARNING BOARD mounted ON THE LEFT SIDE OF THE ROAD at junction corner!
	var tex_blood = _make_blood_warning_tex()
	var mat_blood_board = StandardMaterial3D.new()
	mat_blood_board.albedo_texture = tex_blood
	mat_blood_board.roughness = 0.28
	mat_blood_board.emission_enabled = true
	mat_blood_board.emission_texture = tex_blood
	mat_blood_board.emission_energy_multiplier = 0.30

	var wb_x = junction_x - 6.6
	var wb_z = JUNCTION_Z - 6.2
	var wb_holder = Node3D.new()
	wb_holder.position = Vector3(wb_x, 0.0, wb_z)
	wb_holder.rotation_degrees = Vector3(0.0, 22.0, 0.0)
	w_root.add_child(wb_holder)

	for px in [-2.1, 2.1]:
		var bp = CSGCylinder3D.new()
		bp.radius = 0.11; bp.height = 4.6
		bp.position = Vector3(px, 2.3, 0.0)
		bp.material = mat_steel
		wb_holder.add_child(bp)

	var warn_board = CSGBox3D.new()
	warn_board.size = Vector3(6.2, 3.2, 0.14)
	warn_board.position = Vector3(0.0, 3.25, 0.0)
	warn_board.material = mat_blood_board
	wb_holder.add_child(warn_board)

	var w_lbl_top = Label3D.new()
	w_lbl_top.text = "!  W A R N I N G  !"
	w_lbl_top.font_size = 86
	w_lbl_top.outline_size = 12
	w_lbl_top.modulate = Color(0.98, 0.06, 0.05)
	w_lbl_top.outline_modulate = Color(0.08, 0.0, 0.0)
	w_lbl_top.position = Vector3(0.0, 0.96, 0.09)
	warn_board.add_child(w_lbl_top)

	var w_lbl_mid = Label3D.new()
	w_lbl_mid.text = "BHANGARH FORT  |  भानगढ़ किला"
	w_lbl_mid.font_size = 54
	w_lbl_mid.outline_size = 10
	w_lbl_mid.modulate = Color(0.88, 0.04, 0.04)
	w_lbl_mid.outline_modulate = Color(0.06, 0.0, 0.0)
	w_lbl_mid.position = Vector3(0.0, 0.32, 0.09)
	warn_board.add_child(w_lbl_mid)

	var w_lbl_sub = Label3D.new()
	w_lbl_sub.text = "ख़तरा — सूर्यास्त के बाद प्रवेश वर्जित!"
	w_lbl_sub.font_size = 40
	w_lbl_sub.outline_size = 8
	w_lbl_sub.modulate = Color(0.78, 0.03, 0.03)
	w_lbl_sub.outline_modulate = Color(0.05, 0.0, 0.0)
	w_lbl_sub.position = Vector3(0.0, -0.18, 0.09)
	warn_board.add_child(w_lbl_sub)

	var w_lbl_left = Label3D.new()
	w_lbl_left.text = "LEFT TURN  |  बाएँ मुड़ें"
	w_lbl_left.font_size = 52
	w_lbl_left.outline_size = 10
	w_lbl_left.modulate = Color(1.0, 0.14, 0.10)
	w_lbl_left.outline_modulate = Color(0.10, 0.0, 0.0)
	w_lbl_left.position = Vector3(0.65, -0.82, 0.09)
	warn_board.add_child(w_lbl_left)

	blood_board_light = OmniLight3D.new()
	blood_board_light.light_color = Color(1.0, 0.18, 0.10)
	blood_board_light.light_energy = 7.2
	blood_board_light.omni_range = 19.0
	blood_board_light.position = Vector3(wb_x + 1.2, 4.7, wb_z + 2.6)
	w_root.add_child(blood_board_light)

	# --------------------------------------------------------------
	# LEFT TURN ROAD TO BHANGARH FORT (Extending along -X at Z = JUNCTION_Z)
	# --------------------------------------------------------------
	for li in range(8):
		var lx = junction_x - 10.5 - float(li) * 10.0
		var l_seg = Node3D.new()
		l_seg.position = Vector3(lx, 0.0, JUNCTION_Z)
		w_root.add_child(l_seg)

		var l_road = CSGBox3D.new()
		l_road.size = Vector3(10.4, 0.12, 9.2)
		l_road.position = Vector3(0.0, -0.06, 0.0)
		l_road.material = mat_asphalt
		l_seg.add_child(l_road)

		var l_dash = CSGBox3D.new()
		l_dash.size = Vector3(4.2, 0.02, 0.16)
		l_dash.position = Vector3(0.0, 0.01, 0.0)
		l_dash.material = mat_dash
		l_seg.add_child(l_dash)

		for side in [-1.0, 1.0]:
			var ld = CSGBox3D.new()
			ld.size = Vector3(10.6, 0.16, 20.0)
			ld.position = Vector3(0.0, -0.10, side * 14.6)
			ld.material = mat_dirt
			l_seg.add_child(ld)

			var lel = CSGBox3D.new()
			lel.size = Vector3(10.4, 0.02, 0.14)
			lel.position = Vector3(0.0, 0.01, side * 4.25)
			lel.material = mat_edge
			l_seg.add_child(lel)

			# Ruined sandstone pillar + eerie torch along Bhangarh approach
			if li % 2 == 1:
				var pil = CSGBox3D.new()
				pil.size = Vector3(0.9, 2.8, 0.9)
				pil.position = Vector3(0.0, 1.4, side * 5.6)
				pil.material = mat_stone
				l_seg.add_child(pil)

				var lantern = CSGSphere3D.new()
				lantern.radius = 0.22
				lantern.position = Vector3(0.0, 2.95, side * 5.6)
				lantern.material = _create_mat(Color(1.0, 0.45, 0.14), 0.2, 0.0, Color(1.0, 0.35, 0.08), 3.6)
				l_seg.add_child(lantern)

				var lt = OmniLight3D.new()
				lt.light_color = Color(1.0, 0.55, 0.22)
				lt.light_energy = 2.8
				lt.omni_range = 13.0
				lt.position = Vector3(0.0, 3.1, side * 5.6)
				l_seg.add_child(lt)

			for t in range(2):
				var tx = rng.randf_range(-4.0, 4.0)
				var tz = side * rng.randf_range(6.4, 15.0)
				var th = rng.randf_range(6.5, 11.5)
				var trunk = CSGCylinder3D.new()
				trunk.radius = 0.28; trunk.height = th
				trunk.position = Vector3(tx, th * 0.48, tz)
				trunk.material = mat_bark
				l_seg.add_child(trunk)
				var cr = CSGSphere3D.new()
				cr.radius = rng.randf_range(1.8, 2.9)
				cr.position = Vector3(tx, th * 0.85, tz)
				cr.material = mat_fol2
				l_seg.add_child(cr)

			var l_hill = CSGBox3D.new()
			l_hill.size = Vector3(11.0, rng.randf_range(8.0, 15.0), 9.0)
			l_hill.position = Vector3(0.0, 4.5, side * 19.0)
			l_hill.material = mat_stone
			l_seg.add_child(l_hill)

# ==============================================================
# 3. HIGH-DETAIL 5-SEATER RESCUE SUV + ALL 5 FRIENDS SEATED INSIDE
# ==============================================================
func _build_playable_suv() -> void:
	suv_root = Node3D.new()
	suv_root.name = "PlayableRescueSUV"
	suv_root.position = car_pos
	add_child(suv_root)

	suv_body = Node3D.new()
	suv_body.name = "SUVBody"
	suv_root.add_child(suv_body)

	var mat_car = _create_mat(Color(0.08, 0.16, 0.28), 0.24, 0.65)
	var mat_cladding = _create_mat(Color(0.07, 0.07, 0.08), 0.72, 0.15)
	var mat_glass = _create_mat(Color(0.14, 0.24, 0.34), 0.08, 0.15, Color.BLACK, 0.0, 0.18)
	var mat_chrome = _create_mat(Color(0.86, 0.89, 0.94), 0.16, 0.92)
	var mat_seat_tan = _create_mat(Color(0.32, 0.18, 0.12), 0.62)
	var mat_hl = _create_mat(Color(1.0, 0.97, 0.86), 0.1, 0.0, Color(1.0, 0.94, 0.78), 5.5)
	var mat_tl = _create_mat(Color(0.95, 0.12, 0.10), 0.2, 0.0, Color(1.0, 0.15, 0.12), 3.0)
	var mat_tire = _create_mat(Color(0.055, 0.055, 0.065), 0.92)
	var mat_dash = _create_mat(Color(0.12, 0.85, 0.58), 0.2, 0.0, Color(0.15, 0.95, 0.65), 2.5)

	var floor_pan = CSGBox3D.new()
	floor_pan.size = Vector3(1.88, 0.12, 2.70)
	floor_pan.position = Vector3(0.0, 0.34, 0.32)
	floor_pan.material = mat_cladding
	suv_body.add_child(floor_pan)

	var engine_bay = CSGBox3D.new()
	engine_bay.size = Vector3(1.92, 0.66, 1.32)
	engine_bay.position = Vector3(0.0, 0.69, -1.62)
	engine_bay.material = mat_car
	suv_body.add_child(engine_bay)

	var hood_crest = CSGBox3D.new()
	hood_crest.size = Vector3(1.12, 0.07, 1.18)
	hood_crest.position = Vector3(0.0, 1.04, -1.60)
	hood_crest.material = mat_car
	suv_body.add_child(hood_crest)

	var rear_cargo = CSGBox3D.new()
	rear_cargo.size = Vector3(1.92, 0.70, 0.90)
	rear_cargo.position = Vector3(0.0, 0.70, 1.79)
	rear_cargo.material = mat_car
	suv_body.add_child(rear_cargo)

	for sx in [-1.0, 1.0]:
		var fb = CSGBox3D.new()
		fb.size = Vector3(0.18, 0.06, 2.35)
		fb.position = Vector3(sx * 1.02, 0.32, 0.25)
		fb.material = mat_chrome
		suv_body.add_child(fb)

		var rear_side = CSGBox3D.new()
		rear_side.size = Vector3(0.08, 0.64, 1.65)
		rear_side.position = Vector3(sx * 0.90, 0.98, 1.38)
		rear_side.material = mat_car
		suv_body.add_child(rear_side)

		var q_win = CSGBox3D.new()
		q_win.size = Vector3(0.04, 0.42, 0.92)
		q_win.position = Vector3(sx * 0.90, 1.34, 1.56)
		q_win.material = mat_glass
		suv_body.add_child(q_win)

		var rail = CSGCylinder3D.new()
		rail.radius = 0.025
		rail.height = 2.45
		rail.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		rail.position = Vector3(sx * 0.84, 1.68, 0.60)
		rail.material = mat_chrome
		suv_body.add_child(rail)

		var a_pil = CSGBox3D.new()
		a_pil.size = Vector3(0.08, 0.64, 0.08)
		a_pil.position = Vector3(sx * 0.86, 1.30, -0.82)
		a_pil.rotation_degrees = Vector3(-28.0, 0.0, 0.0)
		a_pil.material = mat_cladding
		suv_body.add_child(a_pil)

		for wz in [-1.42, 1.38]:
			var arch = CSGBox3D.new()
			arch.size = Vector3(0.14, 0.24, 0.88)
			arch.position = Vector3(sx * 0.96, 0.68, wz)
			arch.material = mat_cladding
			suv_body.add_child(arch)

	var roof = CSGBox3D.new()
	roof.size = Vector3(1.78, 0.09, 2.80)
	roof.position = Vector3(0.0, 1.60, 0.58)
	roof.material = mat_car
	suv_body.add_child(roof)

	var lightbar = CSGBox3D.new()
	lightbar.size = Vector3(1.24, 0.06, 0.05)
	lightbar.position = Vector3(0.0, 1.68, -0.72)
	lightbar.material = mat_hl
	suv_body.add_child(lightbar)

	var ws = CSGBox3D.new()
	ws.size = Vector3(1.66, 0.60, 0.04)
	ws.position = Vector3(0.0, 1.29, -0.84)
	ws.rotation_degrees = Vector3(-28.0, 0.0, 0.0)
	ws.material = mat_glass
	suv_body.add_child(ws)

	var rg = CSGBox3D.new()
	rg.size = Vector3(1.56, 0.48, 0.05)
	rg.position = Vector3(0.0, 1.32, 2.20)
	rg.material = mat_glass
	suv_body.add_child(rg)

	var spare = CSGCylinder3D.new()
	spare.radius = 0.34
	spare.height = 0.22
	spare.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	spare.position = Vector3(0.0, 0.90, 2.34)
	spare.material = mat_tire
	suv_body.add_child(spare)

	# Dashboard + Cluster + Turning Steering Wheel
	var dash = CSGBox3D.new()
	dash.size = Vector3(1.76, 0.38, 0.42)
	dash.position = Vector3(0.0, 0.78, -0.78)
	dash.material = mat_cladding
	suv_body.add_child(dash)

	var cluster = CSGBox3D.new()
	cluster.size = Vector3(0.38, 0.14, 0.05)
	cluster.position = Vector3(0.44, 0.95, -0.60)
	cluster.material = mat_dash
	suv_body.add_child(cluster)

	steering_wheel = Node3D.new()
	steering_wheel.position = Vector3(0.44, 0.93, -0.50)
	steering_wheel.rotation_degrees = Vector3(62.0, 0.0, 0.0)
	suv_body.add_child(steering_wheel)
	var s_rim = CSGCylinder3D.new()
	s_rim.radius = 0.18
	s_rim.height = 0.03
	s_rim.material = mat_cladding
	steering_wheel.add_child(s_rim)

	# 2 Front Bucket Seats + Wide 3-Person Rear Bench Seat!
	for sx in [-0.46, 0.44]:
		var sb = CSGBox3D.new()
		sb.size = Vector3(0.46, 0.14, 0.46)
		sb.position = Vector3(sx, 0.54, -0.16)
		sb.material = mat_seat_tan
		suv_body.add_child(sb)

		var s_bk = CSGBox3D.new()
		s_bk.size = Vector3(0.44, 0.60, 0.12)
		s_bk.position = Vector3(sx, 0.86, 0.06)
		s_bk.rotation_degrees = Vector3(-10.0, 0.0, 0.0)
		s_bk.material = mat_seat_tan
		suv_body.add_child(s_bk)

	var r_bench = CSGBox3D.new()
	r_bench.size = Vector3(1.56, 0.16, 0.48)
	r_bench.position = Vector3(0.0, 0.54, 0.86)
	r_bench.material = mat_seat_tan
	suv_body.add_child(r_bench)

	var r_back = CSGBox3D.new()
	r_back.size = Vector3(1.56, 0.58, 0.14)
	r_back.position = Vector3(0.0, 0.84, 1.10)
	r_back.material = mat_seat_tan
	suv_body.add_child(r_back)

	# Hinged Framed Glass Front Doors
	door_l_pivot = Node3D.new()
	door_l_pivot.position = Vector3(-0.94, 0.36, -0.78)
	suv_body.add_child(door_l_pivot)
	_populate_car_door(door_l_pivot, -1.0, mat_car, mat_cladding, mat_glass, mat_chrome)

	door_r_pivot = Node3D.new()
	door_r_pivot.position = Vector3(0.94, 0.36, -0.78)
	suv_body.add_child(door_r_pivot)
	_populate_car_door(door_r_pivot, 1.0, mat_car, mat_cladding, mat_glass, mat_chrome)

	# Bumpers, Grille & Bright Headlights + Tail Lights
	var grille = CSGBox3D.new()
	grille.size = Vector3(1.16, 0.32, 0.08)
	grille.position = Vector3(0.0, 0.78, -2.28)
	grille.material = mat_cladding
	suv_body.add_child(grille)

	for bx in [-0.74, 0.74]:
		var hl = CSGBox3D.new()
		hl.size = Vector3(0.32, 0.18, 0.08)
		hl.position = Vector3(bx, 0.80, -2.28)
		hl.material = mat_hl
		suv_body.add_child(hl)

		var spot = SpotLight3D.new()
		spot.light_color = Color(0.98, 0.98, 1.0)
		spot.light_energy = 12.0
		spot.spot_range = 62.0
		spot.spot_angle = 38.0
		spot.position = Vector3(bx, 0.82, -2.35)
		spot.rotation_degrees = Vector3(-4.0, 0.0, 0.0)
		suv_body.add_child(spot)

		var tl = CSGBox3D.new()
		tl.size = Vector3(0.34, 0.16, 0.08)
		tl.position = Vector3(bx, 0.86, 2.24)
		tl.material = mat_tl
		suv_body.add_child(tl)

	var dome = OmniLight3D.new()
	dome.light_color = Color(1.0, 0.88, 0.65)
	dome.light_energy = 1.35
	dome.omni_range = 4.6
	dome.position = Vector3(0.0, 1.44, 0.25)
	suv_body.add_child(dome)

	# 4 Alloy Wheels
	for wx in [-0.94, 0.94]:
		for wz in [-1.42, 1.38]:
			var w = MeshInstance3D.new()
			var cyl = CylinderMesh.new()
			cyl.top_radius = 0.37
			cyl.bottom_radius = 0.37
			cyl.height = 0.24
			w.mesh = cyl
			w.position = Vector3(wx, 0.37, wz)
			w.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			w.material_override = mat_tire
			suv_root.add_child(w)
			var rim = CSGCylinder3D.new()
			rim.radius = 0.22
			rim.height = 0.26
			rim.material = mat_chrome
			w.add_child(rim)
			wheel_meshes.append(w)

	# --- SEATED ALL 5 FRIENDS INSIDE SUV CABIN (Hidden until boarding!) ---
	# 1. Protagonist (Driver Seat +0.44)
	seat_player = _build_person_model("player", true, true)
	seat_player.scale = Vector3(0.88, 0.88, 0.88)
	seat_player.position = Vector3(0.44, 0.18, -0.16)
	seat_player.rotation.y = PI
	seat_player.visible = false
	suv_body.add_child(seat_player)

	# 2. Daksh (Front Passenger Seat -0.46)
	seat_daksh = _build_person_model("daksh", true, false)
	seat_daksh.scale = Vector3(0.88, 0.88, 0.88)
	seat_daksh.position = Vector3(-0.46, 0.18, -0.16)
	seat_daksh.rotation.y = PI
	seat_daksh.visible = false
	suv_body.add_child(seat_daksh)

	# 3-5. Sahil (-0.50), Aashutosh (0.0), Shivam (+0.50) seated cleanly on Rear Bench!
	seat_sahil = _build_person_model("sahil", true, false)
	seat_sahil.scale = Vector3(0.86, 0.86, 0.86)
	seat_sahil.position = Vector3(-0.50, 0.18, 0.84)
	seat_sahil.rotation.y = PI
	seat_sahil.visible = false
	suv_body.add_child(seat_sahil)

	seat_aashu = _build_person_model("aashu", true, false)
	seat_aashu.scale = Vector3(0.86, 0.86, 0.86)
	seat_aashu.position = Vector3(0.0, 0.18, 0.84)
	seat_aashu.rotation.y = PI
	seat_aashu.visible = false
	suv_body.add_child(seat_aashu)

	seat_shivam = _build_person_model("shivam", true, false)
	seat_shivam.scale = Vector3(0.86, 0.86, 0.86)
	seat_shivam.position = Vector3(0.50, 0.18, 0.84)
	seat_shivam.rotation.y = PI
	seat_shivam.visible = false
	suv_body.add_child(seat_shivam)

	# Camera rig parented cleanly to SUV
	cam_pivot = Node3D.new()
	cam_pivot.name = "CameraPivot"
	cam_pivot.position = Vector3(0.44, 1.24, -0.14)
	suv_body.add_child(cam_pivot)

	cam = Camera3D.new()
	cam.current = true
	cam.fov = 74.0
	cam_pivot.add_child(cam)

func _populate_car_door(pivot: Node3D, side_sign: float, mat_car: Material, mat_trim: Material, mat_glass: Material, mat_chrome: Material) -> void:
	var d_len = 1.30
	var cz = d_len * 0.5
	var low = CSGBox3D.new()
	low.size = Vector3(0.07, 0.64, d_len)
	low.position = Vector3(0.0, 0.34, cz)
	low.material = mat_car
	pivot.add_child(low)

	var top_rail = CSGBox3D.new()
	top_rail.size = Vector3(0.06, 0.06, d_len - 0.10)
	top_rail.position = Vector3(0.0, 1.18, cz + 0.04)
	top_rail.material = mat_trim
	pivot.add_child(top_rail)

	var stile = CSGBox3D.new()
	stile.size = Vector3(0.06, 0.54, 0.07)
	stile.position = Vector3(0.0, 0.92, d_len - 0.04)
	stile.material = mat_trim
	pivot.add_child(stile)

	var glass = CSGBox3D.new()
	glass.size = Vector3(0.025, 0.50, d_len - 0.16)
	glass.position = Vector3(0.0, 0.92, cz + 0.02)
	glass.material = mat_glass
	pivot.add_child(glass)

	var h = CSGBox3D.new()
	h.size = Vector3(0.05, 0.045, 0.16)
	h.position = Vector3(side_sign * 0.045, 0.54, d_len - 0.22)
	h.material = mat_chrome
	pivot.add_child(h)

	var mirror = CSGBox3D.new()
	mirror.size = Vector3(0.14, 0.11, 0.08)
	mirror.position = Vector3(side_sign * 0.15, 0.74, 0.16)
	mirror.material = mat_car
	pivot.add_child(mirror)

func _build_outside_cast() -> void:
	var specs = [
		["player", Vector3(1.65, 0.0, -0.20), -1.3],
		["daksh",  Vector3(-1.55, 0.0, -0.20), 1.3],
		["sahil",  Vector3(-1.65, 0.0,  0.65), 1.4],
		["aashu",  Vector3(-1.60, 0.0,  1.30), 1.5],
		["shivam", Vector3(1.65, 0.0,  0.65), -1.4]
	]
	for sp in specs:
		var m = _build_person_model(sp[0], false, false)
		m.position = sp[1]
		m.rotation.y = sp[2]
		add_child(m)
		out_friends.append(m)

func _build_person_model(who: String, seated: bool, is_driver: bool) -> Node3D:
	var root = Node3D.new()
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
		mat_pants = _create_mat(Color(0.40, 0.44, 0.48), 0.82)
		mat_hair = _create_mat(Color(0.09, 0.08, 0.07), 0.85)
	elif who == "aashu":
		mat_shirt = _create_mat(Color(0.46, 0.36, 0.24), 0.70)
		mat_pants = _create_mat(Color(0.18, 0.24, 0.35), 0.82)
		mat_hair = _create_mat(Color(0.13, 0.10, 0.08), 0.85)
	elif who == "daksh":
		mat_shirt = _create_mat(Color(0.10, 0.44, 0.38), 0.68)
		mat_pants = _create_mat(Color(0.12, 0.13, 0.16), 0.82)
		mat_hair = _create_mat(Color(0.08, 0.07, 0.06), 0.82)
	elif who == "shivam":
		mat_shirt = _create_mat(Color(0.56, 0.16, 0.18), 0.70)
		mat_pants = _create_mat(Color(0.20, 0.22, 0.26), 0.84)
		mat_hair = _create_mat(Color(0.10, 0.09, 0.08), 0.85)
	else:
		mat_shirt = _create_mat(Color(0.16, 0.42, 0.48), 0.70)
		mat_pants = _create_mat(Color(0.15, 0.16, 0.20), 0.82)
		mat_hair = _create_mat(Color(0.09, 0.08, 0.07), 0.85)

	var body = Node3D.new()
	body.name = "Body"
	root.add_child(body)

	var hip_off: float = -0.34 if seated else 0.0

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
	torso.position = Vector3(0.0, 1.10 + hip_off, 0.02 if seated else 0.0)
	torso.material = mat_shirt
	body.add_child(torso)

	var arm_l_pivot = Node3D.new()
	arm_l_pivot.name = "ArmL_Pivot"
	arm_l_pivot.position = Vector3(-0.27, 1.33 + hip_off, 0.0)
	body.add_child(arm_l_pivot)
	var al = CSGBox3D.new()
	al.size = Vector3(0.12, 0.48, 0.12); al.position = Vector3(0.0, -0.24, 0.0); al.material = mat_shirt
	arm_l_pivot.add_child(al)

	var arm_r_pivot = Node3D.new()
	arm_r_pivot.name = "ArmR_Pivot"
	arm_r_pivot.position = Vector3(0.27, 1.33 + hip_off, 0.0)
	body.add_child(arm_r_pivot)
	var ar = CSGBox3D.new()
	ar.size = Vector3(0.12, 0.48, 0.12); ar.position = Vector3(0.0, -0.24, 0.0); ar.material = mat_shirt
	arm_r_pivot.add_child(ar)

	if seated:
		var arm_ang = -1.08 if is_driver else -0.58
		arm_l_pivot.rotation.x = arm_ang
		arm_r_pivot.rotation.x = arm_ang
		for lx in [-0.11, 0.11]:
			var thigh = CSGBox3D.new()
			thigh.size = Vector3(0.145, 0.135, 0.40); thigh.position = Vector3(lx, 0.50, 0.18); thigh.material = mat_pants
			body.add_child(thigh)
			var shin = CSGBox3D.new()
			shin.size = Vector3(0.135, 0.41, 0.14); shin.position = Vector3(lx, 0.27, 0.34); shin.material = mat_pants
			body.add_child(shin)
			var shoe = CSGBox3D.new()
			shoe.size = Vector3(0.155, 0.095, 0.23); shoe.position = Vector3(lx, 0.048, 0.38); shoe.material = mat_shoe
			body.add_child(shoe)
	else:
		for si in [[-0.12, "LegL_Pivot"], [0.12, "LegR_Pivot"]]:
			var lp = Node3D.new(); lp.name = si[1]; lp.position = Vector3(si[0], 0.80, 0.0)
			body.add_child(lp)
			var leg = CSGBox3D.new(); leg.size = Vector3(0.15, 0.70, 0.16); leg.position = Vector3(0.0, -0.35, 0.0); leg.material = mat_pants
			lp.add_child(leg)
			var shoe = CSGBox3D.new(); shoe.size = Vector3(0.17, 0.10, 0.24); shoe.position = Vector3(0.0, -0.73, 0.04); shoe.material = mat_shoe
			lp.add_child(shoe)

	return root

func _animate_limbs(model: Node3D, t: float, moving: bool) -> void:
	if not model: return
	var body = model.get_node_or_null("Body")
	var ll = model.get_node_or_null("Body/LegL_Pivot")
	var rl = model.get_node_or_null("Body/LegR_Pivot")
	var la = model.get_node_or_null("Body/ArmL_Pivot")
	var ra = model.get_node_or_null("Body/ArmR_Pivot")
	if not ll: return
	if moving:
		var ang = sin(t * 7.5) * 0.42
		if body: body.position.y = abs(sin(t * 7.5)) * 0.03
		ll.rotation.x = ang; rl.rotation.x = -ang
		if la: la.rotation.x = -ang * 0.75
		if ra: ra.rotation.x = ang * 0.75
	else:
		if body: body.position.y = lerpf(body.position.y, 0.0, 0.2)
		ll.rotation.x = lerpf(ll.rotation.x, 0.0, 0.2); rl.rotation.x = lerpf(rl.rotation.x, 0.0, 0.2)
		if la: la.rotation.x = lerpf(la.rotation.x, 0.0, 0.2)
		if ra: ra.rotation.x = lerpf(ra.rotation.x, 0.0, 0.2)

func _make_friend_avatar_tex(border_col: Color, shirt_col: Color, has_glasses: bool) -> ImageTexture:
	var sz = 96
	var img = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var center = Vector2(48.0, 48.0)
	for y in range(sz):
		for x in range(sz):
			var d = Vector2(x, y).distance_to(center)
			if d <= 46.0 and d >= 41.5:
				img.set_pixel(x, y, border_col)
			elif d < 41.5:
				var col = Color(0.10, 0.08, 0.09, 1.0)
				if y > 62 and absf(x - 48.0) < (y - 44.0) * 1.15:
					col = shirt_col
				var hd = Vector2((x - 48.0) / 14.0, (y - 42.0) / 17.0).length()
				if hd <= 1.0:
					col = Color(0.84, 0.66, 0.52, 1.0)
					if y < 32 or (y < 38 and absf(x - 48.0) > 10.5): col = Color(0.10, 0.09, 0.08)
					if y >= 40 and y <= 43 and (absf(x - 42.0) < 2.2 or absf(x - 54.0) < 2.2): col = Color(0.08, 0.08, 0.10)
					if y >= 50 and y <= 52 and absf(x - 48.0) < 5.0: col = Color(0.65, 0.36, 0.34)
					if has_glasses and y >= 39 and y <= 45 and ((absf(x - 42.0) < 5.0 and absf(x - 42.0) > 3.2) or (absf(x - 54.0) < 5.0 and absf(x - 54.0) > 3.2)):
						col = Color(0.15, 0.15, 0.18)
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

# ==============================================================
# 4. HAUNTED BHANGARH HUD, TIME-SKIP CARD & END CARD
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
	ui_root.name = "BhangarhDriveHUD"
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
	mission_banner.offset_left = 16; mission_banner.offset_top = 10
	mission_banner.offset_right = 530; mission_banner.offset_bottom = 64
	mission_banner.add_theme_stylebox_override("panel", _h_style("obsidian", 10, 2))
	ui_root.add_child(mission_banner)

	var b_hb = HBoxContainer.new()
	b_hb.add_theme_constant_override("separation", 10)
	mission_banner.add_child(b_hb)

	banner_label = Label.new()
	banner_label.text = "🚗 पाँचों दोस्त SUV में बैठ रहे हैं..."
	banner_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner_label.add_theme_font_size_override("font_size", 14)
	banner_label.add_theme_color_override("font_color", Color(0.98, 0.86, 0.56))
	b_hb.add_child(banner_label)

	speed_label = Label.new()
	speed_label.text = "🚗 0 KM/H"
	speed_label.add_theme_font_size_override("font_size", 14)
	speed_label.add_theme_color_override("font_color", Color(1.0, 0.52, 0.28))
	b_hb.add_child(speed_label)

	var tools_hb = HBoxContainer.new()
	tools_hb.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tools_hb.offset_left = 16; tools_hb.offset_top = 70
	tools_hb.offset_right = 340; tools_hb.offset_bottom = 106
	tools_hb.add_theme_constant_override("separation", 8)
	ui_root.add_child(tools_hb)

	view_btn = Button.new()
	view_btn.text = "👁️ POV [V]"
	view_btn.focus_mode = Control.FOCUS_NONE
	view_btn.add_theme_font_size_override("font_size", 12)
	view_btn.add_theme_stylebox_override("normal", _h_style("gold_plaque", 8, 2))
	view_btn.add_theme_color_override("font_color", Color(0.98, 0.88, 0.64))
	view_btn.pressed.connect(_toggle_camera_pov)
	tools_hb.add_child(view_btn)

	skip_btn = Button.new()
	skip_btn.text = "⏭️ SKIP DRIVE"
	skip_btn.focus_mode = Control.FOCUS_NONE
	skip_btn.visible = false
	skip_btn.add_theme_font_size_override("font_size", 12)
	skip_btn.add_theme_stylebox_override("normal", _h_style("ember_btn", 8, 2))
	skip_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.82))
	skip_btn.pressed.connect(_trigger_5hr_time_skip)
	tools_hb.add_child(skip_btn)

	toast_panel = PanelContainer.new()
	toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_panel.offset_left = -310; toast_panel.offset_top = 74
	toast_panel.offset_right = 310; toast_panel.offset_bottom = 128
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
	subtitle_panel.offset_left = 48; subtitle_panel.offset_top = -156
	subtitle_panel.offset_right = -48; subtitle_panel.offset_bottom = -18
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

	# Fullscreen Fade & Dramatic "5 HOURS LATER" Time-Skip Title Overlay
	fade_overlay = ColorRect.new()
	fade_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_overlay.color = Color(0.02, 0.01, 0.015, 0.0)
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(fade_overlay)

	time_skip_card = PanelContainer.new()
	time_skip_card.set_anchors_preset(Control.PRESET_CENTER)
	time_skip_card.offset_left = -330; time_skip_card.offset_top = -120
	time_skip_card.offset_right = 330; time_skip_card.offset_bottom = 120
	time_skip_card.visible = false
	time_skip_card.modulate.a = 0.0
	time_skip_card.add_theme_stylebox_override("panel", _h_style("parchment_tex", 16, 3))
	ui_root.add_child(time_skip_card)

	var ts_vb = VBoxContainer.new()
	ts_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	ts_vb.add_theme_constant_override("separation", 10)
	time_skip_card.add_child(ts_vb)

	time_skip_title = Label.new()
	time_skip_title.text = "⏳  5 HOURS LATER..."
	time_skip_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_skip_title.add_theme_font_size_override("font_size", 42)
	time_skip_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	time_skip_title.add_theme_color_override("font_outline_color", Color(0.08, 0.01, 0.01, 1.0))
	time_skip_title.add_theme_constant_override("outline_size", 6)
	ts_vb.add_child(time_skip_title)

	time_skip_sub = Label.new()
	time_skip_sub.text = "पाँच घंटे बाद — भानगढ़ किले के बेहद करीब!"
	time_skip_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_skip_sub.add_theme_font_size_override("font_size", 18)
	time_skip_sub.add_theme_color_override("font_color", Color(0.98, 0.72, 0.44))
	ts_vb.add_child(time_skip_sub)

	end_card = PanelContainer.new()
	end_card.set_anchors_preset(Control.PRESET_CENTER)
	end_card.offset_left = -335; end_card.offset_top = -175
	end_card.offset_right = 335; end_card.offset_bottom = 175
	end_card.visible = false
	end_card.add_theme_stylebox_override("panel", _h_style("parchment_tex", 14, 3))
	ui_root.add_child(end_card)

	var ec_vb = VBoxContainer.new()
	ec_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	ec_vb.add_theme_constant_override("separation", 14)
	end_card.add_child(ec_vb)

	var ec_title = Label.new()
	ec_title.text = "⬅️ भानगढ़ फोर्ट रोड पर मुड़ चुके हैं!"
	ec_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ec_title.add_theme_font_size_override("font_size", 20)
	ec_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
	ec_vb.add_child(ec_title)

	var ec_desc = Label.new()
	ec_desc.text = "500 मीटर आगे जाकर खून से लिखा WARNING बोर्ड देखा\nऔर पाँचों दोस्तों ने बाएँ (LEFT) मुड़कर भानगढ़ किले का रास्ता पकड़ लिया!\nअगले हिस्से में भानगढ़ किले का पूरा माहौल आपका इंतज़ार कर रहा है!"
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
	replay_btn.text = "🔄 REPLAY DRIVE"
	replay_btn.custom_minimum_size = Vector2(215, 48)
	replay_btn.add_theme_stylebox_override("normal", _h_style("gold_plaque", 10, 2))
	replay_btn.add_theme_color_override("font_color", Color(0.98, 0.88, 0.62))
	replay_btn.pressed.connect(func(): get_tree().reload_current_scene())
	ec_btns.add_child(replay_btn)

	var menu_btn = Button.new()
	menu_btn.text = "🏰 ENTER BHANGARH FORT (CH. 11) ➔"
	menu_btn.custom_minimum_size = Vector2(285, 48)
	menu_btn.add_theme_stylebox_override("normal", _h_style("ember_btn", 10, 2))
	menu_btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.86))
	menu_btn.pressed.connect(func():
		get_tree().change_scene_to_file("res://scenes/bhangarh_fort.tscn")
	)
	ec_btns.add_child(menu_btn)

# ==============================================================
# 5. STORY SEQUENCE: BOARDING -> PLAYABLE DRIVE -> 5 HOURS LATER
# ==============================================================
func _apply_camera_pov() -> void:
	if is_cockpit_pov:
		# Driver Eyes POV inside cabin (sees steering wheel, dash, windshield & Daksh beside!)
		cam_pivot.position = Vector3(0.44, 1.24, -0.14)
		cam.position = Vector3.ZERO
	else:
		# Classic 3rd-Person Chase SUV Driving Cam
		cam_pivot.position = Vector3(0.0, 1.95, 0.6)
		cam.position = Vector3(0.0, 0.55, 5.2)

func _start_boarding_sequence() -> void:
	current_phase = Phase.BOARD_CAR
	is_cockpit_pov = false
	cam_pivot.position = Vector3(0.0, 1.75, 0.0)
	cam.position = Vector3(-2.6, 0.65, 4.4)
	cam_pivot.rotation = Vector3(-0.14, -0.45, 0.0)

	_run_dialogue_sequence([
		{
			"speaker": "😎 दक्ष (DAKSH) — [गाड़ी के दरवाज़े खोलते हुए]",
			"avatar": tex_avatar_daksh,
			"color": Color(0.28, 0.95, 0.72),
			"voice": "bd_board_daksh",
			"text": "\"चलो भाई, बस के यात्री भी निकल गए! अब हम पांचों गाड़ी में बैठते हैं—और तू ड्राइव संभाल ले, भानगढ़ की तरफ चलते हैं!\""
		}
	], _animate_all_five_boarding)

func _animate_all_five_boarding() -> void:
	if audio_door_open and audio_door_open.stream: audio_door_open.play()
	var tw_d = create_tween()
	tw_d.set_parallel(true)
	tw_d.tween_property(door_l_pivot, "rotation_degrees:y", -66.0, 0.6)
	tw_d.tween_property(door_r_pivot, "rotation_degrees:y", 66.0, 0.6)
	await tw_d.finished

	# Walk all 5 friends smoothly into SUV doorways!
	standing_walking = true
	var tw_w = create_tween()
	tw_w.set_parallel(true)
	var goals = [
		Vector3(1.12, 0.0, -0.16),  # player -> right driver door
		Vector3(-1.12, 0.0, -0.16), # daksh -> left passenger door
		Vector3(-1.12, 0.0, 0.60),  # sahil -> rear left
		Vector3(-1.12, 0.0, 0.72),  # aashu -> rear center
		Vector3(1.12, 0.0, 0.60)    # shivam -> rear right
	]
	for idx in range(out_friends.size()):
		tw_w.tween_property(out_friends[idx], "position", goals[idx], 0.95)
	await tw_w.finished
	standing_walking = false

	for f in out_friends:
		f.visible = false
	for s in [seat_player, seat_daksh, seat_sahil, seat_aashu, seat_shivam]:
		s.visible = true

	if audio_door_close and audio_door_close.stream: audio_door_close.play()
	var tw_c = create_tween()
	tw_c.set_parallel(true)
	tw_c.tween_property(door_l_pivot, "rotation_degrees:y", 0.0, 0.5)
	tw_c.tween_property(door_r_pivot, "rotation_degrees:y", 0.0, 0.5)
	await tw_c.finished

	if audio_engine_start and audio_engine_start.stream: audio_engine_start.play()
	await get_tree().create_timer(0.65).timeout
	if audio_engine and audio_engine.stream: audio_engine.play()

	# Switch into Playable Driver Control!
	current_phase = Phase.PLAYABLE_DRIVE
	is_cockpit_pov = true
	look_yaw_off = 0.0
	look_pitch_off = -0.04
	_apply_camera_pov()
	skip_btn.visible = true
	if CheckpointManager:
		CheckpointManager.set_control_mode("vehicle")
		CheckpointManager.set_controls_suppressed(false)

	banner_label.text = "🚗 खुद ड्राइव करें: भानगढ़ हाईवे ([W/GAS] चलाएँ | [A/D] मोड़ें)"
	_show_toast("🚗 अब आप गाड़ी चला रहे हैं! [W / GAS] से रफ़्तार दें और [V] से अंदर/बाहर का व्यू बदलें!", 5.0)

func _trigger_5hr_time_skip() -> void:
	if current_phase != Phase.PLAYABLE_DRIVE:
		return
	current_phase = Phase.TIME_SKIP_5HR
	skip_btn.visible = false
	if subtitle_panel: subtitle_panel.visible = false
	if CheckpointManager:
		CheckpointManager.set_controls_suppressed(true)

	# Fade smoothly to dark obsidian & trigger booming "5 HOURS LATER" title card
	var tw_f = create_tween()
	tw_f.tween_property(fade_overlay, "color:a", 1.0, 1.0)
	if audio_engine:
		var tw_a = create_tween()
		tw_a.tween_property(audio_engine, "volume_db", -28.0, 1.0)
	await tw_f.finished

	if audio_boom and audio_boom.stream: audio_boom.play()
	_play_voice("bd_5hr_later")
	time_skip_card.visible = true
	var tw_ts = create_tween()
	tw_ts.tween_property(time_skip_card, "modulate:a", 1.0, 0.7)
	await get_tree().create_timer(3.2).timeout

	var tw_ts_out = create_tween()
	tw_ts_out.tween_property(time_skip_card, "modulate:a", 0.0, 0.6)
	await tw_ts_out.finished
	time_skip_card.visible = false

	# Teleport SUV onto straight Aravalli Bhangarh Approach facing "BHANGARH FORT 500M" board!
	car_pos = Vector3(junction_x, 0.0, APPROACH_START_Z)
	car_yaw = 0.0
	car_speed = 0.0
	steer_input = 0.0
	approach_stage = 0
	suv_root.position = car_pos
	suv_root.rotation.y = 0.0
	is_cockpit_pov = true
	look_yaw_off = 0.0
	look_pitch_off = -0.04
	_apply_camera_pov()

	if audio_engine:
		audio_engine.volume_db = -10.0
		if audio_engine.stream and not audio_engine.playing:
			audio_engine.play()

	var tw_in = create_tween()
	tw_in.tween_property(fade_overlay, "color:a", 0.0, 1.1)
	await tw_in.finished

	current_phase = Phase.BHANGARH_APPROACH
	if CheckpointManager:
		CheckpointManager.set_control_mode("vehicle")
		CheckpointManager.set_controls_suppressed(false)

	banner_label.text = "🚗 5 HOURS LATER — सामने 'BHANGARH FORT 500M' बोर्ड है! आगे बढ़ें!"
	speed_label.text = "🚗 0 KM/H | 🏰 500 M"
	_show_toast("🌙 5 घंटे बाद... सामने 'BHANGARH FORT 500M' बोर्ड दिख रहा है—[W/GAS] से आगे बढ़ें!", 5.0)

func _finish_left_turn_arrival() -> void:
	if current_phase != Phase.BHANGARH_APPROACH:
		return
	current_phase = Phase.MISSION_COMPLETE
	if subtitle_panel: subtitle_panel.visible = false
	if CheckpointManager:
		CheckpointManager.set_controls_suppressed(true)

	is_cockpit_pov = false
	_apply_camera_pov()
	cam_pivot.rotation = Vector3(-0.08, -0.35, 0.0)
	cam.position = Vector3(-1.4, 0.55, 5.0)

	if audio_engine:
		var tw_a = create_tween()
		tw_a.tween_property(audio_engine, "volume_db", -32.0, 1.1)
	var tw_s = create_tween()
	tw_s.tween_property(self, "car_speed", 0.0, 0.9)

	banner_label.text = "⬅️ भानगढ़ किले के रास्ते पर मोड़ ले लिया!"
	speed_label.text = "📍 BHANGARH ROAD"
	await get_tree().create_timer(1.6).timeout
	if audio_engine: audio_engine.stop()
	end_card.visible = true

# ==============================================================
# 6. DIALOGUE, INPUT & DRIVING PHYSICS LOOP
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
	if not can_advance_dialogue: return
	dialogue_idx += 1
	_show_current_dialogue()

func _show_toast(msg: String, duration: float = 3.5) -> void:
	if not toast_panel or not toast_label: return
	toast_label.text = msg
	toast_panel.visible = true
	toast_timer = duration

func _toggle_camera_pov() -> void:
	if current_phase not in [Phase.PLAYABLE_DRIVE, Phase.BHANGARH_APPROACH]: return
	is_cockpit_pov = not is_cockpit_pov
	_apply_camera_pov()

func _input(event: InputEvent) -> void:
	if subtitle_panel and subtitle_panel.visible and can_advance_dialogue:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER]:
			_advance_dialogue()
			get_viewport().set_input_as_handled()
			return

	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_V:
		_toggle_camera_pov()

	if current_phase in [Phase.PLAYABLE_DRIVE, Phase.BHANGARH_APPROACH]:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and event.position.y > 110 and event.position.y < 520:
				is_dragging_look = true
			elif not event.pressed:
				is_dragging_look = false
		elif event is InputEventMouseMotion and is_dragging_look:
			look_yaw_off = clampf(look_yaw_off - event.relative.x * 0.0045, -1.35, 1.35)
			look_pitch_off = clampf(look_pitch_off - event.relative.y * 0.0035, -0.35, 0.25)
		elif event is InputEventScreenTouch:
			if event.pressed and drag_touch_id == -1 and event.position.x > 290 and event.position.x < 940 and event.position.y > 110:
				drag_touch_id = event.index
			elif not event.pressed and event.index == drag_touch_id:
				drag_touch_id = -1
		elif event is InputEventScreenDrag and event.index == drag_touch_id:
			look_yaw_off = clampf(look_yaw_off - event.relative.x * 0.0055, -1.35, 1.35)
			look_pitch_off = clampf(look_pitch_off - event.relative.y * 0.004, -0.35, 0.25)

func _process(delta: float) -> void:
	anim_time += delta

	if blood_board_light:
		var flk = sin(anim_time * 13.0) * sin(anim_time * 27.0)
		blood_board_light.light_energy = 6.5 if flk > -0.35 else 1.4

	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0 and toast_panel:
			toast_panel.visible = false

	if standing_walking:
		for i in range(out_friends.size()):
			_animate_limbs(out_friends[i], anim_time + float(i) * 0.25, true)

	if current_phase in [Phase.PLAYABLE_DRIVE, Phase.BHANGARH_APPROACH]:
		var throttle: float = 0.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_action_pressed("move_forward") or Input.is_action_pressed("ui_up"):
			throttle += 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Input.is_action_pressed("move_backward") or Input.is_action_pressed("ui_down"):
			throttle -= 1.0

		var st_raw: float = 0.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or Input.is_action_pressed("move_left") or Input.is_action_pressed("ui_left"):
			st_raw += 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or Input.is_action_pressed("move_right") or Input.is_action_pressed("ui_right"):
			st_raw -= 1.0

		steer_input = lerpf(steer_input, st_raw, delta * 8.0)

		if throttle > 0.05:
			car_speed = minf(DRIVE_MAX_SPEED, car_speed + DRIVE_ACCEL * throttle * delta)
		elif throttle < -0.05:
			car_speed = maxf(-6.0, car_speed + DRIVE_BRAKE * throttle * delta)
		else:
			car_speed = lerpf(car_speed, 0.0, delta * 1.6)

		var in_junction = current_phase == Phase.BHANGARH_APPROACH and car_pos.z <= -656.0 and car_pos.x >= junction_x - 4.2
		if absf(car_speed) > 0.4 or (in_junction and absf(st_raw) > 0.1 and throttle > 0.05):
			var steer_sign = 1.0 if car_speed >= 0.0 else -1.0
			var turn_gain = 1.50 if in_junction else 1.15
			var spd_factor = 0.75 if (in_junction and absf(car_speed) < 6.0) else minf(1.0, absf(car_speed) / 8.0)
			car_yaw += steer_input * turn_gain * steer_sign * delta * spd_factor

		var fwd = Vector3(-sin(car_yaw), 0.0, -cos(car_yaw))
		car_pos += fwd * car_speed * delta

		if current_phase == Phase.PLAYABLE_DRIVE:
			car_pos.z = minf(car_pos.z, 6.0)
			var cx = _road_center_x(car_pos.z)
			car_pos.x = clampf(car_pos.x, cx - 3.3, cx + 3.3)
		else:
			car_pos.z = clampf(car_pos.z, -736.0, APPROACH_START_Z + 5.0)
			if car_pos.x < junction_x - 4.2:
				# Turned onto Left Bhangarh Fort Road (-X direction)
				car_pos.z = clampf(car_pos.z, JUNCTION_Z - 3.3, JUNCTION_Z + 3.3)
				car_pos.x = maxf(car_pos.x, junction_x - 76.0)
			elif car_pos.z >= JUNCTION_Z - 4.2 and car_pos.z <= JUNCTION_Z + 4.2:
				# Inside T-Junction Mouth: straight highway stays open, keep LEFT open!
				car_pos.x = minf(car_pos.x, junction_x + 3.3)
			else:
				car_pos.x = clampf(car_pos.x, junction_x - 3.3, junction_x + 3.3)

		suv_root.position = car_pos
		suv_root.rotation.y = car_yaw

		# Visual suspension bounce, wheel spin & steering wheel turn
		if steering_wheel:
			steering_wheel.rotation.y = steer_input * 0.65
		for wm in wheel_meshes:
			wm.rotate_x(-car_speed * delta / 0.37)
		if suv_body:
			suv_body.position.y = sin(anim_time * 11.0) * 0.012 * minf(1.0, absf(car_speed) / 10.0)
			suv_body.rotation.z = lerpf(suv_body.rotation.z, -steer_input * 0.03 * minf(1.0, absf(car_speed) / 15.0), delta * 6.0)

		cam_pivot.rotation.y = look_yaw_off
		cam_pivot.rotation.x = look_pitch_off

		if audio_engine:
			audio_engine.pitch_scale = lerpf(audio_engine.pitch_scale, 0.85 + absf(car_speed) / DRIVE_MAX_SPEED * 0.75, delta * 5.0)

		if current_phase == Phase.PLAYABLE_DRIVE:
			var dist_driven = maxf(0.0, -car_pos.z)
			var rem_m = max(0, int(-DRIVE_TARGET_Z - dist_driven))
			speed_label.text = "🚗 %d KM/H | %d M" % [int(absf(car_speed) * 3.2), rem_m]

			# Mid-drive voiced chats inside the SUV!
			if dist_driven >= 55.0 and drive_chat_stage == 0:
				drive_chat_stage = 1
				_trigger_drive_bubble("😎 दक्ष (DAKSH)", tex_avatar_daksh, Color(0.28, 0.95, 0.72), "bd_drive_daksh", "\"संभाल के चलाना भाई! जंगल का हाईवे बड़ा घुमावदार और सुनसान है—हेडलाइट हाई बीम पर रखना!\"")
			elif dist_driven >= 140.0 and drive_chat_stage == 1:
				drive_chat_stage = 2
				_trigger_drive_bubble("👓 आशुतोष (AASHUTOSH)", tex_avatar_aashu, Color(0.45, 0.82, 1.0), "bd_drive_aashu", "\"अभी भानगढ़ पहुँचने में करीब पाँच घंटे का सफ़र बाकी है। रात काफी गहरी हो चुकी है—सीधे चलते रहो!\"")

			if car_pos.z <= DRIVE_TARGET_Z:
				_trigger_5hr_time_skip()
		else:
			if car_pos.x >= junction_x - 4.2:
				var disp_m = clampi(int(round((car_pos.z - JUNCTION_Z) / (SIGN_500M_Z - JUNCTION_Z) * 500.0)), 0, 560)
				speed_label.text = "🚗 %d KM/H | 🏰 %d M" % [int(absf(car_speed) * 3.2), disp_m]
			else:
				var left_prog = clampi(int(round((junction_x - 4.2 - car_pos.x) / absf(LEFT_ROAD_GOAL_X_OFF + 4.2) * 100.0)), 0, 100)
				speed_label.text = "🚗 %d KM/H | ⬅️ %d%%" % [int(absf(car_speed) * 3.2), left_prog]

			if approach_stage == 0 and car_pos.z <= SIGN_500M_Z + 18.0:
				approach_stage = 1
				banner_label.text = "🏰 BHANGARH FORT — 500 M: सीधे 500 मीटर आगे बढ़ें!"
				_trigger_drive_bubble("🎒 साहिल (SAHIL)", tex_avatar_sahil, Color(1.0, 0.82, 0.42), "bd_500m_sign", "\"देखो सामने बोर्ड आ गया — भानगढ़ फोर्ट 500 मीटर! तैयार हो जाओ भाई लोग, बस 500m आगे ही है!\"")
			elif approach_stage == 1 and car_pos.z <= JUNCTION_Z + 38.0:
				approach_stage = 2
				banner_label.text = "☠️ लेफ्ट में खून से लिखा WARNING बोर्ड! [A / LEFT] से बाएँ मुड़ें!"
				_show_toast("⬅️ लेफ्ट में WARNING बोर्ड है! [A / LEFT] दबाकर बाएँ भानगढ़ रोड पर मुड़ें!", 5.0)
				_trigger_drive_bubble("🔥 शिवम (SHIVAM)", tex_avatar_shivam, Color(1.0, 0.56, 0.34), "bd_warn_board", "\"अरे भाई देख! रोड के लेफ्ट में उस बोर्ड पर लाल खून से WARNING भानगढ़ फोर्ट और LEFT का निशान है — यहीं से लेफ्ट मोड़ ले!\"")
			elif approach_stage == 2 and car_pos.x < junction_x - 8.5:
				approach_stage = 3
				banner_label.text = "⬅️ भानगढ़ फोर्ट रोड! सीधे अंदर की तरफ बढ़ें..."
				_trigger_drive_bubble("👓 आशुतोष (AASHUTOSH)", tex_avatar_aashu, Color(0.45, 0.82, 1.0), "bd_left_turn", "\"लो हमने लेफ्ट मोड़ ले लिया! अब यही डरावना रास्ता सीधा भानगढ़ किले के अंदर जाता है — संभाल के चलो!\"")
			elif approach_stage == 2 and car_pos.z < JUNCTION_Z - 11.0 and car_pos.x >= junction_x - 4.2:
				banner_label.text = "↩️ मोड़ पीछे छूट गया! [S] से थोड़ा रिवर्स करके बाएँ (LEFT) मुड़ें!"

			if car_pos.x <= junction_x + LEFT_ROAD_GOAL_X_OFF:
				_finish_left_turn_arrival()

func _trigger_drive_bubble(spk: String, av: Texture2D, col: Color, v_key: String, txt: String) -> void:
	if not subtitle_panel: return
	subtitle_panel.visible = true
	speaker_label.text = spk
	speaker_label.add_theme_color_override("font_color", col)
	dialogue_label.text = txt
	avatar_rect.texture = av
	can_advance_dialogue = false
	_play_voice(v_key)
	await get_tree().create_timer(4.8).timeout
	if current_phase in [Phase.PLAYABLE_DRIVE, Phase.BHANGARH_APPROACH] and dialogue_label.text == txt:
		subtitle_panel.visible = false
