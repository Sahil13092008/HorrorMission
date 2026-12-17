extends Node3D

# ==============================================================
# BUS_STAND.GD
# Post-Bhangarh Kripal POV Scene -> Return to the 3 Friends!
# 1. Boys School Courtyard + Cycle Stand + Familiar Front Neighborhood Houses
# 2. Exit via School's RIGHT SIDE GATE (+X) onto a ~135m Scenic Town & Bazaar Road
# 3. Turn at Bazaar Chowk -> Arrive at Pansemal Main Bus Stand
# 4. Inspect Parked Buses to Find "भानगढ़ / अलवर एक्सप्रेस"
# 5. Outside Bhangarh Bus: Check Money -> Only ₹800 combined, need ₹3,000!
# 6. Cyber-Vault 3-Stage Brain Puzzle Mini-Game -> Unlocks ₹3,000 + Real Hindi Voiceovers!
# 7. Persistent Top-Center Money HUD ("💰 ₹ 3,000")
# ==============================================================

enum Phase {
	CYCLE_INTRO,
	WALK_TO_BUS_STAND,
	SEARCH_BUSES,
	MONEY_CONVO,
	READY_FOR_PUZZLE,
	PUZZLE_OPEN,
	MONEY_CELEBRATION,
	MISSION_COMPLETE
}

var current_phase: Phase = Phase.CYCLE_INTRO

# --- WALKING & CAMERA SETTINGS ---
const WALK_SPEED: float = 5.4
const SPRINT_SPEED: float = 8.4
const CHOWK_X: float = 78.0
const BUS_STAND_ENTRY_Z: float = -26.5

# Seamless overlapping walkable corridors:
# 1. School Courtyard -> 2. Eastbound Side-Gate Road -> 3. Northbound Town Highway -> 4. Bus Stand Concourse
const WALK_ZONES: Array[Rect2] = [
	Rect2(-9.5, 24.0, 21.0, 15.0),    # School Courtyard (X:-9.5..11.5, Z:24..39)
	Rect2(10.0, 26.2, 73.5, 9.6),     # Eastbound Bazaar Road (X:10..83.5, Z:26.2..35.8)
	Rect2(72.8, -28.0, 10.6, 63.8),   # Northbound Highway to Bus Stand (X:72.8..83.4, Z:-28..35.8)
	Rect2(58.0, -56.0, 40.0, 31.0)    # Pansemal Bus Stand Concourse (X:58..98, Z:-56..-25)
]

var solid_boxes: Array[Rect2] = []

var player_pos: Vector3 = Vector3(-1.5, 0.0, 31.5)
var player_yaw: float = -PI * 0.5   # Facing East (+X) straight toward School Side Gate!
var cam_pitch: float = -0.16
var is_first_person: bool = false
var walk_anim_time: float = 0.0
var is_dragging_look: bool = false
var drag_touch_id: int = -1

# Interactive targets at Bus Stand
var bus_targets: Array[Dictionary] = []
var locker_pos: Vector3 = Vector3(91.5, 0.0, -37.5)
var bhangarh_bus_spot: Vector3 = Vector3(83.6, 0.0, -41.5)
var checked_buses: Dictionary = {}
var active_interact_id: String = ""

# Dialogue & Voice state
var active_dialogues: Array[Dictionary] = []
var dialogue_idx: int = 0
var can_advance_dialogue: bool = false
var dialogue_done_callback: Callable

# --- NODE REFERENCES ---
var world_env: WorldEnvironment
var moon_light: DirectionalLight3D
var cam_pivot: Node3D
var cam: Camera3D

var player_root: Node3D
var player_visual: Node3D
var sahil_node: Node3D
var aashu_node: Node3D
var locker_beacon: CSGCylinder3D
var bus_beacon: CSGCylinder3D
var stand_beacon: CSGCylinder3D
var gate_beacon: CSGCylinder3D

# Audio
var audio_ambience: AudioStreamPlayer
var audio_footstep: AudioStreamPlayer
var audio_bus_idle: AudioStreamPlayer
var audio_sfx_click: AudioStreamPlayer
var audio_sfx_unlock: AudioStreamPlayer
var audio_voice: AudioStreamPlayer
var voice_streams: Dictionary = {}

# --- HUD UI ---
var ui_root: CanvasLayer
var mission_banner: PanelContainer
var banner_label: Label
var dist_label: Label
var view_btn: Button
var skip_walk_btn: Button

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
var replay_btn: Button
var next_btn: Button

# --- CYBER-VAULT PUZZLE MINI-GAME UI ---
var puzzle_overlay: ColorRect
var puzzle_panel: PanelContainer
var puzzle_stage_lbl: Label
var puzzle_cash_lbl: Label
var puzzle_stepper_pills: Array[PanelContainer] = []
var puzzle_stepper_lbls: Array[Label] = []
var puzzle_stage_container: Control
var puzzle_status_lbl: Label
var puzzle_current_stage: int = 1
var puzzle_transitioning: bool = false

# Puzzle Stage 1 (Logic Code 0-4-2)
var code_digits: Array[int] = [0, 0, 0]
var code_digit_labels: Array[Label] = []
var code_attempts: int = 0
var code_hint_lbl: Label

# Puzzle Stage 2 (4x4 Power Circuit Connect)
var circuit_base_masks: Array[int] = []
var circuit_rots: Array[int] = []
var circuit_powered: Array[bool] = []
var circuit_tile_nodes: Array[Control] = []
var circuit_btn_nodes: Array[Button] = []

# Puzzle Stage 3 (3x3 Rupee Magic Matrix -> Sum ₹1,500)
const MAGIC_FIXED = {0: 800, 4: 500, 5: 700, 7: 900}
const NOTE_COLORS = {
	100: Color(0.38, 0.24, 0.58),
	200: Color(0.76, 0.38, 0.10),
	300: Color(0.10, 0.44, 0.46),
	400: Color(0.16, 0.32, 0.68),
	600: Color(0.62, 0.18, 0.44)
}
var magic_board: Array[int] = [800, 0, 0, 0, 500, 700, 0, 900, 0]
var magic_tray: Array[int] = [100, 200, 300, 400, 600]
var selected_note: int = -1
var magic_cell_btns: Array[Button] = []
var magic_row_lbls: Array[Label] = []
var magic_col_lbls: Array[Label] = []
var magic_tray_btns: Dictionary = {}

# Textures
var tex_avatar_player: Texture2D
var tex_avatar_sahil: Texture2D
var tex_avatar_aashu: Texture2D
var tex_sahil_shirt: Texture2D

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if CheckpointManager:
		CheckpointManager.hide_money()
		CheckpointManager.set_control_mode("adventure")
		CheckpointManager.set_controls_suppressed(true)

	tex_avatar_player = load("res://textures/avatar_player.png")
	tex_avatar_sahil = load("res://textures/avatar_sahil.png")
	tex_avatar_aashu = load("res://textures/avatar_aashutosh.png")
	tex_sahil_shirt = load("res://textures/tex_sahil_shirt.png")

	_setup_environment()
	_setup_audio()
	_build_world()
	_build_characters()
	_build_ui()
	_build_puzzle_modal()

	_start_cycle_intro()

# ==============================================================
# 1. ENVIRONMENT & PROCEDURAL PBR MATERIALS
# ==============================================================
func _setup_environment() -> void:
	var env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky = Sky.new()
	var sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.03, 0.04, 0.11)
	sky_mat.sky_horizon_color = Color(0.15, 0.10, 0.19)
	sky_mat.ground_bottom_color = Color(0.02, 0.02, 0.03)
	sky_mat.ground_horizon_color = Color(0.10, 0.08, 0.14)
	sky.sky_material = sky_mat
	env.sky = sky

	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.44, 0.56)
	env.ambient_light_energy = 0.85

	env.fog_enabled = true
	env.fog_light_color = Color(0.13, 0.13, 0.21)
	env.fog_density = 0.0052
	env.fog_aerial_perspective = 0.4

	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.08
	env.tonemap_white = 1.15

	world_env = WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	moon_light = DirectionalLight3D.new()
	moon_light.light_color = Color(0.78, 0.85, 1.0)
	moon_light.light_energy = 1.1
	moon_light.rotation_degrees = Vector3(-42.0, 28.0, 0.0)
	moon_light.shadow_enabled = true
	moon_light.shadow_blur = 1.4
	add_child(moon_light)

func _create_mat(col: Color, rough: float = 0.8, metal: float = 0.0, emit: Color = Color.BLACK, emit_eng: float = 0.0) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_eng > 0.0:
		m.emission_enabled = true
		m.emission = emit
		m.emission_energy_multiplier = emit_eng
	return m

func _create_noise_pbr_mat(col: Color, freq: float, bump: float, rough: float) -> StandardMaterial3D:
	var m = _create_mat(col, rough)
	var fn = FastNoiseLite.new()
	fn.noise_type = FastNoiseLite.TYPE_SIMPLEX
	fn.frequency = freq
	var nt = NoiseTexture2D.new()
	nt.width = 128
	nt.height = 128
	nt.noise = fn
	nt.as_normal_map = true
	nt.bump_strength = bump
	m.normal_enabled = true
	m.normal_texture = nt
	return m

# ==============================================================
# 2. AUDIO SETUP (INCLUDING REAL HINDI NEURAL VOICE LINES!)
# ==============================================================
func _load_audio_safe(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is AudioStream:
			return res
	if FileAccess.file_exists(path):
		var f = FileAccess.open(path, FileAccess.READ)
		if f:
			var bytes = f.get_buffer(f.get_length())
			if path.ends_with(".mp3"):
				var mp3 = AudioStreamMP3.new()
				mp3.data = bytes
				return mp3
			elif path.ends_with(".wav"):
				var wav = AudioStreamWAV.new()
				wav.data = bytes.slice(44) if bytes.size() > 44 else bytes
				return wav
	return null

func _setup_audio() -> void:
	var root = Node.new()
	root.name = "AudioRoot"
	add_child(root)

	audio_ambience = AudioStreamPlayer.new()
	audio_ambience.stream = _load_audio_safe("res://audio/street_ambience.wav")
	audio_ambience.volume_db = -10.0
	root.add_child(audio_ambience)
	if audio_ambience.stream:
		audio_ambience.play()

	audio_footstep = AudioStreamPlayer.new()
	audio_footstep.stream = _load_audio_safe("res://audio/stone_footsteps.wav")
	audio_footstep.volume_db = -6.0
	root.add_child(audio_footstep)

	audio_bus_idle = AudioStreamPlayer.new()
	audio_bus_idle.stream = _load_audio_safe("res://audio/car_engine_loop.wav")
	audio_bus_idle.volume_db = -18.0
	audio_bus_idle.pitch_scale = 0.72
	root.add_child(audio_bus_idle)

	audio_sfx_click = AudioStreamPlayer.new()
	audio_sfx_click.stream = _load_audio_safe("res://audio/radar_ping.wav")
	audio_sfx_click.volume_db = -5.0
	root.add_child(audio_sfx_click)

	audio_sfx_unlock = AudioStreamPlayer.new()
	audio_sfx_unlock.stream = _load_audio_safe("res://audio/fir_stamp.wav")
	audio_sfx_unlock.volume_db = 0.0
	root.add_child(audio_sfx_unlock)

	audio_voice = AudioStreamPlayer.new()
	audio_voice.volume_db = 4.5
	root.add_child(audio_voice)

	var voice_keys = [
		"bus_intro_sahil",
		"bus_intro_aashu",
		"bus_intro_player",
		"bus_arrive_sahil",
		"bus_check_indore_sahil",
		"bus_check_ujjain_aashu",
		"bus_found_aashu",
		"bus_money_player",
		"bus_money_sahil",
		"bus_money_aashu",
		"bus_locker_sahil",
		"bus_locker_player",
		"bus_win_sahil",
		"bus_win_aashu"
	]
	for k in voice_keys:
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
	if audio_sfx_click and audio_sfx_click.stream:
		audio_sfx_click.pitch_scale = pitch
		audio_sfx_click.play()

func _play_unlock() -> void:
	if audio_sfx_unlock and audio_sfx_unlock.stream:
		audio_sfx_unlock.pitch_scale = 1.05
		audio_sfx_unlock.play()

# ==============================================================
# 3. 3D WORLD CONSTRUCTION (SCHOOL + SIDE GATE + 135M ROAD + BUS STAND)
# ==============================================================
func _build_world() -> void:
	var mat_asphalt = _create_noise_pbr_mat(Color(0.11, 0.11, 0.13), 0.16, 2.8, 0.76)
	var mat_concrete = _create_noise_pbr_mat(Color(0.24, 0.23, 0.22), 0.12, 2.2, 0.85)
	var mat_school_ground = _create_noise_pbr_mat(Color(0.20, 0.22, 0.18), 0.10, 2.0, 0.88)
	var mat_cream = _create_noise_pbr_mat(Color(0.86, 0.80, 0.68), 0.08, 1.5, 0.82)
	var mat_terracotta = _create_mat(Color(0.62, 0.24, 0.16), 0.8)
	var mat_iron = _create_mat(Color(0.16, 0.18, 0.21), 0.45, 0.75)
	var mat_tin_roof = _create_mat(Color(0.26, 0.34, 0.44), 0.55, 0.5)
	var mat_yellow_line = _create_mat(Color(0.95, 0.82, 0.18), 0.6)

	# --- GROUND & ROAD NETWORK ---
	# 1. Boys School Courtyard Floor (X:-11..11, Z:23..40)
	var school_yard = CSGBox3D.new()
	school_yard.size = Vector3(23.0, 0.2, 18.0)
	school_yard.position = Vector3(0.0, -0.1, 31.5)
	school_yard.material = mat_school_ground
	add_child(school_yard)

	# 1b. Familiar Front School Boulevard extending South (+Z = 40..84) so old town houses remain intact!
	var front_road = CSGBox3D.new()
	front_road.size = Vector3(11.0, 0.2, 46.0)
	front_road.position = Vector3(0.0, -0.1, 63.0)
	front_road.material = mat_asphalt
	add_child(front_road)

	# 2. Eastbound Road out of Right Side Gate (X:10.5..83.5, Z:26..36)
	var road_east = CSGBox3D.new()
	road_east.size = Vector3(74.0, 0.2, 10.2)
	road_east.position = Vector3(47.0, -0.1, 31.0)
	road_east.material = mat_asphalt
	add_child(road_east)

	for sz in [25.0, 37.0]:
		var sw = CSGBox3D.new()
		sw.size = Vector3(68.0, 0.30, 2.2)
		sw.position = Vector3(44.5, 0.05, sz)
		sw.material = mat_concrete
		add_child(sw)

	for dx in range(14, 78, 5):
		var dash_x = CSGBox3D.new()
		dash_x.size = Vector3(2.2, 0.02, 0.22)
		dash_x.position = Vector3(float(dx), 0.01, 31.0)
		dash_x.material = mat_yellow_line
		add_child(dash_x)

	# 3. Northbound Town Highway from Chowk (X:78.0) up to Bus Stand (Z:-26)
	var road_north = CSGBox3D.new()
	road_north.size = Vector3(11.2, 0.2, 64.0)
	road_north.position = Vector3(CHOWK_X, -0.1, 4.0)
	road_north.material = mat_asphalt
	add_child(road_north)

	for sx in [71.5, 84.5]:
		var sw_n = CSGBox3D.new()
		sw_n.size = Vector3(2.2, 0.30, 56.0)
		sw_n.position = Vector3(sx, 0.05, 0.0)
		sw_n.material = mat_concrete
		add_child(sw_n)

	for dz in range(-24, 29, 5):
		var dash_z = CSGBox3D.new()
		dash_z.size = Vector3(0.22, 0.02, 2.2)
		dash_z.position = Vector3(CHOWK_X, 0.01, float(dz))
		dash_z.material = mat_yellow_line
		add_child(dash_z)

	# 4. Pansemal Bus Stand Concourse (X:56..100, Z:-58..-25)
	var concourse = CSGBox3D.new()
	concourse.size = Vector3(44.0, 0.2, 34.0)
	concourse.position = Vector3(CHOWK_X, -0.1, -41.5)
	concourse.material = mat_asphalt
	add_child(concourse)

	var platform = CSGBox3D.new()
	platform.size = Vector3(38.0, 0.28, 6.5)
	platform.position = Vector3(CHOWK_X, 0.04, -53.5)
	platform.material = mat_concrete
	add_child(platform)

	# --- BUILD ZONES ---
	_build_school_compound_and_front_neighborhood(mat_cream, mat_terracotta, mat_iron, mat_tin_roof)
	_build_long_town_route()
	_build_bus_stand_terminal(mat_cream, mat_iron, mat_tin_roof)

func _build_school_compound_and_front_neighborhood(mat_cream: StandardMaterial3D, mat_terracotta: StandardMaterial3D, mat_iron: StandardMaterial3D, mat_tin: StandardMaterial3D) -> void:
	var sg = Node3D.new()
	sg.name = "SchoolCompound"
	add_child(sg)

	# North School Heritage Facade (Z = 21.5)
	var school_wall = CSGBox3D.new()
	school_wall.size = Vector3(23.0, 6.2, 2.4)
	school_wall.position = Vector3(0.0, 3.1, 21.5)
	school_wall.material = mat_cream
	sg.add_child(school_wall)

	var cornice = CSGBox3D.new()
	cornice.size = Vector3(23.6, 0.65, 2.7)
	cornice.position = Vector3(0.0, 6.1, 21.5)
	cornice.material = mat_terracotta
	sg.add_child(cornice)

	var school_sign = Label3D.new()
	school_sign.text = "🏫 शासकीय उत्कृष्ट बालक उच्चतर माध्यमिक विद्यालय"
	school_sign.font_size = 34
	school_sign.modulate = Color(1.0, 0.88, 0.35)
	school_sign.outline_size = 6
	school_sign.position = Vector3(0.0, 4.9, 22.8)
	sg.add_child(school_sign)

	# Classroom windows + sunshades (chhajjas) on school building
	var mat_win = _create_mat(Color(0.16, 0.24, 0.32), 0.3, 0.2, Color(0.95, 0.82, 0.45), 0.35)
	for wx in [-7.5, -3.5, 3.5, 7.5]:
		var win = CSGBox3D.new()
		win.size = Vector3(2.0, 1.5, 0.12)
		win.position = Vector3(wx, 2.8, 22.74)
		win.material = mat_win
		sg.add_child(win)

		var chhajja = CSGBox3D.new()
		chhajja.size = Vector3(2.4, 0.12, 0.7)
		chhajja.position = Vector3(wx, 3.65, 23.0)
		chhajja.rotation_degrees = Vector3(14.0, 0.0, 0.0)
		chhajja.material = mat_terracotta
		sg.add_child(chhajja)

	# West Boundary Wall (X = -10.5)
	var west_wall = CSGBox3D.new()
	west_wall.size = Vector3(0.6, 2.4, 18.0)
	west_wall.position = Vector3(-10.5, 1.2, 31.5)
	west_wall.material = mat_cream
	sg.add_child(west_wall)

	# South Front Compound Wall & School Main Gate (Z = 40.0) — preserves familiar front road!
	for sx in [-7.5, 7.5]:
		var sw = CSGBox3D.new()
		sw.size = Vector3(6.2, 2.4, 0.6)
		sw.position = Vector3(sx, 1.2, 40.0)
		sw.material = mat_cream
		sg.add_child(sw)

	for px in [-4.2, 4.2]:
		var gp = CSGBox3D.new()
		gp.size = Vector3(0.9, 3.6, 0.9)
		gp.position = Vector3(px, 1.8, 40.0)
		gp.material = mat_terracotta
		sg.add_child(gp)

	var main_gate_arch = CSGBox3D.new()
	main_gate_arch.size = Vector3(9.4, 0.75, 0.8)
	main_gate_arch.position = Vector3(0.0, 3.8, 40.0)
	main_gate_arch.material = mat_cream
	sg.add_child(main_gate_arch)

	# Familiar Neighborhood Houses visible outside School Main Gate (+Z = 48..76) so nothing feels deleted!
	_build_indian_house(Vector3(-10.5, 0.0, 52.0), Color(0.74, 0.84, 0.88), true)
	_build_indian_house(Vector3(10.5, 0.0, 54.0), Color(0.92, 0.78, 0.62), false)
	_build_indian_house(Vector3(-10.5, 0.0, 68.0), Color(0.86, 0.72, 0.78), true)
	_build_indian_house(Vector3(10.5, 0.0, 70.0), Color(0.76, 0.86, 0.72), false)

	# East Boundary Wall with RIGHT-SIDE EXIT GATE (X = 11.0, Z = 31.0)!
	for wz in [25.0, 37.5]:
		var ew = CSGBox3D.new()
		ew.size = Vector3(0.6, 2.5, 5.2)
		ew.position = Vector3(11.0, 1.25, wz)
		ew.material = mat_cream
		sg.add_child(ew)

	for pz in [28.0, 34.0]:
		var ep = CSGBox3D.new()
		ep.size = Vector3(0.9, 3.8, 0.9)
		ep.position = Vector3(11.0, 1.9, pz)
		ep.material = mat_terracotta
		sg.add_child(ep)

	var side_gate_arch = CSGBox3D.new()
	side_gate_arch.size = Vector3(0.8, 0.8, 6.8)
	side_gate_arch.position = Vector3(11.0, 3.9, 31.0)
	side_gate_arch.material = mat_cream
	sg.add_child(side_gate_arch)

	# Open Iron Gate Leaves swung outward
	for gz in [28.2, 33.8]:
		var leaf = CSGBox3D.new()
		leaf.size = Vector3(2.2, 2.2, 0.12)
		leaf.position = Vector3(12.1, 1.1, gz)
		leaf.rotation_degrees = Vector3(0.0, 18.0 if gz < 31.0 else -18.0, 0.0)
		leaf.material = mat_iron
		sg.add_child(leaf)

	var side_gate_lbl = Label3D.new()
	side_gate_lbl.text = "🚪 साइड गेट ➔ बस स्टैंड रोड (BUS STAND EXIT)"
	side_gate_lbl.font_size = 22
	side_gate_lbl.modulate = Color(0.45, 1.0, 0.65)
	side_gate_lbl.outline_size = 5
	side_gate_lbl.position = Vector3(10.4, 3.9, 31.0)
	side_gate_lbl.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	sg.add_child(side_gate_lbl)

	gate_beacon = _create_beacon(Color(0.35, 1.0, 0.65, 0.22))
	gate_beacon.position = Vector3(12.5, 3.0, 31.0)
	add_child(gate_beacon)

	# Cycle Parking Shed on West side of Courtyard (X = -6.2, Z = 31.5)
	var shed = Node3D.new()
	shed.position = Vector3(-6.2, 0.0, 31.5)
	sg.add_child(shed)

	var roof = CSGBox3D.new()
	roof.size = Vector3(4.5, 0.12, 6.2)
	roof.position = Vector3(0.0, 2.55, 0.0)
	roof.rotation_degrees = Vector3(0.0, 0.0, -7.0)
	roof.material = mat_tin
	shed.add_child(roof)

	for px in [-1.9, 1.9]:
		for pz in [-2.6, 2.6]:
			var post = CSGCylinder3D.new()
			post.radius = 0.06
			post.height = 2.6
			post.position = Vector3(px, 1.3, pz)
			post.material = mat_iron
			shed.add_child(post)

	var stand_sign = Label3D.new()
	stand_sign.text = "🚲 साइकिल पार्किंग स्टैंड"
	stand_sign.font_size = 22
	stand_sign.modulate = Color(0.45, 0.95, 1.0)
	stand_sign.position = Vector3(2.1, 2.35, 0.0)
	stand_sign.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	shed.add_child(stand_sign)

	var shed_light = OmniLight3D.new()
	shed_light.light_color = Color(1.0, 0.85, 0.55)
	shed_light.light_energy = 2.6
	shed_light.omni_range = 10.0
	shed_light.position = Vector3(0.0, 2.25, 0.0)
	shed.add_child(shed_light)

	var bike_cols = [
		Color(0.15, 0.72, 0.60), # Player's teal cycle
		Color(0.88, 0.18, 0.18), # Sahil's red cycle
		Color(0.18, 0.45, 0.88)  # Aashutosh's blue cycle
	]
	for i in range(3):
		var bz = -1.6 + float(i) * 1.6
		var bike = _build_parked_bicycle(bike_cols[i])
		bike.position = Vector3(0.0, 0.0, bz)
		bike.rotation_degrees = Vector3(0.0, 82.0, 0.0)
		shed.add_child(bike)

	solid_boxes.append(Rect2(-8.6, 28.2, 4.8, 6.6))

func _build_indian_house(pos: Vector3, wall_col: Color, face_right: bool) -> void:
	var h = Node3D.new()
	h.position = pos
	add_child(h)

	var face_dir: float = 1.0 if face_right else -1.0
	var body = CSGBox3D.new()
	body.size = Vector3(6.4, 5.8, 7.6)
	body.position = Vector3(0.0, 2.9, 0.0)
	body.material = _create_noise_pbr_mat(wall_col, 0.09, 1.8, 0.85)
	h.add_child(body)

	# Roof parapet + black Sintex water tank
	var parapet = CSGBox3D.new()
	parapet.size = Vector3(6.6, 0.55, 7.8)
	parapet.position = Vector3(0.0, 6.05, 0.0)
	parapet.material = _create_mat(wall_col.darkened(0.22), 0.85)
	h.add_child(parapet)

	var tank = CSGCylinder3D.new()
	tank.radius = 0.55
	tank.height = 1.15
	tank.position = Vector3(-face_dir * 1.2, 6.75, -1.2)
	tank.material = _create_mat(Color(0.08, 0.08, 0.10), 0.5)
	h.add_child(tank)

	# Balcony & warm windows
	var balc = CSGBox3D.new()
	balc.size = Vector3(1.1, 0.16, 4.2)
	balc.position = Vector3(face_dir * 3.6, 3.2, 0.0)
	balc.material = _create_mat(Color(0.32, 0.32, 0.35), 0.7)
	h.add_child(balc)

	var mat_win = _create_mat(Color(1.0, 0.85, 0.45), 0.2, 0.0, Color(1.0, 0.80, 0.40), 1.4)
	for wy in [1.8, 4.3]:
		var w = CSGBox3D.new()
		w.size = Vector3(0.08, 1.1, 1.5)
		w.position = Vector3(face_dir * 3.22, wy, 1.2)
		w.material = mat_win
		h.add_child(w)

func _build_parked_bicycle(frame_col: Color) -> Node3D:
	var b = Node3D.new()
	var mat_f = _create_mat(frame_col, 0.35, 0.7)
	var mat_tire = _create_mat(Color(0.08, 0.08, 0.09), 0.85)
	var mat_metal = _create_mat(Color(0.75, 0.78, 0.82), 0.25, 0.85)

	for wz in [-0.46, 0.46]:
		var wheel = CSGCylinder3D.new()
		wheel.radius = 0.30
		wheel.height = 0.06
		wheel.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		wheel.position = Vector3(0.0, 0.30, wz)
		wheel.material = mat_tire
		b.add_child(wheel)

	var frame = CSGBox3D.new()
	frame.size = Vector3(0.05, 0.06, 0.92)
	frame.position = Vector3(0.0, 0.58, 0.0)
	frame.material = mat_f
	b.add_child(frame)

	var stem = CSGCylinder3D.new()
	stem.radius = 0.025
	stem.height = 0.45
	stem.position = Vector3(0.0, 0.65, -0.35)
	stem.material = mat_metal
	b.add_child(stem)

	var handle = CSGCylinder3D.new()
	handle.radius = 0.022
	handle.height = 0.52
	handle.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	handle.position = Vector3(0.0, 0.88, -0.35)
	handle.material = mat_metal
	b.add_child(handle)

	var seat = CSGBox3D.new()
	seat.size = Vector3(0.16, 0.06, 0.24)
	seat.position = Vector3(0.0, 0.72, 0.25)
	seat.material = mat_tire
	b.add_child(seat)
	return b

func _build_long_town_route() -> void:
	var mat_shutter = _create_mat(Color(0.32, 0.36, 0.42), 0.45, 0.7)
	var mat_pole = _create_mat(Color(0.18, 0.18, 0.22), 0.5, 0.7)
	var mat_bulb = _create_mat(Color(1.0, 0.90, 0.60), 0.1, 0.0, Color(1.0, 0.85, 0.45), 4.0)

	# Segment 1: Eastbound Bazaar & Residential Houses (X = 18..70, along Z = 21.0 and Z = 41.0)
	var east_shops = [
		{"x": 20.0, "z": 21.2, "col": Color(0.84, 0.68, 0.48), "sign": "☕ शर्मा चाय & नाश्ता", "aw": Color(0.75, 0.22, 0.16)},
		{"x": 22.0, "z": 40.8, "col": Color(0.64, 0.78, 0.72), "sign": "📚 वर्मा बुक डिपो", "aw": Color(0.16, 0.42, 0.68)},
		{"x": 36.0, "z": 21.2, "col": Color(0.88, 0.76, 0.68), "sign": "🛒 गुप्ता किराना स्टोर", "aw": Color(0.22, 0.58, 0.30)},
		{"x": 38.0, "z": 40.8, "col": Color(0.78, 0.64, 0.78), "sign": "💊 बालाजी मेडिकल", "aw": Color(0.72, 0.28, 0.22)},
		{"x": 52.0, "z": 21.2, "col": Color(0.74, 0.82, 0.88), "sign": "📱 श्रीजी मोबाइल", "aw": Color(0.20, 0.45, 0.72)},
		{"x": 54.0, "z": 40.8, "col": Color(0.90, 0.78, 0.56), "sign": "🍲 आनंद भोजनालय", "aw": Color(0.80, 0.42, 0.14)}
	]

	for s in east_shops:
		var sx: float = s["x"]
		var sz: float = s["z"]
		var face_z: float = 1.0 if sz < 31.0 else -1.0

		var bldg = CSGBox3D.new()
		bldg.size = Vector3(8.5, 5.4, 6.2)
		bldg.position = Vector3(sx, 2.7, sz)
		bldg.material = _create_noise_pbr_mat(s["col"], 0.09, 1.8, 0.85)
		add_child(bldg)

		var shutter = CSGBox3D.new()
		shutter.size = Vector3(4.0, 2.4, 0.12)
		shutter.position = Vector3(sx, 1.2, sz + face_z * 3.12)
		shutter.material = mat_shutter
		add_child(shutter)

		var awning = CSGBox3D.new()
		awning.size = Vector3(4.6, 0.12, 1.5)
		awning.position = Vector3(sx, 2.75, sz + face_z * 3.75)
		awning.rotation_degrees = Vector3(15.0 * face_z, 0.0, 0.0)
		awning.material = _create_mat(s["aw"], 0.75)
		add_child(awning)

		var lbl = Label3D.new()
		lbl.text = s["sign"]
		lbl.font_size = 22
		lbl.modulate = Color(1.0, 0.94, 0.65)
		lbl.outline_size = 5
		lbl.position = Vector3(sx, 3.45, sz + face_z * 3.20)
		lbl.rotation_degrees = Vector3(0.0, 0.0 if face_z > 0.0 else 180.0, 0.0)
		add_child(lbl)

	# Streetlamps along Eastbound Road
	for lx in [22.0, 42.0, 62.0, 78.0]:
		var pole = CSGCylinder3D.new()
		pole.radius = 0.07
		pole.height = 4.8
		pole.position = Vector3(lx, 2.4, 25.4)
		pole.material = mat_pole
		add_child(pole)

		var lamp = CSGSphere3D.new()
		lamp.radius = 0.18
		lamp.position = Vector3(lx, 4.75, 25.9)
		lamp.material = mat_bulb
		add_child(lamp)

		var omni = OmniLight3D.new()
		omni.light_color = Color(1.0, 0.82, 0.50)
		omni.light_energy = 2.0
		omni.omni_range = 15.0
		omni.position = lamp.position
		add_child(omni)

	# Chowk Directional Signboard at X = 83.0, Z = 31.0 (Turn Left / North!)
	var chowk_pole = CSGCylinder3D.new()
	chowk_pole.radius = 0.08
	chowk_pole.height = 4.2
	chowk_pole.position = Vector3(84.2, 2.1, 31.0)
	chowk_pole.material = mat_pole
	add_child(chowk_pole)

	var chowk_board = CSGBox3D.new()
	chowk_board.size = Vector3(0.16, 1.1, 4.4)
	chowk_board.position = Vector3(84.0, 3.6, 31.0)
	chowk_board.material = _create_mat(Color(0.08, 0.32, 0.20), 0.5)
	add_child(chowk_board)

	var chowk_lbl = Label3D.new()
	chowk_lbl.text = "⬅ बाएँ मुड़ें: पानसेमल बस स्टैंड (55M)"
	chowk_lbl.font_size = 24
	chowk_lbl.modulate = Color(1.0, 0.92, 0.30)
	chowk_lbl.outline_size = 5
	chowk_lbl.position = Vector3(83.85, 3.6, 31.0)
	chowk_lbl.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	add_child(chowk_lbl)

	# Segment 2: Northbound Highway Shops & Houses (X = 68 & 88, Z = 16 down to -18)
	var north_shops = [
		{"x": 68.0, "z": 14.0, "col": Color(0.80, 0.72, 0.62), "sign": "🔧 राजू ऑटो रिपेयर", "aw": Color(0.24, 0.42, 0.65)},
		{"x": 88.2, "z": 10.0, "col": Color(0.86, 0.74, 0.58), "sign": "🥤 बालाजी जूस सेंटर", "aw": Color(0.82, 0.32, 0.16)},
		{"x": 68.0, "z": -2.0, "col": Color(0.72, 0.80, 0.74), "sign": "🏨 अपना ढाबा & स्नैक्स", "aw": Color(0.22, 0.55, 0.28)},
		{"x": 88.2, "z": -8.0, "col": Color(0.82, 0.68, 0.74), "sign": "🧳 यात्री विश्राम गृह", "aw": Color(0.58, 0.25, 0.42)}
	]

	for s in north_shops:
		var sx: float = s["x"]
		var sz: float = s["z"]
		var face_x: float = 1.0 if sx < CHOWK_X else -1.0

		var bldg = CSGBox3D.new()
		bldg.size = Vector3(6.2, 5.4, 8.6)
		bldg.position = Vector3(sx, 2.7, sz)
		bldg.material = _create_noise_pbr_mat(s["col"], 0.09, 1.8, 0.85)
		add_child(bldg)

		var shutter = CSGBox3D.new()
		shutter.size = Vector3(0.12, 2.4, 4.0)
		shutter.position = Vector3(sx + face_x * 3.12, 1.2, sz)
		shutter.material = mat_shutter
		add_child(shutter)

		var awning = CSGBox3D.new()
		awning.size = Vector3(1.5, 0.12, 4.6)
		awning.position = Vector3(sx + face_x * 3.75, 2.75, sz)
		awning.rotation_degrees = Vector3(0.0, 0.0, -15.0 * face_x)
		awning.material = _create_mat(s["aw"], 0.75)
		add_child(awning)

		var lbl = Label3D.new()
		lbl.text = s["sign"]
		lbl.font_size = 22
		lbl.modulate = Color(1.0, 0.94, 0.65)
		lbl.outline_size = 5
		lbl.position = Vector3(sx + face_x * 3.20, 3.45, sz)
		lbl.rotation_degrees = Vector3(0.0, 90.0 if face_x > 0.0 else -90.0, 0.0)
		add_child(lbl)

	# Streetlamps along Northbound Highway
	for lz in [16.0, 0.0, -16.0]:
		var pole = CSGCylinder3D.new()
		pole.radius = 0.07
		pole.height = 4.8
		pole.position = Vector3(72.2, 2.4, lz)
		pole.material = mat_pole
		add_child(pole)

		var lamp = CSGSphere3D.new()
		lamp.radius = 0.18
		lamp.position = Vector3(72.7, 4.75, lz)
		lamp.material = mat_bulb
		add_child(lamp)

		var omni = OmniLight3D.new()
		omni.light_color = Color(1.0, 0.82, 0.50)
		omni.light_energy = 2.0
		omni.omni_range = 15.0
		omni.position = lamp.position
		add_child(omni)

func _build_bus_stand_terminal(mat_cream: StandardMaterial3D, mat_iron: StandardMaterial3D, mat_tin: StandardMaterial3D) -> void:
	# 1. Illuminated Bus Stand Entrance Archway at (X = 78.0, Z = -26.5)
	for px in [CHOWK_X - 6.8, CHOWK_X + 6.8]:
		var p = CSGBox3D.new()
		p.size = Vector3(0.8, 4.8, 0.8)
		p.position = Vector3(px, 2.4, -26.5)
		p.material = mat_iron
		add_child(p)

	var arch_top = CSGBox3D.new()
	arch_top.size = Vector3(14.6, 1.1, 0.7)
	arch_top.position = Vector3(CHOWK_X, 4.9, -26.5)
	arch_top.material = _create_mat(Color(0.10, 0.22, 0.42), 0.5)
	add_child(arch_top)

	var arch_lbl = Label3D.new()
	arch_lbl.text = "🚌 पानसेमल मुख्य बस स्टैंड (PANSEMAL BUS STAND)"
	arch_lbl.font_size = 32
	arch_lbl.modulate = Color(1.0, 0.90, 0.28)
	arch_lbl.outline_size = 6
	arch_lbl.position = Vector3(CHOWK_X, 4.9, -26.10)
	add_child(arch_lbl)

	stand_beacon = _create_beacon(Color(0.3, 0.9, 1.0, 0.22))
	stand_beacon.position = Vector3(CHOWK_X, 3.0, -28.5)
	add_child(stand_beacon)

	# 2. Passenger Terminal Canopy & Ticket Counter (Z = -54.0)
	var canopy = CSGBox3D.new()
	canopy.size = Vector3(34.0, 0.22, 6.8)
	canopy.position = Vector3(CHOWK_X, 3.8, -53.5)
	canopy.material = mat_tin
	add_child(canopy)

	for cx in [CHOWK_X - 15.0, CHOWK_X - 5.0, CHOWK_X + 5.0, CHOWK_X + 15.0]:
		var col = CSGCylinder3D.new()
		col.radius = 0.14
		col.height = 3.8
		col.position = Vector3(cx, 1.9, -51.0)
		col.material = mat_iron
		add_child(col)

	var counter = CSGBox3D.new()
	counter.size = Vector3(7.2, 3.4, 2.8)
	counter.position = Vector3(CHOWK_X - 9.5, 1.7, -54.5)
	counter.material = mat_cream
	add_child(counter)

	var counter_lbl = Label3D.new()
	counter_lbl.text = "🎫 टिकट घर (TICKET COUNTER)"
	counter_lbl.font_size = 24
	counter_lbl.modulate = Color(1.0, 0.85, 0.25)
	counter_lbl.position = Vector3(CHOWK_X - 9.5, 2.9, -53.0)
	add_child(counter_lbl)

	# Warm Bus Stand Floodlights
	for fx in [CHOWK_X - 11.0, CHOWK_X, CHOWK_X + 11.0]:
		var fl = OmniLight3D.new()
		fl.light_color = Color(1.0, 0.88, 0.65)
		fl.light_energy = 2.6
		fl.omni_range = 18.0
		fl.position = Vector3(fx, 4.4, -39.0)
		add_child(fl)

	# 3. THREE PARKED 3D BUSES IN BAYS!
	_build_3d_bus(
		"indore",
		Vector3(66.5, 0.0, -40.5),
		Color(0.92, 0.45, 0.12),
		Color(0.96, 0.94, 0.86),
		"🚌 इंदौर एक्सप्रेस (INDORE)"
	)
	_build_3d_bus(
		"ujjain",
		Vector3(75.5, 0.0, -44.0),
		Color(0.14, 0.36, 0.72),
		Color(0.92, 0.95, 0.98),
		"🚌 उज्जैन महाकाल (UJJAIN)"
	)
	_build_3d_bus(
		"bhangarh",
		Vector3(86.0, 0.0, -41.5),
		Color(0.76, 0.14, 0.14),
		Color(0.98, 0.88, 0.62),
		"🚌 भानगढ़ / अलवर एक्सप्रेस"
	)

	bus_beacon = _create_beacon(Color(1.0, 0.85, 0.2, 0.22))
	bus_beacon.position = Vector3(82.8, 3.0, -41.5)
	bus_beacon.visible = false
	add_child(bus_beacon)

	_build_smart_cash_locker()

func _build_3d_bus(bus_id: String, pos: Vector3, body_col: Color, stripe_col: Color, board_text: String) -> void:
	var bus = Node3D.new()
	bus.name = "Bus_" + bus_id
	bus.position = pos
	add_child(bus)

	var mat_body = _create_mat(body_col, 0.38, 0.18)
	var mat_stripe = _create_mat(stripe_col, 0.45)
	var mat_glass = _create_mat(Color(0.10, 0.16, 0.24), 0.15, 0.3)
	var mat_tire = _create_mat(Color(0.08, 0.08, 0.09), 0.85)
	var mat_hl = _create_mat(Color(1.0, 0.95, 0.75), 0.1, 0.0, Color(1.0, 0.92, 0.65), 4.0)
	var mat_metal = _create_mat(Color(0.25, 0.27, 0.30), 0.4, 0.7)

	var hull = CSGBox3D.new()
	hull.size = Vector3(2.6, 2.55, 8.4)
	hull.position = Vector3(0.0, 1.72, 0.0)
	hull.material = mat_body
	bus.add_child(hull)

	var band = CSGBox3D.new()
	band.size = Vector3(2.66, 0.65, 8.44)
	band.position = Vector3(0.0, 1.45, 0.0)
	band.material = mat_stripe
	bus.add_child(band)

	var wind = CSGBox3D.new()
	wind.size = Vector3(2.25, 1.05, 0.08)
	wind.position = Vector3(0.0, 2.18, 4.21)
	wind.material = mat_glass
	bus.add_child(wind)

	for wx in [-1.32, 1.32]:
		var side_win = CSGBox3D.new()
		side_win.size = Vector3(0.06, 0.82, 6.4)
		side_win.position = Vector3(wx, 2.18, -0.3)
		side_win.material = mat_glass
		bus.add_child(side_win)

	var rack = CSGBox3D.new()
	rack.size = Vector3(2.2, 0.14, 6.8)
	rack.position = Vector3(0.0, 3.06, -0.2)
	rack.material = mat_metal
	bus.add_child(rack)

	for tx in [-1.18, 1.18]:
		for tz in [-2.6, 2.6]:
			var wheel = CSGCylinder3D.new()
			wheel.radius = 0.46
			wheel.height = 0.28
			wheel.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			wheel.position = Vector3(tx, 0.46, tz)
			wheel.material = mat_tire
			bus.add_child(wheel)

	for hx in [-0.88, 0.88]:
		var hl = CSGSphere3D.new()
		hl.radius = 0.15
		hl.position = Vector3(hx, 0.92, 4.22)
		hl.material = mat_hl
		bus.add_child(hl)

	var front_board = CSGBox3D.new()
	front_board.size = Vector3(1.9, 0.36, 0.08)
	front_board.position = Vector3(0.0, 2.86, 4.22)
	front_board.material = _create_mat(Color(0.05, 0.06, 0.08))
	bus.add_child(front_board)

	var front_lbl = Label3D.new()
	front_lbl.text = board_text
	front_lbl.font_size = 20
	front_lbl.modulate = Color(1.0, 0.88, 0.25) if bus_id == "bhangarh" else Color(0.95, 0.95, 0.95)
	front_lbl.position = Vector3(0.0, 2.86, 4.28)
	bus.add_child(front_lbl)

	var side_lbl = Label3D.new()
	side_lbl.text = board_text
	side_lbl.font_size = 22
	side_lbl.modulate = Color(1.0, 0.88, 0.25) if bus_id == "bhangarh" else Color(0.95, 0.95, 0.95)
	side_lbl.position = Vector3(-1.38, 2.82, 1.0)
	side_lbl.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	bus.add_child(side_lbl)

	solid_boxes.append(Rect2(pos.x - 1.45, pos.z - 4.35, 2.9, 8.7))
	bus_targets.append({
		"id": bus_id,
		"pos": pos + Vector3(-2.1, 0.0, 2.2),
		"bus_center": pos,
		"board": board_text
	})

func _build_smart_cash_locker() -> void:
	var kiosk = Node3D.new()
	kiosk.name = "SmartCashLocker"
	kiosk.position = locker_pos
	add_child(kiosk)

	var body = CSGBox3D.new()
	body.size = Vector3(1.15, 2.15, 0.85)
	body.position = Vector3(0.0, 1.07, 0.0)
	body.material = _create_mat(Color(0.09, 0.13, 0.22), 0.32, 0.7)
	kiosk.add_child(body)

	var screen = CSGBox3D.new()
	screen.size = Vector3(0.78, 0.58, 0.06)
	screen.position = Vector3(0.0, 1.45, 0.44)
	screen.material = _create_mat(Color(0.10, 0.90, 0.62), 0.1, 0.0, Color(0.15, 0.98, 0.60), 2.8)
	kiosk.add_child(screen)

	var lbl = Label3D.new()
	lbl.text = "🔐 SMART CASH LOCKER\n💰 ₹3,000 EMERGENCY"
	lbl.font_size = 18
	lbl.modulate = Color(0.45, 1.0, 0.65)
	lbl.outline_size = 4
	lbl.position = Vector3(0.0, 2.48, 0.2)
	kiosk.add_child(lbl)

	var glow = OmniLight3D.new()
	glow.light_color = Color(0.25, 1.0, 0.55)
	glow.light_energy = 2.0
	glow.omni_range = 7.0
	glow.position = Vector3(0.0, 1.6, 0.8)
	kiosk.add_child(glow)

	locker_beacon = _create_beacon(Color(0.25, 1.0, 0.55, 0.26))
	locker_beacon.position = locker_pos + Vector3(0.0, 2.8, 0.9)
	locker_beacon.visible = false
	add_child(locker_beacon)

	solid_boxes.append(Rect2(locker_pos.x - 0.68, locker_pos.z - 0.55, 1.36, 1.1))

func _create_beacon(col: Color) -> CSGCylinder3D:
	var b = CSGCylinder3D.new()
	b.radius = 0.45
	b.height = 6.0
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = Color(col.r, col.g, col.b)
	mat.emission_energy_multiplier = 2.0
	b.material = mat
	return b

# ==============================================================
# 4. CHARACTER MODELS (MATCHING REAL-PHOTO OUTFITS + BACKPACKS)
# ==============================================================
func _build_characters() -> void:
	player_root = Node3D.new()
	player_root.name = "PlayerRoot"
	player_root.position = player_pos
	player_root.rotation.y = player_yaw
	add_child(player_root)

	cam_pivot = Node3D.new()
	cam_pivot.name = "CameraPivot"
	cam_pivot.position = Vector3(0.0, 1.58, 0.0)
	player_root.add_child(cam_pivot)

	cam = Camera3D.new()
	cam.current = true
	cam.position = Vector3(0.35, 0.22, 2.8)
	cam_pivot.add_child(cam)

	player_visual = _build_friend_model("player")
	player_visual.rotation.y = PI
	player_root.add_child(player_visual)

	sahil_node = _build_friend_model("sahil")
	sahil_node.position = Vector3(-0.6, 0.0, 30.0)
	sahil_node.rotation.y = PI * 0.5
	add_child(sahil_node)

	aashu_node = _build_friend_model("aashu")
	aashu_node.position = Vector3(-0.6, 0.0, 33.0)
	aashu_node.rotation.y = PI * 0.5
	add_child(aashu_node)

func _build_friend_model(who: String) -> Node3D:
	var root = Node3D.new()
	root.name = "Model_" + who

	var mat_skin = _create_mat(Color(0.84, 0.66, 0.52), 0.72)
	var mat_dark = _create_mat(Color(0.10, 0.10, 0.12), 0.85)
	var mat_shoe = _create_mat(Color(0.14, 0.14, 0.16), 0.75)

	var mat_shirt: StandardMaterial3D
	var mat_pants: StandardMaterial3D
	var mat_hair: StandardMaterial3D
	var bag_col: Color

	if who == "sahil":
		mat_shirt = StandardMaterial3D.new()
		mat_shirt.albedo_color = Color(0.96, 0.96, 0.96)
		if tex_sahil_shirt:
			mat_shirt.albedo_texture = tex_sahil_shirt
			mat_shirt.uv1_scale = Vector3(2.5, 2.5, 2.5)
		mat_shirt.roughness = 0.65
		mat_pants = _create_mat(Color(0.40, 0.44, 0.48), 0.82)
		mat_hair = _create_mat(Color(0.10, 0.09, 0.08), 0.85)
		bag_col = Color(0.45, 0.16, 0.16)
	elif who == "aashu":
		mat_shirt = _create_mat(Color(0.46, 0.36, 0.24), 0.70)
		mat_pants = _create_mat(Color(0.18, 0.24, 0.35), 0.82)
		mat_hair = _create_mat(Color(0.14, 0.11, 0.09), 0.85)
		bag_col = Color(0.16, 0.38, 0.25)
	else:
		mat_shirt = _create_mat(Color(0.16, 0.42, 0.48), 0.70)
		mat_pants = _create_mat(Color(0.15, 0.16, 0.20), 0.82)
		mat_hair = _create_mat(Color(0.10, 0.09, 0.08), 0.85)
		bag_col = Color(0.15, 0.28, 0.58)

	var body = Node3D.new()
	body.name = "Body"
	root.add_child(body)

	var head = CSGBox3D.new()
	head.size = Vector3(0.28, 0.30, 0.28)
	head.position = Vector3(0.0, 1.56, 0.0)
	head.material = mat_skin
	body.add_child(head)

	for ex in [-0.062, 0.062]:
		var eye = CSGBox3D.new()
		eye.size = Vector3(0.042, 0.032, 0.015)
		eye.position = Vector3(ex, 0.02, 0.142)
		eye.material = mat_dark
		head.add_child(eye)

		var brow = CSGBox3D.new()
		brow.size = Vector3(0.06, 0.016, 0.015)
		brow.position = Vector3(ex, 0.052, 0.143)
		brow.material = mat_dark
		head.add_child(brow)

	var nose = CSGBox3D.new()
	nose.size = Vector3(0.03, 0.05, 0.025)
	nose.position = Vector3(0.0, -0.01, 0.148)
	nose.material = mat_skin
	head.add_child(nose)

	var mouth = CSGBox3D.new()
	mouth.size = Vector3(0.07, 0.015, 0.015)
	mouth.position = Vector3(0.0, -0.062, 0.142)
	mouth.material = _create_mat(Color(0.65, 0.38, 0.38))
	head.add_child(mouth)

	var hair = CSGBox3D.new()
	hair.size = Vector3(0.31, 0.12, 0.31)
	hair.position = Vector3(0.0, 1.72, 0.0)
	hair.material = mat_hair
	body.add_child(hair)

	if who == "aashu":
		var hair_sweep = CSGBox3D.new()
		hair_sweep.size = Vector3(0.34, 0.11, 0.33)
		hair_sweep.position = Vector3(0.04, 0.05, 0.02)
		hair_sweep.rotation_degrees = Vector3(0.0, 0.0, -10.0)
		hair_sweep.material = mat_hair
		hair.add_child(hair_sweep)

	var torso = CSGBox3D.new()
	torso.size = Vector3(0.46, 0.60, 0.26)
	torso.position = Vector3(0.0, 1.12, 0.0)
	torso.material = mat_shirt
	body.add_child(torso)

	if who == "aashu":
		var undershirt = CSGBox3D.new()
		undershirt.size = Vector3(0.14, 0.18, 0.015)
		undershirt.position = Vector3(0.0, 0.20, 0.132)
		undershirt.material = _create_mat(Color(0.95, 0.95, 0.95))
		torso.add_child(undershirt)

	var backpack = CSGBox3D.new()
	backpack.name = "Backpack"
	backpack.size = Vector3(0.38, 0.48, 0.22)
	backpack.position = Vector3(0.0, 1.14, -0.22)
	backpack.material = _create_mat(bag_col, 0.78)
	body.add_child(backpack)

	var arm_l_pivot = Node3D.new()
	arm_l_pivot.name = "ArmL_Pivot"
	arm_l_pivot.position = Vector3(-0.30, 1.36, 0.0)
	body.add_child(arm_l_pivot)
	var arm_l = CSGBox3D.new()
	arm_l.size = Vector3(0.13, 0.54, 0.13)
	arm_l.position = Vector3(0.0, -0.27, 0.0)
	arm_l.material = mat_shirt
	arm_l_pivot.add_child(arm_l)

	var arm_r_pivot = Node3D.new()
	arm_r_pivot.name = "ArmR_Pivot"
	arm_r_pivot.position = Vector3(0.30, 1.36, 0.0)
	body.add_child(arm_r_pivot)
	var arm_r = CSGBox3D.new()
	arm_r.size = Vector3(0.13, 0.54, 0.13)
	arm_r.position = Vector3(0.0, -0.27, 0.0)
	arm_r.material = mat_shirt
	arm_r_pivot.add_child(arm_r)

	if who == "sahil":
		var kalawa = CSGBox3D.new()
		kalawa.size = Vector3(0.145, 0.032, 0.145)
		kalawa.position = Vector3(0.0, -0.45, 0.0)
		kalawa.material = _create_mat(Color(0.95, 0.45, 0.08), 0.6)
		arm_r_pivot.add_child(kalawa)

		var kara = CSGBox3D.new()
		kara.size = Vector3(0.15, 0.022, 0.15)
		kara.position = Vector3(0.0, -0.49, 0.0)
		kara.material = _create_mat(Color(0.85, 0.88, 0.92), 0.25, 0.85)
		arm_r_pivot.add_child(kara)

	var leg_l_pivot = Node3D.new()
	leg_l_pivot.name = "LegL_Pivot"
	leg_l_pivot.position = Vector3(-0.13, 0.82, 0.0)
	body.add_child(leg_l_pivot)
	var leg_l = CSGBox3D.new()
	leg_l.size = Vector3(0.16, 0.72, 0.18)
	leg_l.position = Vector3(0.0, -0.36, 0.0)
	leg_l.material = mat_pants
	leg_l_pivot.add_child(leg_l)
	var shoe_l = CSGBox3D.new()
	shoe_l.size = Vector3(0.18, 0.11, 0.26)
	shoe_l.position = Vector3(0.0, -0.74, 0.04)
	shoe_l.material = mat_shoe
	leg_l_pivot.add_child(shoe_l)

	var leg_r_pivot = Node3D.new()
	leg_r_pivot.name = "LegR_Pivot"
	leg_r_pivot.position = Vector3(0.13, 0.82, 0.0)
	body.add_child(leg_r_pivot)
	var leg_r = CSGBox3D.new()
	leg_r.size = Vector3(0.16, 0.72, 0.18)
	leg_r.position = Vector3(0.0, -0.36, 0.0)
	leg_r.material = mat_pants
	leg_r_pivot.add_child(leg_r)
	var shoe_r = CSGBox3D.new()
	shoe_r.size = Vector3(0.18, 0.11, 0.26)
	shoe_r.position = Vector3(0.0, -0.74, 0.04)
	shoe_r.material = mat_shoe
	leg_r_pivot.add_child(shoe_r)

	return root

func _animate_limbs(model: Node3D, t: float, moving: bool) -> void:
	if not model:
		return
	var body = model.get_node_or_null("Body")
	var l_leg = model.get_node_or_null("Body/LegL_Pivot")
	var r_leg = model.get_node_or_null("Body/LegR_Pivot")
	var l_arm = model.get_node_or_null("Body/ArmL_Pivot")
	var r_arm = model.get_node_or_null("Body/ArmR_Pivot")
	if moving:
		var ang = sin(t * 7.5) * 0.42
		if body: body.position.y = abs(sin(t * 7.5)) * 0.032
		if l_leg: l_leg.rotation.x = ang
		if r_leg: r_leg.rotation.x = -ang
		if l_arm: l_arm.rotation.x = -ang * 0.8
		if r_arm: r_arm.rotation.x = ang * 0.8
	else:
		if body: body.position.y = lerpf(body.position.y, 0.0, 0.2)
		if l_leg: l_leg.rotation.x = lerpf(l_leg.rotation.x, 0.0, 0.2)
		if r_leg: r_leg.rotation.x = lerpf(r_leg.rotation.x, 0.0, 0.2)
		if l_arm: l_arm.rotation.x = lerpf(l_arm.rotation.x, 0.0, 0.2)
		if r_arm: r_arm.rotation.x = lerpf(r_arm.rotation.x, 0.0, 0.2)

# ==============================================================
# 5. GAMEPLAY HUD & DIALOGUE UI
# ==============================================================
func _make_panel_style(bg: Color, border: Color, radius: int = 12, border_w: int = 2) -> StyleBoxFlat:
	var s = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_width_left = border_w
	s.border_width_top = border_w
	s.border_width_right = border_w
	s.border_width_bottom = border_w
	s.border_color = border
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_right = radius
	s.corner_radius_bottom_left = radius
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	return s

func _build_ui() -> void:
	ui_root = CanvasLayer.new()
	ui_root.name = "BusStandHUD"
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
		vig.modulate = Color(1.0, 1.0, 1.0, 0.55)
		ui_root.add_child(vig)

	mission_banner = PanelContainer.new()
	mission_banner.set_anchors_preset(Control.PRESET_TOP_LEFT)
	mission_banner.offset_left = 16
	mission_banner.offset_top = 10
	mission_banner.offset_right = 525
	mission_banner.offset_bottom = 64
	mission_banner.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.14, 0.88), Color(0.35, 0.75, 1.0, 0.85)))
	ui_root.add_child(mission_banner)

	var b_hbox = HBoxContainer.new()
	b_hbox.add_theme_constant_override("separation", 10)
	mission_banner.add_child(b_hbox)

	banner_label = Label.new()
	banner_label.text = "🚲 स्कूल साइकिल स्टैंड"
	banner_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner_label.add_theme_font_size_override("font_size", 14)
	banner_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.35))
	b_hbox.add_child(banner_label)

	dist_label = Label.new()
	dist_label.text = ""
	dist_label.add_theme_font_size_override("font_size", 14)
	dist_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.65))
	b_hbox.add_child(dist_label)

	var left_tools = HBoxContainer.new()
	left_tools.set_anchors_preset(Control.PRESET_TOP_LEFT)
	left_tools.offset_left = 16
	left_tools.offset_top = 70
	left_tools.offset_right = 340
	left_tools.offset_bottom = 106
	left_tools.add_theme_constant_override("separation", 8)
	ui_root.add_child(left_tools)

	view_btn = Button.new()
	view_btn.text = "📷 VIEW [V]"
	view_btn.focus_mode = Control.FOCUS_NONE
	view_btn.add_theme_font_size_override("font_size", 12)
	view_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.12, 0.16, 0.28, 0.9), Color(0.5, 0.75, 1.0, 0.8), 8))
	view_btn.pressed.connect(_toggle_camera_view)
	left_tools.add_child(view_btn)

	skip_walk_btn = Button.new()
	skip_walk_btn.text = "⏭️ SKIP TO BUS STAND"
	skip_walk_btn.focus_mode = Control.FOCUS_NONE
	skip_walk_btn.visible = false
	skip_walk_btn.add_theme_font_size_override("font_size", 12)
	skip_walk_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.18, 0.24, 0.14, 0.9), Color(0.6, 1.0, 0.45, 0.85), 8))
	skip_walk_btn.pressed.connect(_on_skip_walk_pressed)
	left_tools.add_child(skip_walk_btn)

	interact_btn = Button.new()
	interact_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	interact_btn.offset_left = -220
	interact_btn.offset_top = -175
	interact_btn.offset_right = 220
	interact_btn.offset_bottom = -120
	interact_btn.visible = false
	interact_btn.focus_mode = Control.FOCUS_NONE
	interact_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.10, 0.32, 0.20, 0.95), Color(0.35, 1.0, 0.60, 0.95), 14))
	interact_btn.add_theme_stylebox_override("hover", _make_panel_style(Color(0.15, 0.45, 0.28, 1.0), Color(0.65, 1.0, 0.75, 1.0), 14))
	interact_btn.pressed.connect(_trigger_interaction)
	ui_root.add_child(interact_btn)

	interact_label = Label.new()
	interact_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	interact_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interact_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	interact_label.add_theme_font_size_override("font_size", 16)
	interact_label.add_theme_color_override("font_color", Color(0.95, 1.0, 0.90))
	interact_btn.add_child(interact_label)

	toast_panel = PanelContainer.new()
	toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_panel.offset_left = -290
	toast_panel.offset_top = 74
	toast_panel.offset_right = 290
	toast_panel.offset_bottom = 122
	toast_panel.visible = false
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.18, 0.10, 0.08, 0.92), Color(1.0, 0.72, 0.25, 0.95), 12))
	ui_root.add_child(toast_panel)

	toast_label = Label.new()
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.add_theme_font_size_override("font_size", 15)
	toast_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.78))
	toast_panel.add_child(toast_label)

	subtitle_panel = PanelContainer.new()
	subtitle_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	subtitle_panel.offset_left = 48
	subtitle_panel.offset_top = -152
	subtitle_panel.offset_right = -48
	subtitle_panel.offset_bottom = -20
	subtitle_panel.visible = false
	subtitle_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.07, 0.12, 0.94), Color(1.0, 0.82, 0.30, 0.90), 14))
	subtitle_panel.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_advance_dialogue()
		elif ev is InputEventScreenTouch and ev.pressed:
			_advance_dialogue()
	)
	ui_root.add_child(subtitle_panel)

	var sub_hbox = HBoxContainer.new()
	sub_hbox.add_theme_constant_override("separation", 16)
	subtitle_panel.add_child(sub_hbox)

	avatar_rect = TextureRect.new()
	avatar_rect.custom_minimum_size = Vector2(88, 88)
	avatar_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sub_hbox.add_child(avatar_rect)

	var sub_vbox = VBoxContainer.new()
	sub_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_vbox.add_theme_constant_override("separation", 4)
	sub_hbox.add_child(sub_vbox)

	speaker_label = Label.new()
	speaker_label.add_theme_font_size_override("font_size", 16)
	sub_vbox.add_child(speaker_label)

	dialogue_label = Label.new()
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.add_theme_font_size_override("font_size", 18)
	dialogue_label.add_theme_color_override("font_color", Color(0.95, 0.96, 0.98))
	sub_vbox.add_child(dialogue_label)

	advance_tip = Label.new()
	advance_tip.text = "▶ [TAP / CLICK / SPACE TO CONTINUE]"
	advance_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	advance_tip.add_theme_font_size_override("font_size", 12)
	advance_tip.add_theme_color_override("font_color", Color(0.70, 0.80, 0.92))
	sub_vbox.add_child(advance_tip)

	end_card = PanelContainer.new()
	end_card.set_anchors_preset(Control.PRESET_CENTER)
	end_card.offset_left = -310
	end_card.offset_top = -155
	end_card.offset_right = 310
	end_card.offset_bottom = 155
	end_card.visible = false
	end_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.08, 0.14, 0.96), Color(0.35, 1.0, 0.55, 0.95), 16))
	ui_root.add_child(end_card)

	var ec_vbox = VBoxContainer.new()
	ec_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	ec_vbox.add_theme_constant_override("separation", 14)
	end_card.add_child(ec_vbox)

	var ec_title = Label.new()
	ec_title.text = "🚌 BHANGARH EXPRESS READY — ₹3,000 COLLECTED!"
	ec_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ec_title.add_theme_font_size_override("font_size", 20)
	ec_title.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55))
	ec_vbox.add_child(ec_title)

	var ec_desc = Label.new()
	ec_desc.text = "स्कूल साइड गेट से निकलकर तीनों दोस्त पानसेमल बस स्टैंड पहुँचे!\nभानगढ़ एक्सप्रेस बस भी मिल गई और स्मार्ट लॉकर पज़ल से पूरे ₹3,000 भी मिल गए।\nअब भानगढ़ का रोमांचक सफ़र शुरू होने जा रहा है!"
	ec_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ec_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ec_desc.add_theme_font_size_override("font_size", 15)
	ec_vbox.add_child(ec_desc)

	var ec_btns = HBoxContainer.new()
	ec_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	ec_btns.add_theme_constant_override("separation", 16)
	ec_vbox.add_child(ec_btns)

	replay_btn = Button.new()
	replay_btn.text = "🔄 REPLAY SCENE"
	replay_btn.custom_minimum_size = Vector2(200, 48)
	replay_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.16, 0.20, 0.30, 1.0), Color(0.55, 0.75, 1.0), 10))
	replay_btn.pressed.connect(func(): get_tree().reload_current_scene())
	ec_btns.add_child(replay_btn)

	next_btn = Button.new()
	next_btn.text = "🏰 TO BE CONTINUED (CHAPTER 1)"
	next_btn.custom_minimum_size = Vector2(280, 48)
	next_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.12, 0.38, 0.22, 1.0), Color(0.35, 1.0, 0.55), 10))
	next_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/classroom.tscn"))
	ec_btns.add_child(next_btn)

# ==============================================================
# 6. CYBER-VAULT THEME — 3-STAGE BRAIN PUZZLE MINI-GAME
# ==============================================================
func _build_puzzle_modal() -> void:
	puzzle_overlay = ColorRect.new()
	puzzle_overlay.name = "PuzzleOverlay"
	puzzle_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	puzzle_overlay.color = Color(0.01, 0.02, 0.05, 0.90)
	puzzle_overlay.visible = false
	puzzle_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_root.add_child(puzzle_overlay)

	# Outer Metallic Vault Bezel
	puzzle_panel = PanelContainer.new()
	puzzle_panel.set_anchors_preset(Control.PRESET_CENTER)
	puzzle_panel.offset_left = -450
	puzzle_panel.offset_top = -312
	puzzle_panel.offset_right = 450
	puzzle_panel.offset_bottom = 312
	var vault_style = _make_panel_style(Color(0.04, 0.06, 0.11, 0.99), Color(0.25, 0.85, 1.0, 0.95), 22, 3)
	vault_style.shadow_size = 24
	vault_style.shadow_color = Color(0.10, 0.55, 0.95, 0.35)
	vault_style.content_margin_left = 20
	vault_style.content_margin_right = 20
	vault_style.content_margin_top = 14
	vault_style.content_margin_bottom = 14
	puzzle_panel.add_theme_stylebox_override("panel", vault_style)
	puzzle_overlay.add_child(puzzle_panel)

	var main_vbox = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 10)
	puzzle_panel.add_child(main_vbox)

	# Top Cyber-Vault Header Banner
	var hdr_panel = PanelContainer.new()
	hdr_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.11, 0.19, 1.0), Color(1.0, 0.80, 0.25, 0.85), 12, 2))
	main_vbox.add_child(hdr_panel)

	var hdr = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	hdr_panel.add_child(hdr)

	puzzle_stage_lbl = Label.new()
	puzzle_stage_lbl.text = "🔐 SMART CASH LOCKER"
	puzzle_stage_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	puzzle_stage_lbl.add_theme_font_size_override("font_size", 18)
	puzzle_stage_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.35))
	hdr.add_child(puzzle_stage_lbl)

	var cash_pill = PanelContainer.new()
	cash_pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.04, 0.22, 0.12, 1.0), Color(0.35, 1.0, 0.55, 0.95), 10, 2))
	hdr.add_child(cash_pill)

	puzzle_cash_lbl = Label.new()
	puzzle_cash_lbl.text = "💰 VAULT: ₹0 / ₹3,000"
	puzzle_cash_lbl.add_theme_font_size_override("font_size", 16)
	puzzle_cash_lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.60))
	cash_pill.add_child(puzzle_cash_lbl)

	# 3-Stage Visual Stepper Progress Bar
	var step_hb = HBoxContainer.new()
	step_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	step_hb.add_theme_constant_override("separation", 12)
	main_vbox.add_child(step_hb)

	puzzle_stepper_pills.clear()
	puzzle_stepper_lbls.clear()
	var step_names = ["1. 🔐 LOGIC CODE", "2. ⚡ POWER CIRCUIT", "3. 💵 ₹1,500 MATRIX"]
	for i in range(3):
		var sp = PanelContainer.new()
		sp.custom_minimum_size = Vector2(240, 34)
		sp.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.10, 0.16), Color(0.3, 0.4, 0.55), 10, 2))
		step_hb.add_child(sp)
		var sl = Label.new()
		sl.text = step_names[i]
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		sl.add_theme_font_size_override("font_size", 13)
		sp.add_child(sl)
		puzzle_stepper_pills.append(sp)
		puzzle_stepper_lbls.append(sl)

	# Inner Dark Canvas Box for Puzzle Gameplay
	var inner_frame = PanelContainer.new()
	inner_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner_frame.add_theme_stylebox_override("panel", _make_panel_style(Color(0.025, 0.04, 0.075, 0.96), Color(0.18, 0.34, 0.52, 0.8), 14, 2))
	main_vbox.add_child(inner_frame)

	puzzle_stage_container = Control.new()
	puzzle_stage_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	puzzle_stage_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inner_frame.add_child(puzzle_stage_container)

	puzzle_status_lbl = Label.new()
	puzzle_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	puzzle_status_lbl.add_theme_font_size_override("font_size", 15)
	puzzle_status_lbl.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	main_vbox.add_child(puzzle_status_lbl)

func _update_stepper_ui(active_stage: int) -> void:
	var base_names = ["1. 🔐 LOGIC CODE", "2. ⚡ POWER CIRCUIT", "3. 💵 ₹1,500 MATRIX"]
	for i in range(3):
		var step_num = i + 1
		var pill = puzzle_stepper_pills[i]
		var lbl = puzzle_stepper_lbls[i]
		if step_num < active_stage:
			lbl.text = "✓ " + base_names[i] + " (DONE)"
			lbl.add_theme_color_override("font_color", Color(0.45, 1.0, 0.60))
			pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.24, 0.14), Color(0.30, 0.95, 0.55), 10, 2))
		elif step_num == active_stage:
			lbl.text = "▶ " + base_names[i]
			lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.35))
			pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.16, 0.20, 0.34), Color(1.0, 0.85, 0.25), 10, 2))
		else:
			lbl.text = "🔒 " + base_names[i]
			lbl.add_theme_color_override("font_color", Color(0.55, 0.60, 0.70))
			pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.09, 0.14), Color(0.25, 0.30, 0.42), 10, 1))

func _open_puzzle_minigame() -> void:
	current_phase = Phase.PUZZLE_OPEN
	if CheckpointManager:
		CheckpointManager.set_controls_suppressed(true)
	if interact_btn: interact_btn.visible = false
	if subtitle_panel: subtitle_panel.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	puzzle_overlay.visible = true
	_load_puzzle_stage(1)

func _clear_puzzle_container() -> void:
	for ch in puzzle_stage_container.get_children():
		ch.queue_free()

func _load_puzzle_stage(stage: int) -> void:
	puzzle_transitioning = false
	puzzle_current_stage = stage
	_clear_puzzle_container()
	_update_stepper_ui(stage)

	if stage == 1:
		puzzle_stage_lbl.text = "🔐 LEVEL 1/3: CYBER-VAULT CODE CRACKER"
		puzzle_cash_lbl.text = "💰 VAULT: ₹0 / ₹3,000"
		puzzle_status_lbl.text = "नीचे दिए गए 5 लॉजिक सुराग पढ़कर सही 3-अंकों का पासकोड सेट करें!"
		puzzle_status_lbl.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
		_build_stage1_code_puzzle()
	elif stage == 2:
		puzzle_stage_lbl.text = "⚡ LEVEL 2/3: PCB POWER CIRCUIT ROUTER"
		puzzle_cash_lbl.text = "💰 VAULT: ₹1,000 / ₹3,000"
		puzzle_status_lbl.text = "सर्किट टाइल्स पर क्लिक करके घुमाएँ और ⚡ (Source) से 💰 (Core) तक करंट जोड़ें!"
		puzzle_status_lbl.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
		_build_stage2_circuit_puzzle()
	elif stage == 3:
		puzzle_stage_lbl.text = "💵 LEVEL 3/3: ₹1,500 RUPEE MAGIC VAULT"
		puzzle_cash_lbl.text = "💰 VAULT: ₹2,000 / ₹3,000"
		puzzle_status_lbl.text = "हर लाइन (Row & Column) का जोड़ ₹1,500 होना चाहिए! नीचे से नोट चुनकर खाली बॉक्स में रखें।"
		puzzle_status_lbl.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
		_build_stage3_magic_matrix()
	else:
		puzzle_stage_lbl.text = "🔓 PANSEMAL SMART VAULT — ALL LOCKS BYPASSED!"
		puzzle_cash_lbl.text = "💰 VAULT: ₹3,000 / ₹3,000"
		puzzle_status_lbl.text = ""
		_build_puzzle_victory()

# --- PUZZLE STAGE 1: 3-DIGIT LOGIC DEDUCTION (Solution: 0 - 4 - 2) ---
func _build_stage1_code_puzzle() -> void:
	code_digits = [0, 0, 0]
	code_attempts = 0
	code_digit_labels.clear()

	var root_box = HBoxContainer.new()
	root_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_box.add_theme_constant_override("separation", 20)
	puzzle_stage_container.add_child(root_box)

	# Left: Styled Clue Cards
	var clues_vb = VBoxContainer.new()
	clues_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clues_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	clues_vb.add_theme_constant_override("separation", 8)
	root_box.add_child(clues_vb)

	var clues_hdr = Label.new()
	clues_hdr.text = "🔍 DECRYPTION CLUES (सही 3-अंकों का कोड ढूंढें)"
	clues_hdr.add_theme_font_size_override("font_size", 15)
	clues_hdr.add_theme_color_override("font_color", Color(0.35, 0.92, 1.0))
	clues_vb.add_child(clues_hdr)

	var clue_items = [
		{"code": "6 - 8 - 2", "desc": "1 अंक सही और सही जगह पर", "col": Color(0.35, 1.0, 0.55), "bg": Color(0.06, 0.16, 0.11)},
		{"code": "6 - 1 - 4", "desc": "1 अंक सही, पर गलत जगह पर", "col": Color(1.0, 0.85, 0.30), "bg": Color(0.16, 0.13, 0.06)},
		{"code": "2 - 0 - 6", "desc": "2 अंक सही, पर गलत जगह पर", "col": Color(1.0, 0.85, 0.30), "bg": Color(0.16, 0.13, 0.06)},
		{"code": "7 - 3 - 8", "desc": "कोई भी अंक सही नहीं है ❌", "col": Color(1.0, 0.45, 0.45), "bg": Color(0.18, 0.07, 0.08)},
		{"code": "7 - 8 - 0", "desc": "1 अंक सही, पर गलत जगह पर", "col": Color(1.0, 0.85, 0.30), "bg": Color(0.16, 0.13, 0.06)}
	]
	for ci in clue_items:
		var cp = PanelContainer.new()
		cp.add_theme_stylebox_override("panel", _make_panel_style(ci["bg"], ci["col"], 10, 1))
		clues_vb.add_child(cp)

		var chb = HBoxContainer.new()
		chb.add_theme_constant_override("separation", 12)
		cp.add_child(chb)

		var c_num = Label.new()
		c_num.text = "[ %s ]" % ci["code"]
		c_num.custom_minimum_size = Vector2(105, 0)
		c_num.add_theme_font_size_override("font_size", 16)
		c_num.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
		chb.add_child(c_num)

		var c_desc = Label.new()
		c_desc.text = "➔ " + ci["desc"]
		c_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c_desc.add_theme_font_size_override("font_size", 14)
		c_desc.add_theme_color_override("font_color", ci["col"])
		chb.add_child(c_desc)

	code_hint_lbl = Label.new()
	code_hint_lbl.text = ""
	code_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	code_hint_lbl.add_theme_font_size_override("font_size", 13)
	code_hint_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	clues_vb.add_child(code_hint_lbl)

	# Right: Brushed Steel LED Tumbler Lock
	var tumbler_panel = PanelContainer.new()
	tumbler_panel.custom_minimum_size = Vector2(315, 0)
	tumbler_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.09, 0.15), Color(0.35, 0.72, 1.0, 0.8), 14, 2))
	root_box.add_child(tumbler_panel)

	var lock_vb = VBoxContainer.new()
	lock_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	lock_vb.add_theme_constant_override("separation", 14)
	tumbler_panel.add_child(lock_vb)

	var pad_title = Label.new()
	pad_title.text = "🔒 PIN KEYPAD"
	pad_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pad_title.add_theme_font_size_override("font_size", 15)
	pad_title.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
	lock_vb.add_child(pad_title)

	var spin_row = HBoxContainer.new()
	spin_row.alignment = BoxContainer.ALIGNMENT_CENTER
	spin_row.add_theme_constant_override("separation", 14)
	lock_vb.add_child(spin_row)

	for i in range(3):
		var col_vb = VBoxContainer.new()
		col_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		col_vb.add_theme_constant_override("separation", 6)
		spin_row.add_child(col_vb)

		var up_btn = Button.new()
		up_btn.text = "▲"
		up_btn.custom_minimum_size = Vector2(76, 44)
		up_btn.focus_mode = Control.FOCUS_NONE
		up_btn.add_theme_font_size_override("font_size", 20)
		up_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.12, 0.22, 0.36), Color(0.45, 0.80, 1.0), 10))
		up_btn.pressed.connect(_change_code_digit.bind(i, 1))
		col_vb.add_child(up_btn)

		var num_panel = PanelContainer.new()
		num_panel.custom_minimum_size = Vector2(76, 76)
		num_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.02, 0.04, 0.07), Color(1.0, 0.85, 0.25), 12, 2))
		col_vb.add_child(num_panel)

		var num_lbl = Label.new()
		num_lbl.text = "0"
		num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num_lbl.add_theme_font_size_override("font_size", 36)
		num_lbl.add_theme_color_override("font_color", Color(0.35, 1.0, 0.62))
		num_panel.add_child(num_lbl)
		code_digit_labels.append(num_lbl)

		var dn_btn = Button.new()
		dn_btn.text = "▼"
		dn_btn.custom_minimum_size = Vector2(76, 44)
		dn_btn.focus_mode = Control.FOCUS_NONE
		dn_btn.add_theme_font_size_override("font_size", 20)
		dn_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.12, 0.22, 0.36), Color(0.45, 0.80, 1.0), 10))
		dn_btn.pressed.connect(_change_code_digit.bind(i, -1))
		col_vb.add_child(dn_btn)

	var verify_btn = Button.new()
	verify_btn.text = "🔓 UNLOCK TIER 1 (+₹1,000)"
	verify_btn.custom_minimum_size = Vector2(268, 50)
	verify_btn.focus_mode = Control.FOCUS_NONE
	verify_btn.add_theme_font_size_override("font_size", 15)
	verify_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.10, 0.42, 0.22), Color(0.35, 1.0, 0.55), 12, 2))
	verify_btn.pressed.connect(_verify_code_puzzle)
	lock_vb.add_child(verify_btn)

	var hint_btn = Button.new()
	hint_btn.text = "💡 LOGIC HINT"
	hint_btn.custom_minimum_size = Vector2(190, 36)
	hint_btn.focus_mode = Control.FOCUS_NONE
	hint_btn.add_theme_font_size_override("font_size", 13)
	hint_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.22, 0.17, 0.08), Color(1.0, 0.80, 0.25), 8))
	hint_btn.pressed.connect(func():
		_play_click(0.95)
		code_hint_lbl.text = "💡 हिंट: 7, 3, 8 बाहर हैं! पाँचवें सुराग से '0' पक्का है (पहली जगह पर), पहले सुराग से '2' आखिरी जगह पर!"
	)
	lock_vb.add_child(hint_btn)

func _change_code_digit(idx: int, delta_val: int) -> void:
	_play_click(1.2)
	code_digits[idx] = (code_digits[idx] + delta_val + 10) % 10
	code_digit_labels[idx].text = str(code_digits[idx])

func _verify_code_puzzle() -> void:
	if puzzle_transitioning:
		return
	if code_digits[0] == 0 and code_digits[1] == 4 and code_digits[2] == 2:
		puzzle_transitioning = true
		_play_unlock()
		puzzle_status_lbl.text = "✅ TIER 1 UNLOCKED! +₹1,000 VAULTED! अगले पज़ल पर जा रहे हैं..."
		puzzle_status_lbl.add_theme_color_override("font_color", Color(0.4, 1.0, 0.55))
		await get_tree().create_timer(1.0).timeout
		_load_puzzle_stage(2)
	else:
		code_attempts += 1
		_play_click(0.6)
		puzzle_status_lbl.text = "❌ गलत कोड (%d-%d-%d)! सुराग ध्यान से पढ़ें (Attempt #%d)" % [code_digits[0], code_digits[1], code_digits[2], code_attempts]
		puzzle_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))
		if code_attempts >= 2:
			code_hint_lbl.text = "💡 हिंट: आखिरी स्थान पर 2 है, पहले स्थान पर 0 है — अब बीच का अंक ढूंढें!"

# --- PUZZLE STAGE 2: 4x4 POWER CIRCUIT CONNECT ---
func _rotate_mask(mask: int, times: int) -> int:
	var m = mask
	for _t in range(times % 4):
		var nm = 0
		if m & 1: nm |= 2
		if m & 2: nm |= 4
		if m & 4: nm |= 8
		if m & 8: nm |= 1
		m = nm
	return m

func _build_stage2_circuit_puzzle() -> void:
	circuit_base_masks = [
		6, 12, 6, 12,
		5,  3, 9,  5,
		3, 12, 6,  9,
		10, 10, 3, 9
	]
	circuit_rots = [
		1, 2, 1, 1,
		1, 1, 2, 1,
		2, 1, 2, 1,
		1, 0, 1, 2
	]
	circuit_powered.resize(16)
	circuit_tile_nodes.clear()
	circuit_btn_nodes.clear()

	var pcb_panel = PanelContainer.new()
	pcb_panel.set_anchors_preset(Control.PRESET_CENTER)
	pcb_panel.offset_left = -215
	pcb_panel.offset_top = -182
	pcb_panel.offset_right = 215
	pcb_panel.offset_bottom = 182
	pcb_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.03, 0.08, 0.07), Color(0.20, 0.85, 0.65, 0.8), 14, 2))
	puzzle_stage_container.add_child(pcb_panel)

	var center_vb = VBoxContainer.new()
	center_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	center_vb.add_theme_constant_override("separation", 6)
	pcb_panel.add_child(center_vb)

	var top_tag = HBoxContainer.new()
	center_vb.add_child(top_tag)
	var src_lbl = Label.new()
	src_lbl.text = "⚡ POWER SOURCE (यहाँ से शुरू)"
	src_lbl.add_theme_font_size_override("font_size", 13)
	src_lbl.add_theme_color_override("font_color", Color(0.25, 0.95, 1.0))
	top_tag.add_child(src_lbl)

	var grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	center_vb.add_child(grid)

	for idx in range(16):
		var btn = Button.new()
		btn.custom_minimum_size = Vector2(84, 72)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.07, 0.11, 0.16), Color(0.28, 0.42, 0.58), 10))
		btn.pressed.connect(_on_circuit_tile_tapped.bind(idx))
		grid.add_child(btn)
		circuit_btn_nodes.append(btn)

		var pipe_root = Control.new()
		pipe_root.set_anchors_preset(Control.PRESET_FULL_RECT)
		pipe_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(pipe_root)

		var hub = ColorRect.new()
		hub.name = "Hub"
		hub.position = Vector2(34, 28)
		hub.size = Vector2(16, 16)
		hub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pipe_root.add_child(hub)

		var arm_n = ColorRect.new()
		arm_n.name = "ArmN"
		arm_n.position = Vector2(36, 0)
		arm_n.size = Vector2(12, 32)
		arm_n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pipe_root.add_child(arm_n)

		var arm_e = ColorRect.new()
		arm_e.name = "ArmE"
		arm_e.position = Vector2(46, 30)
		arm_e.size = Vector2(38, 12)
		arm_e.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pipe_root.add_child(arm_e)

		var arm_s = ColorRect.new()
		arm_s.name = "ArmS"
		arm_s.position = Vector2(36, 40)
		arm_s.size = Vector2(12, 32)
		arm_s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pipe_root.add_child(arm_s)

		var arm_w = ColorRect.new()
		arm_w.name = "ArmW"
		arm_w.position = Vector2(0, 30)
		arm_w.size = Vector2(38, 12)
		arm_w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pipe_root.add_child(arm_w)

		if idx == 0:
			var badge = Label.new()
			badge.text = "⚡"
			badge.position = Vector2(6, 4)
			badge.add_theme_font_size_override("font_size", 16)
			pipe_root.add_child(badge)
		elif idx == 15:
			var badge2 = Label.new()
			badge2.text = "💰"
			badge2.position = Vector2(54, 44)
			badge2.add_theme_font_size_override("font_size", 16)
			pipe_root.add_child(badge2)

		circuit_tile_nodes.append(pipe_root)

	var bot_tag = HBoxContainer.new()
	bot_tag.alignment = BoxContainer.ALIGNMENT_END
	center_vb.add_child(bot_tag)
	var dst_lbl = Label.new()
	dst_lbl.text = "💰 VAULT CORE (यहाँ करंट पहुँचाएँ)"
	dst_lbl.add_theme_font_size_override("font_size", 13)
	dst_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30))
	bot_tag.add_child(dst_lbl)

	_recompute_circuit_power()

func _on_circuit_tile_tapped(idx: int) -> void:
	if puzzle_current_stage != 2 or puzzle_transitioning:
		return
	_play_click(1.3)
	circuit_rots[idx] = (circuit_rots[idx] + 1) % 4
	_recompute_circuit_power()

	if circuit_powered[15]:
		puzzle_transitioning = true
		_play_unlock()
		puzzle_status_lbl.text = "✅ CIRCUIT COMPLETE! +₹1,000 VAULTED! आखिरी लॉक खोलते हैं..."
		puzzle_status_lbl.add_theme_color_override("font_color", Color(0.4, 1.0, 0.55))
		await get_tree().create_timer(1.0).timeout
		_load_puzzle_stage(3)

func _recompute_circuit_power() -> void:
	for i in range(16):
		circuit_powered[i] = false

	var queue: Array[int] = [0]
	circuit_powered[0] = true
	while queue.size() > 0:
		var cur = queue.pop_front()
		var cx = cur % 4
		var cy = cur / 4
		var cmask = _rotate_mask(circuit_base_masks[cur], circuit_rots[cur])

		var dirs = [
			[1, 4, cx, cy - 1],
			[2, 8, cx + 1, cy],
			[4, 1, cx, cy + 1],
			[8, 2, cx - 1, cy]
		]
		for d in dirs:
			var nx: int = d[2]
			var ny: int = d[3]
			if nx < 0 or nx >= 4 or ny < 0 or ny >= 4:
				continue
			var nidx = ny * 4 + nx
			if circuit_powered[nidx]:
				continue
			var nmask = _rotate_mask(circuit_base_masks[nidx], circuit_rots[nidx])
			if (cmask & d[0]) != 0 and (nmask & d[1]) != 0:
				circuit_powered[nidx] = true
				queue.append(nidx)

	for idx in range(16):
		var mask = _rotate_mask(circuit_base_masks[idx], circuit_rots[idx])
		var root = circuit_tile_nodes[idx]
		var btn = circuit_btn_nodes[idx]
		var col = Color(0.25, 0.98, 0.65) if circuit_powered[15] and circuit_powered[idx] else (
			Color(0.22, 0.90, 1.0) if circuit_powered[idx] else Color(0.55, 0.44, 0.25)
		)
		var b_border = Color(0.30, 1.0, 0.60) if circuit_powered[idx] else Color(0.28, 0.38, 0.50)
		var b_bg = Color(0.06, 0.16, 0.20) if circuit_powered[idx] else Color(0.07, 0.10, 0.15)
		btn.add_theme_stylebox_override("normal", _make_panel_style(b_bg, b_border, 10))
		root.get_node("Hub").color = col
		root.get_node("ArmN").visible = (mask & 1) != 0
		root.get_node("ArmN").color = col
		root.get_node("ArmE").visible = (mask & 2) != 0
		root.get_node("ArmE").color = col
		root.get_node("ArmS").visible = (mask & 4) != 0
		root.get_node("ArmS").color = col
		root.get_node("ArmW").visible = (mask & 8) != 0
		root.get_node("ArmW").color = col

# --- PUZZLE STAGE 3: 3x3 RUPEE MAGIC MATRIX (SUM ₹1,500) ---
func _build_stage3_magic_matrix() -> void:
	magic_board = [800, 0, 0, 0, 500, 700, 0, 900, 0]
	magic_tray = [100, 200, 300, 400, 600]
	selected_note = -1
	magic_cell_btns.clear()
	magic_row_lbls.clear()
	magic_col_lbls.clear()
	magic_tray_btns.clear()

	var root_vb = VBoxContainer.new()
	root_vb.set_anchors_preset(Control.PRESET_CENTER)
	root_vb.offset_left = -295
	root_vb.offset_top = -182
	root_vb.offset_right = 295
	root_vb.offset_bottom = 182
	root_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	root_vb.add_theme_constant_override("separation", 10)
	puzzle_stage_container.add_child(root_vb)

	var matrix_grid = GridContainer.new()
	matrix_grid.columns = 4
	matrix_grid.add_theme_constant_override("h_separation", 8)
	matrix_grid.add_theme_constant_override("v_separation", 8)
	root_vb.add_child(matrix_grid)

	for r in range(3):
		for c in range(3):
			var idx = r * 3 + c
			var cell = Button.new()
			cell.custom_minimum_size = Vector2(118, 60)
			cell.focus_mode = Control.FOCUS_NONE
			cell.add_theme_font_size_override("font_size", 18)
			if MAGIC_FIXED.has(idx):
				cell.text = "🔒 ₹%d" % MAGIC_FIXED[idx]
				cell.disabled = true
				cell.add_theme_color_override("font_disabled_color", Color(1.0, 0.90, 0.45))
				cell.add_theme_stylebox_override("disabled", _make_panel_style(Color(0.22, 0.16, 0.06), Color(1.0, 0.78, 0.25), 10, 2))
			else:
				cell.text = "❓"
				cell.add_theme_stylebox_override("normal", _make_panel_style(Color(0.09, 0.14, 0.24), Color(0.35, 0.68, 1.0), 10))
				cell.pressed.connect(_on_magic_cell_clicked.bind(idx))
			matrix_grid.add_child(cell)
			magic_cell_btns.append(cell)

		var r_lbl = Label.new()
		r_lbl.custom_minimum_size = Vector2(130, 60)
		r_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		r_lbl.add_theme_font_size_override("font_size", 15)
		matrix_grid.add_child(r_lbl)
		magic_row_lbls.append(r_lbl)

	for c in range(3):
		var c_lbl = Label.new()
		c_lbl.custom_minimum_size = Vector2(118, 34)
		c_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		c_lbl.add_theme_font_size_override("font_size", 14)
		matrix_grid.add_child(c_lbl)
		magic_col_lbls.append(c_lbl)

	var corner_lbl = Label.new()
	corner_lbl.text = "TARGET:\n₹1,500"
	corner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	corner_lbl.add_theme_font_size_override("font_size", 12)
	corner_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	matrix_grid.add_child(corner_lbl)

	var tray_hdr = Label.new()
	tray_hdr.text = "💵 नोट चुनें (Select Rupee Note) और ऊपर खाली '❓' बॉक्स में रखें:"
	tray_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tray_hdr.add_theme_font_size_override("font_size", 14)
	tray_hdr.add_theme_color_override("font_color", Color(0.85, 0.92, 1.0))
	root_vb.add_child(tray_hdr)

	var tray_hb = HBoxContainer.new()
	tray_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	tray_hb.add_theme_constant_override("separation", 10)
	root_vb.add_child(tray_hb)

	for val in magic_tray:
		var nb = Button.new()
		nb.text = "💵 ₹%d" % val
		nb.custom_minimum_size = Vector2(102, 48)
		nb.focus_mode = Control.FOCUS_NONE
		nb.add_theme_font_size_override("font_size", 17)
		nb.add_theme_stylebox_override("normal", _make_panel_style(NOTE_COLORS[val], Color(0.95, 0.95, 0.95, 0.85), 10, 2))
		nb.pressed.connect(_on_note_tray_selected.bind(val))
		tray_hb.add_child(nb)
		magic_tray_btns[val] = nb

	_refresh_magic_matrix_ui()

func _on_note_tray_selected(val: int) -> void:
	_play_click(1.25)
	selected_note = -1 if selected_note == val else val
	_refresh_magic_matrix_ui()

func _on_magic_cell_clicked(idx: int) -> void:
	if puzzle_current_stage != 3 or puzzle_transitioning or MAGIC_FIXED.has(idx):
		return
	_play_click(1.1)

	if magic_board[idx] > 0:
		var prev = magic_board[idx]
		magic_board[idx] = 0
		if selected_note > 0 and not (selected_note in magic_board):
			magic_board[idx] = selected_note
			selected_note = -1
		else:
			selected_note = prev
	elif selected_note > 0 and not (selected_note in magic_board):
		magic_board[idx] = selected_note
		selected_note = -1
	else:
		for v in magic_tray:
			if not (v in magic_board):
				selected_note = v
				break
		if selected_note > 0:
			magic_board[idx] = selected_note
			selected_note = -1

	_refresh_magic_matrix_ui()
	_check_magic_victory()

func _refresh_magic_matrix_ui() -> void:
	for idx in range(9):
		if MAGIC_FIXED.has(idx):
			continue
		var btn = magic_cell_btns[idx]
		var val = magic_board[idx]
		if val > 0:
			btn.text = "💵 ₹%d" % val
			btn.add_theme_stylebox_override("normal", _make_panel_style(NOTE_COLORS.get(val, Color(0.12, 0.30, 0.22)), Color(0.45, 1.0, 0.65), 10, 2))
		else:
			btn.text = "➕ रखें" if selected_note > 0 else "❓"
			var border = Color(1.0, 0.88, 0.30) if selected_note > 0 else Color(0.35, 0.68, 1.0)
			btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.09, 0.14, 0.24), border, 10))

	for v in magic_tray:
		var tb: Button = magic_tray_btns[v]
		var used = v in magic_board
		tb.disabled = used
		var col_base: Color = NOTE_COLORS[v]
		if used:
			tb.modulate = Color(0.40, 0.40, 0.45, 0.45)
		elif selected_note == v:
			tb.modulate = Color(1.0, 1.0, 1.0, 1.0)
			tb.add_theme_stylebox_override("normal", _make_panel_style(col_base.lightened(0.22), Color(1.0, 0.92, 0.25), 10, 3))
		else:
			tb.modulate = Color(1.0, 1.0, 1.0, 1.0)
			tb.add_theme_stylebox_override("normal", _make_panel_style(col_base, Color(0.85, 0.92, 1.0, 0.85), 10, 2))

	for r in range(3):
		var s = magic_board[r * 3] + magic_board[r * 3 + 1] + magic_board[r * 3 + 2]
		var ok = (s == 1500 and magic_board[r * 3] > 0 and magic_board[r * 3 + 1] > 0 and magic_board[r * 3 + 2] > 0)
		magic_row_lbls[r].text = ("= ₹%d ✓" % s) if ok else ("= ₹%d" % s)
		magic_row_lbls[r].add_theme_color_override("font_color", Color(0.35, 1.0, 0.55) if ok else Color(1.0, 0.80, 0.35))

	for c in range(3):
		var s = magic_board[c] + magic_board[3 + c] + magic_board[6 + c]
		var ok = (s == 1500 and magic_board[c] > 0 and magic_board[3 + c] > 0 and magic_board[6 + c] > 0)
		magic_col_lbls[c].text = ("= ₹%d ✓" % s) if ok else ("= ₹%d" % s)
		magic_col_lbls[c].add_theme_color_override("font_color", Color(0.35, 1.0, 0.55) if ok else Color(1.0, 0.80, 0.35))

func _check_magic_victory() -> void:
	if puzzle_transitioning:
		return
	for v in magic_board:
		if v <= 0:
			return
	for i in range(3):
		var rs = magic_board[i * 3] + magic_board[i * 3 + 1] + magic_board[i * 3 + 2]
		var cs = magic_board[i] + magic_board[3 + i] + magic_board[6 + i]
		if rs != 1500 or cs != 1500:
			return
	puzzle_transitioning = true
	_play_unlock()
	puzzle_status_lbl.text = "🎉 ALL ROWS & COLUMNS = ₹1,500! TOTAL ₹3,000 UNLOCKED!"
	puzzle_status_lbl.add_theme_color_override("font_color", Color(0.4, 1.0, 0.55))
	await get_tree().create_timer(1.0).timeout
	_load_puzzle_stage(4)

func _build_puzzle_victory() -> void:
	var vb = VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_CENTER)
	vb.offset_left = -310
	vb.offset_top = -150
	vb.offset_right = 310
	vb.offset_bottom = 150
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 18)
	puzzle_stage_container.add_child(vb)

	var big_cash = Label.new()
	big_cash.text = "💰 ₹ 3,000 UNLOCKED!"
	big_cash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	big_cash.add_theme_font_size_override("font_size", 44)
	big_cash.add_theme_color_override("font_color", Color(0.40, 1.0, 0.55))
	vb.add_child(big_cash)

	var sub = Label.new()
	sub.text = "तीनों दिमागी पहेलियाँ सफलतापूर्वक हल हो गई हैं!\nअब ऊपर स्क्रीन के सेंटर में कुल ₹3,000 दिखाई देंगे।"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 17)
	sub.add_theme_color_override("font_color", Color(0.95, 0.95, 0.90))
	vb.add_child(sub)

	var collect_btn = Button.new()
	collect_btn.text = "💵 ₹3,000 प्राप्त करें (COLLECT ₹3,000)"
	collect_btn.custom_minimum_size = Vector2(360, 60)
	collect_btn.focus_mode = Control.FOCUS_NONE
	collect_btn.add_theme_font_size_override("font_size", 19)
	collect_btn.add_theme_stylebox_override("normal", _make_panel_style(Color(0.14, 0.45, 0.22), Color(1.0, 0.88, 0.28), 14, 2))
	collect_btn.pressed.connect(_on_collect_3000_pressed)
	vb.add_child(collect_btn)

func _on_collect_3000_pressed() -> void:
	_play_unlock()
	puzzle_overlay.visible = false
	if locker_beacon:
		locker_beacon.visible = false
	if CheckpointManager:
		CheckpointManager.set_money(3000, true)
	_start_money_celebration_dialogue()

# ==============================================================
# 7. STORY PHASES, VOICE AUDIO DIALOGUES & COMPANIONS
# ==============================================================
func _start_cycle_intro() -> void:
	current_phase = Phase.CYCLE_INTRO
	if CheckpointManager:
		CheckpointManager.set_controls_suppressed(true)
	player_pos = Vector3(-1.5, 0.0, 31.5)
	player_root.position = player_pos
	player_yaw = -PI * 0.5 # Facing East (+X) toward Right Side Gate
	player_root.rotation.y = player_yaw
	player_visual.rotation.y = PI

	sahil_node.position = Vector3(0.4, 0.0, 29.8)
	sahil_node.rotation.y = atan2(player_pos.x - sahil_node.position.x, player_pos.z - sahil_node.position.z)
	aashu_node.position = Vector3(0.4, 0.0, 33.2)
	aashu_node.rotation.y = atan2(player_pos.x - aashu_node.position.x, player_pos.z - aashu_node.position.z)

	cam_pivot.position = Vector3(0.0, 1.55, 0.0)
	cam.position = Vector3(0.2, 0.4, 3.6)
	cam.rotation_degrees = Vector3(-6.0, 0.0, 0.0)

	banner_label.text = "🏫 स्कूल साइकिल स्टैंड (साइकिल पार्क करके बैग उठाएँ)"
	dist_label.text = "🎬 INTRO"

	_run_dialogue_sequence([
		{
			"speaker": "🧢 साहिल (SAHIL) — [साइकिल स्टैंड के पास]",
			"avatar": tex_avatar_sahil,
			"color": Color(1.0, 0.85, 0.30),
			"voice": "bus_intro_sahil",
			"text": "\"चलो भाई, हम तीनों ने अपनी-अपनी साइकिल स्कूल स्टैंड में लॉक कर दी है। अपने बैग संभाल लो—अब दाहिनी तरफ वाले साइड गेट से बाहर निकलकर बस स्टैंड चलते हैं!\""
		},
		{
			"speaker": "👓 आशुतोष (AASHUTOSH) — [बैग कंधे पर टांगते हुए]",
			"avatar": tex_avatar_aashu,
			"color": Color(0.45, 0.82, 1.0),
			"voice": "bus_intro_aashu",
			"text": "\"मेरे बैग में भानगढ़ का नक्शा और सारे सेंसर्स हैं। चलो जल्दी निकलते हैं, वरना भानगढ़ जाने वाली रात की बस छूट जाएगी!\""
		},
		{
			"speaker": "🎒 तू (YOU / खिलाड़ी)",
			"avatar": tex_avatar_player,
			"color": Color(0.35, 0.95, 1.0),
			"voice": "bus_intro_player",
			"text": "\"सही कहा! चलो स्कूल के साइड गेट से निकलकर पानसेमल बस स्टैंड की ओर चलते हैं और भानगढ़ की बस ढूंढते हैं!\""
		}
	], _begin_walk_to_bus_stand)

func _begin_walk_to_bus_stand() -> void:
	current_phase = Phase.WALK_TO_BUS_STAND
	if CheckpointManager:
		CheckpointManager.set_controls_suppressed(false)
	skip_walk_btn.visible = true
	cam.position = Vector3(0.35, 0.22, 2.8)
	cam.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
	banner_label.text = "🚪 साइड गेट (+X) से निकलकर बस स्टैंड की ओर चलें"

func _on_skip_walk_pressed() -> void:
	if current_phase != Phase.WALK_TO_BUS_STAND:
		return
	player_pos = Vector3(CHOWK_X, 0.0, -28.0)
	player_yaw = 0.0
	player_root.position = player_pos
	player_root.rotation.y = player_yaw
	sahil_node.position = Vector3(CHOWK_X - 1.5, 0.0, -26.5)
	aashu_node.position = Vector3(CHOWK_X + 1.5, 0.0, -26.5)
	_enter_bus_stand_search()

func _enter_bus_stand_search() -> void:
	current_phase = Phase.SEARCH_BUSES
	skip_walk_btn.visible = false
	if gate_beacon: gate_beacon.visible = false
	if stand_beacon: stand_beacon.visible = false
	if bus_beacon: bus_beacon.visible = true
	if audio_bus_idle and audio_bus_idle.stream and not audio_bus_idle.playing:
		audio_bus_idle.play()

	banner_label.text = "🚌 भानगढ़ जाने वाली बस ढूंढें (Check Bus Boards [E])"
	_play_voice("bus_arrive_sahil")
	_show_toast("🚌 बस स्टैंड पहुँच गए! खड़ी बसों के पास जाकर [E] / ACTION दबाकर भानगढ़ बस ढूंढें!", 4.5)

func _start_money_convo_outside_bus() -> void:
	current_phase = Phase.MONEY_CONVO
	if CheckpointManager:
		CheckpointManager.set_controls_suppressed(true)
	if interact_btn: interact_btn.visible = false

	player_pos = bhangarh_bus_spot + Vector3(-0.8, 0.0, 0.4)
	player_root.position = player_pos
	player_yaw = -PI * 0.35
	player_root.rotation.y = player_yaw

	sahil_node.position = bhangarh_bus_spot + Vector3(-1.8, 0.0, -1.2)
	sahil_node.rotation.y = atan2(player_pos.x - sahil_node.position.x, player_pos.z - sahil_node.position.z)
	aashu_node.position = bhangarh_bus_spot + Vector3(-0.1, 0.0, -1.3)
	aashu_node.rotation.y = atan2(player_pos.x - aashu_node.position.x, player_pos.z - aashu_node.position.z)

	if is_first_person:
		_toggle_camera_view()

	banner_label.text = "🚌 भानगढ़ एक्सप्रेस के बाहर (पैसों की गिनती)"
	dist_label.text = "💬 TALKING"

	_run_dialogue_sequence([
		{
			"speaker": "👓 आशुतोष (AASHUTOSH) — [लाल बस की ओर इशारा करते हुए]",
			"avatar": tex_avatar_aashu,
			"color": Color(0.45, 0.82, 1.0),
			"voice": "bus_found_aashu",
			"text": "\"मिल गई!! ये रही 'भानगढ़ / अलवर एक्सप्रेस' बस! चलो जल्दी अंदर चलते हैं!\""
		},
		{
			"speaker": "🎒 तू (YOU / खिलाड़ी) — [बस के दरवाज़े पर रुकते हुए]",
			"avatar": tex_avatar_player,
			"color": Color(0.35, 0.95, 1.0),
			"voice": "bus_money_player",
			"text": "\"अरे रुको भाई! बस में बैठने से पहले ये तो पूछ लें—किसके पास कितने पैसे हैं? टिकट, खाने और रास्ते के खर्च के लिए पैसे चाहिए ना!\""
		},
		{
			"speaker": "🧢 साहिल (SAHIL) — [जेब टटोलते हुए]",
			"avatar": tex_avatar_sahil,
			"color": Color(1.0, 0.85, 0.30),
			"voice": "bus_money_sahil",
			"text": "\"यार मेरे पास तो सिर्फ़ ₹450 ही हैं... घर से निकलते वक्त बस इतना ही कैश मिला था।\""
		},
		{
			"speaker": "👓 आशुतोष (AASHUTOSH)",
			"avatar": tex_avatar_aashu,
			"color": Color(0.45, 0.82, 1.0),
			"voice": "bus_money_aashu",
			"text": "\"और मेरे पास कुल ₹350 बचे हैं! मिलाकर सिर्फ़ ₹800 हुए... भानगढ़ तक तीनों के टिकट और इमरजेंसी के लिए कम से कम ₹3,000 तो लगेंगे!\""
		},
		{
			"speaker": "🧢 साहिल (SAHIL) — [स्मार्ट कैश लॉकर दिखाते हुए]",
			"avatar": tex_avatar_sahil,
			"color": Color(1.0, 0.85, 0.30),
			"voice": "bus_locker_sahil",
			"text": "\"अरे हाँ! वो सामने चमकता हुआ 'स्मार्ट डिजिटल कैश लॉकर' देखो! मेरे भैया ने इमरजेंसी के ₹3,000 इसी में डाले थे—पर इसे खोलने के लिए 3-लेवल दिमागी पज़ल सॉल्व करना होगा!\""
		},
		{
			"speaker": "🎒 तू (YOU / खिलाड़ी)",
			"avatar": tex_avatar_player,
			"color": Color(0.35, 0.95, 1.0),
			"voice": "bus_locker_player",
			"text": "\"कमाल है! चलो फिर तीनों मिलकर दिमाग लगाते हैं और पज़ल सॉल्व करके पूरे ₹3,000 निकालते हैं!\""
		}
	], _ready_for_locker_puzzle)

func _ready_for_locker_puzzle() -> void:
	current_phase = Phase.READY_FOR_PUZZLE
	if CheckpointManager:
		CheckpointManager.set_controls_suppressed(false)
	if bus_beacon: bus_beacon.visible = false
	if locker_beacon: locker_beacon.visible = true
	banner_label.text = "🔐 स्मार्ट कैश लॉकर पज़ल सॉल्व करें (UNLOCK ₹3,000)"
	_show_toast("🔐 दाहिनी तरफ हरे 'SMART CASH LOCKER' पर जाएँ या [E] दबाकर ₹3,000 का पज़ल खोलें!", 4.5)

func _start_money_celebration_dialogue() -> void:
	current_phase = Phase.MONEY_CELEBRATION
	if CheckpointManager:
		CheckpointManager.set_controls_suppressed(true)
	banner_label.text = "💰 ₹3,000 प्राप्त हुए! (भानगढ़ सफर तैयार)"
	dist_label.text = "✓ ₹3,000"

	_run_dialogue_sequence([
		{
			"speaker": "🧢 साहिल (SAHIL) — [खुशी से]",
			"avatar": tex_avatar_sahil,
			"color": Color(1.0, 0.85, 0.30),
			"voice": "bus_win_sahil",
			"text": "\"जबरदस्त भाई!! पज़ल सॉल्व हो गया और पूरे ₹3,000 मिल गए! ऊपर स्क्रीन पर देखो हमारा बैलेंस ₹3,000 हो गया है!\""
		},
		{
			"speaker": "👓 आशुतोष (AASHUTOSH)",
			"avatar": tex_avatar_aashu,
			"color": Color(0.45, 0.82, 1.0),
			"voice": "bus_win_aashu",
			"text": "\"अब भानगढ़ के टिकट और रास्ते के खर्च की कोई टेंशन नहीं! चलो दोस्तों, बैग लेकर बस में बैठते हैं—कृपाल को बचाना है!\""
		}
	], _finish_scene)

func _finish_scene() -> void:
	current_phase = Phase.MISSION_COMPLETE
	if CheckpointManager:
		CheckpointManager.set_controls_suppressed(true)
	end_card.visible = true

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

	if d.has("voice") and d["voice"] != "":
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

func _show_toast(msg: String, duration: float = 3.2) -> void:
	if not toast_panel or not toast_label:
		return
	toast_label.text = msg
	toast_panel.visible = true
	toast_timer = duration

# ==============================================================
# 8. INPUT, WALKING PHYSICS & INTERACTION LOOP
# ==============================================================
func _input(event: InputEvent) -> void:
	if subtitle_panel and subtitle_panel.visible and can_advance_dialogue:
		if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER]:
			_advance_dialogue()
			get_viewport().set_input_as_handled()
			return

	if current_phase in [Phase.WALK_TO_BUS_STAND, Phase.SEARCH_BUSES, Phase.READY_FOR_PUZZLE]:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_V:
				_toggle_camera_view()
			elif event.keycode == KEY_E:
				_trigger_interaction()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and event.position.y > 110 and event.position.y < 520:
				is_dragging_look = true
			elif not event.pressed:
				is_dragging_look = false
		elif event is InputEventMouseMotion and is_dragging_look:
			player_yaw -= event.relative.x * 0.0045
			cam_pitch = clampf(cam_pitch - event.relative.y * 0.0035, -0.55, 0.35)
		elif event is InputEventScreenTouch:
			if event.pressed and drag_touch_id == -1 and event.position.x > 290 and event.position.x < 940 and event.position.y > 110:
				drag_touch_id = event.index
			elif not event.pressed and event.index == drag_touch_id:
				drag_touch_id = -1
		elif event is InputEventScreenDrag and event.index == drag_touch_id:
			player_yaw -= event.relative.x * 0.0055
			cam_pitch = clampf(cam_pitch - event.relative.y * 0.004, -0.55, 0.35)

func _toggle_camera_view() -> void:
	is_first_person = not is_first_person
	if player_visual:
		player_visual.visible = not is_first_person
	if is_first_person:
		cam.position = Vector3(0.0, 0.05, -0.05)
	else:
		cam.position = Vector3(0.35, 0.22, 2.8)

func _process(delta: float) -> void:
	walk_anim_time += delta

	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0 and toast_panel:
			toast_panel.visible = false

	for b in [gate_beacon, stand_beacon, bus_beacon, locker_beacon]:
		if b and b.visible:
			b.scale.x = 1.0 + sin(walk_anim_time * 3.5) * 0.12
			b.scale.z = b.scale.x

	if current_phase in [Phase.WALK_TO_BUS_STAND, Phase.SEARCH_BUSES, Phase.READY_FOR_PUZZLE]:
		_handle_walking(delta)
		_update_companions_follow(delta)
		_update_proximity_prompts()
	else:
		_animate_limbs(player_visual, walk_anim_time, false)
		_animate_limbs(sahil_node, walk_anim_time, false)
		_animate_limbs(aashu_node, walk_anim_time, false)

func _handle_walking(delta: float) -> void:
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
	cam_pivot.rotation.x = cam_pitch

	var is_moving = input_dir.length() > 0.05
	if is_moving:
		input_dir = input_dir.normalized()
		var basis_fwd = player_root.transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)
		var spd = SPRINT_SPEED if (Input.is_key_pressed(KEY_SHIFT) or Input.is_action_pressed("sprint")) else WALK_SPEED
		var next_pos = player_pos + basis_fwd * spd * delta
		next_pos = _clamp_to_walk_zones(next_pos)
		player_pos = next_pos
		player_root.position = player_pos

		if not is_first_person:
			var move_yaw = atan2(basis_fwd.x, basis_fwd.z) - player_yaw
			player_visual.rotation.y = lerp_angle(player_visual.rotation.y, move_yaw, delta * 10.0)

		if audio_footstep and audio_footstep.stream and not audio_footstep.playing:
			audio_footstep.pitch_scale = randf_range(0.92, 1.08)
			audio_footstep.play()
	else:
		if not is_first_person:
			player_visual.rotation.y = lerp_angle(player_visual.rotation.y, PI, delta * 6.0)

	_animate_limbs(player_visual, walk_anim_time, is_moving)

	if current_phase == Phase.WALK_TO_BUS_STAND:
		var rem_x = maxf(0.0, CHOWK_X - player_pos.x)
		var rem_z = maxf(0.0, player_pos.z - BUS_STAND_ENTRY_Z)
		var d = int(rem_x + rem_z)
		dist_label.text = "📍 बस स्टैंड: %d M" % d
		if player_pos.x > 14.0 and gate_beacon and gate_beacon.visible:
			gate_beacon.visible = false
			banner_label.text = "🚶 बाज़ार रोड से होते हुए चौक पर बाएँ मुड़ें ➔ बस स्टैंड"
		if player_pos.x >= CHOWK_X - 8.0 and player_pos.z <= BUS_STAND_ENTRY_Z:
			_enter_bus_stand_search()
	elif current_phase == Phase.SEARCH_BUSES:
		var d_bus = max(0, int(player_pos.distance_to(bhangarh_bus_spot)))
		dist_label.text = "🚌 भानगढ़ बस ढूंढें (~%dM)" % d_bus
	elif current_phase == Phase.READY_FOR_PUZZLE:
		var d_lock = max(0, int(player_pos.distance_to(locker_pos)))
		dist_label.text = "🔐 लॉकर: %d M" % d_lock

func _clamp_to_walk_zones(pos: Vector3) -> Vector3:
	var p2 = Vector2(pos.x, pos.z)
	for rect in solid_boxes:
		if rect.has_point(p2):
			var d_left = absf(p2.x - rect.position.x)
			var d_right = absf(p2.x - rect.end.x)
			var d_top = absf(p2.y - rect.position.y)
			var d_bot = absf(p2.y - rect.end.y)
			var m = minf(minf(d_left, d_right), minf(d_top, d_bot))
			if m == d_left: p2.x = rect.position.x - 0.05
			elif m == d_right: p2.x = rect.end.x + 0.05
			elif m == d_top: p2.y = rect.position.y - 0.05
			else: p2.y = rect.end.y + 0.05

	for z in WALK_ZONES:
		if z.has_point(p2):
			return Vector3(p2.x, 0.0, p2.y)

	var best = p2
	var best_dist = INF
	for z in WALK_ZONES:
		var c = Vector2(clampf(p2.x, z.position.x, z.end.x), clampf(p2.y, z.position.y, z.end.y))
		var dd = p2.distance_squared_to(c)
		if dd < best_dist:
			best_dist = dd
			best = c
	return Vector3(best.x, 0.0, best.y)

func _update_companions_follow(delta: float) -> void:
	var targets = [
		[sahil_node, player_root.transform.basis * Vector3(-1.35, 0.0, 1.45)],
		[aashu_node, player_root.transform.basis * Vector3(1.35, 0.0, 1.45)]
	]
	for pair in targets:
		var node: Node3D = pair[0]
		var offset: Vector3 = pair[1]
		var goal = player_pos + offset
		var diff = goal - node.position
		diff.y = 0.0
		var dist = diff.length()
		var moving = dist > 0.35
		if moving:
			var step = diff.normalized() * minf(dist, WALK_SPEED * 1.15 * delta)
			node.position += step
			var yaw = atan2(diff.x, diff.z)
			node.rotation.y = lerp_angle(node.rotation.y, yaw, delta * 8.0)
		else:
			node.rotation.y = lerp_angle(node.rotation.y, player_yaw + PI, delta * 5.0)
		_animate_limbs(node, walk_anim_time + (0.4 if node == aashu_node else 0.0), moving)

func _update_proximity_prompts() -> void:
	active_interact_id = ""
	var prompt_txt = ""

	if current_phase == Phase.SEARCH_BUSES:
		for bt in bus_targets:
			if player_pos.distance_to(bt["pos"]) < 4.5 or player_pos.distance_to(bt["bus_center"]) < 6.0:
				active_interact_id = "bus_" + bt["id"]
				prompt_txt = "🔍 [E] बस चेक करें: %s" % bt["board"]
				break
	elif current_phase == Phase.READY_FOR_PUZZLE:
		if player_pos.distance_to(locker_pos) < 5.5:
			active_interact_id = "open_locker"
			prompt_txt = "🔐 [E] ₹3,000 स्मार्ट पज़ल लॉकर खोलें"

	if active_interact_id != "":
		interact_btn.visible = true
		interact_label.text = prompt_txt
	else:
		interact_btn.visible = false

func _trigger_interaction() -> void:
	if active_interact_id == "":
		if current_phase == Phase.READY_FOR_PUZZLE:
			_open_puzzle_minigame()
		return

	if active_interact_id == "bus_indore":
		checked_buses["indore"] = true
		_play_voice("bus_check_indore_sahil")
		_show_toast("🧢 साहिल: \"अरे ये तो इंदौर वाली बस है भाई! भानगढ़ वाली आगे दाहिनी तरफ (Right Bay) में होगी!\"", 4.0)
	elif active_interact_id == "bus_ujjain":
		checked_buses["ujjain"] = true
		_play_voice("bus_check_ujjain_aashu")
		_show_toast("👓 आशुतोष: \"ये उज्जैन महाकाल ट्रैवल्स है! वह सामने दाहिनी तरफ लाल बस पर 'भानगढ़' लिखा दिख रहा है!\"", 4.0)
	elif active_interact_id == "bus_bhangarh":
		_play_unlock()
		_start_money_convo_outside_bus()
	elif active_interact_id == "open_locker":
		_play_click(1.2)
		_open_puzzle_minigame()
