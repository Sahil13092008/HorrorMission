extends Node3D

# ==============================================================
# BHANGARH_FORT.GD — CHAPTER 11
# Full Moonlit Bhangarh Fort Courtyard, Johari Bazaar, Carved Temple,
# Circular Stone Well, Arched Fort Gate & Illuminated Hilltop Palace
# + Custom Top-Right Circular Tactical Minimap, Top-Center Compass,
#   Top-Left Portrait/HP/Stamina HUD & Bottom-Left 4-Slot Hotbar!
# ==============================================================

const WALK_SPEED: float = 5.6
const SPRINT_SPEED: float = 9.2
const GRAVITY: float = 14.0

enum FortPhase {
	CUTSCENE_ARRIVE,
	GROUP_DISCUSS,
	DRAW_FLASHLIGHTS,
	WALK_TO_GATE,
	GATE_INSPECT,
	TEAM_HUNT,
	FREE_ROAM,
	GATE_ARRIVED
}

var current_phase: FortPhase = FortPhase.CUTSCENE_ARRIVE

# --- PLAYER & CAMERA ---
var player_body: CharacterBody3D
var cam_pivot: Node3D
var cam: Camera3D
var cut_cam: Camera3D
var p_torch_mesh: Node3D
var flashlight: SpotLight3D
var flashlight_on: bool = false
var third_person_view: bool = true
var hero_vis_root: Node3D
var hero_vis_models: Dictionary = {}
var view_toggle_btn: Button
var intro_title_overlay: Control
var bhangarh_overhead_active: bool = false
var fireflies: Array[Dictionary] = []
var mist_planes: Array[Node3D] = []
var player_yaw: float = 0.0
var cam_pitch: float = 0.04
var is_dragging_look: bool = false
var drag_touch_id: int = -1
var anim_time: float = 0.0
var footstep_timer: float = 0.0
var hp: float = 100.0
var stamina: float = 100.0

# --- SUV & CUTSCENE CAST ---
var suv_root: Node3D
var suv_door_l: Node3D
var suv_door_r: Node3D
var suv_hl_spots: Array[SpotLight3D] = []
var suv_hl_meshes: Array[MeshInstance3D] = []
var suv_wheels: Array[Node3D] = []
var suv_rolling: bool = false
var cut_player: Node3D
var friends_walking: bool = false
var all_cast_cutscene: Array[Node3D] = []

# --- PROGRESSION & INTERACTABLES ---
var has_medkit: bool = false
var has_potion: bool = false
var has_fort_key: bool = false
var gate_unlocked: bool = false
var stage_complete: bool = false
var active_slot: int = 1
var current_objective: String = "Walk straight ahead with your friends to the Main Fort Gate."
var objective_target: Vector3 = Vector3(0.0, 0.0, -161.5) # Main Arched Fort Gate!

var interactables: Array[Dictionary] = []
var friends_data: Array[Dictionary] = []
var flickering_lights: Array[Dictionary] = []
var gate_l_pivot: Node3D
var gate_r_pivot: Node3D
var gate_blocker: StaticBody3D
var pickup_key_node: Node3D
var pickup_med_node: Node3D
var pickup_pot_node: Node3D
var bell_pivot: Node3D
var gate_seal_root: Node3D
var gate_seal_mat: StandardMaterial3D
var seal_tex: Texture2D

# --- TEAM ASSIGNMENTS & CHARACTER SWITCHER ---
var active_char_id: String = "player"
var char_states: Dictionary = {}
var team_switcher_panel: PanelContainer
var team_progress_lbl: Label
var team_card_panels: Dictionary = {}
var team_card_status_lbls: Dictionary = {}
var hud_portrait_rect: TextureRect
var hud_char_badge_lbl: Label
var gate_pattern_modal: PanelContainer

# --- AUDIO ---
var audio_ambience: AudioStreamPlayer
var audio_footstep: AudioStreamPlayer
var audio_click: AudioStreamPlayer
var audio_boom: AudioStreamPlayer
var audio_door: AudioStreamPlayer
var audio_engine: AudioStreamPlayer
var audio_door_open: AudioStreamPlayer
var audio_door_close: AudioStreamPlayer
var audio_voice: AudioStreamPlayer
var voice_streams: Dictionary = {}

# --- UI ---
var ui_layer: CanvasLayer
var hud_gameplay_nodes: Array[Control] = []
var skip_intro_btn: Button
var hp_fill: ColorRect
var stam_fill: ColorRect
var compass_ctrl: Control
var minimap_ctrl: Control
var quest_title_lbl: Label
var quest_desc_lbl: Label
var interact_prompt: PanelContainer
var interact_lbl: Label
var toast_panel: PanelContainer
var toast_lbl: Label
var toast_timer: float = 0.0
var subtitle_panel: PanelContainer
var avatar_rect: TextureRect
var speaker_lbl: Label
var dialogue_lbl: Label
var advance_tip_lbl: Label
var end_card: PanelContainer
var hotbar_slots: Array[PanelContainer] = []
var hotbar_icons: Array[TextureRect] = []

var active_dialogues: Array[Dictionary] = []
var dialogue_idx: int = 0
var can_advance_dialogue: bool = false
var dialogue_done_cb: Callable

var tex_avatar_player: Texture2D
var tex_avatar_sahil: Texture2D
var tex_avatar_aashu: Texture2D
var tex_avatar_daksh: Texture2D
var tex_avatar_shivam: Texture2D
var tex_sahil_shirt: Texture2D

# ==============================================================
# CUSTOM COMPASS & TOP-RIGHT CIRCULAR MINIMAP WIDGETS
# ==============================================================
class BhangarhCompass extends Control:
	var yaw_rad: float = 0.0
	var player_pos: Vector3 = Vector3.ZERO
	var target_pos: Vector3 = Vector3.ZERO

	func _draw() -> void:
		var w = size.x
		var h = size.y
		draw_rect(Rect2(0, 0, w, h), Color(0.04, 0.03, 0.04, 0.72), true)
		draw_line(Vector2(0, h - 1), Vector2(w, h - 1), Color(0.72, 0.56, 0.28, 0.65), 1.5)
		draw_line(Vector2(0, 1), Vector2(w, 1), Color(0.72, 0.56, 0.28, 0.35), 1.0)

		var px_per_rad = w / (PI * 0.95)
		var cardinals = [
			["N", 0.0],
			["NW", PI * 0.25],
			["W", PI * 0.5],
			["SW", PI * 0.75],
			["S", PI],
			["SE", -PI * 0.75],
			["E", -PI * 0.5],
			["NE", -PI * 0.25]
		]
		var fnt = ThemeDB.fallback_font
		for c in cardinals:
			var diff = wrapf(c[1] - yaw_rad, -PI, PI)
			var sx = w * 0.5 - diff * px_per_rad
			if sx > 14.0 and sx < w - 14.0:
				draw_line(Vector2(sx, 2), Vector2(sx, 8), Color(0.88, 0.76, 0.52, 0.8), 1.5)
				var is_main = c[0].length() == 1
				var col = Color(1.0, 0.84, 0.42) if c[0] == "N" else (Color(0.92, 0.86, 0.76) if is_main else Color(0.65, 0.62, 0.58, 0.75))
				if fnt:
					draw_string(fnt, Vector2(sx - 6.0 * c[0].length() * 0.5, 22), c[0], HORIZONTAL_ALIGNMENT_CENTER, -1, 13 if is_main else 10, col)

		# Objective Gold Diamond bearing marker
		var dvec = target_pos - player_pos
		var t_ang = atan2(-dvec.x, -dvec.z)
		var t_diff = clampf(wrapf(t_ang - yaw_rad, -PI, PI), -PI * 0.46, PI * 0.46)
		var ox = w * 0.5 - t_diff * px_per_rad
		var pts = PackedVector2Array([Vector2(ox, 11), Vector2(ox + 6, 17), Vector2(ox, 23), Vector2(ox - 6, 17)])
		draw_colored_polygon(pts, Color(1.0, 0.78, 0.22, 0.96))
		# Center notch
		draw_line(Vector2(w * 0.5, 0), Vector2(w * 0.5, 6), Color(1.0, 0.95, 0.82), 2.0)

class BhangarhMinimap extends Control:
	var player_pos: Vector3 = Vector3.ZERO
	var player_yaw: float = 0.0
	var target_pos: Vector3 = Vector3.ZERO
	var friends: Array[Vector3] = []
	var gate_open: bool = false

	func _world_to_map(wx: float, wz: float, center: Vector2, map_scale: float) -> Vector2:
		return center + Vector2((wx - player_pos.x) * map_scale, (wz - player_pos.z) * map_scale)

	func _draw() -> void:
		var r = minf(size.x, size.y) * 0.5 - 4.0
		var c = size * 0.5
		var map_scale = 0.88

		# Circular Obsidian Stone Backing
		draw_circle(c, r, Color(0.055, 0.045, 0.05, 0.92))
		draw_arc(c, r * 0.66, 0.0, TAU, 48, Color(0.32, 0.25, 0.16, 0.35), 1.0)
		draw_arc(c, r * 0.33, 0.0, TAU, 40, Color(0.32, 0.25, 0.16, 0.28), 1.0)

		# 5x Bigger Bhangarh Ruined City Footprints
		var shapes = [
			# Incoming Approach Road (South)
			{"r": Rect2(-4.5, 28.0, 9.0, 56.0), "col": Color(0.16, 0.16, 0.18, 0.90)},
			# Main Johari Bazaar Flagstone Spine (South to North Fort Gate)
			{"r": Rect2(-5.2, -166.0, 10.4, 194.0), "col": Color(0.24, 0.21, 0.18, 0.88)},
			# Cross-Lanes connecting West & East Ruined Quarters
			{"r": Rect2(-52.0, -42.0, 104.0, 12.0), "col": Color(0.20, 0.18, 0.16, 0.82)},
			{"r": Rect2(-52.0, -98.0, 104.0, 12.0), "col": Color(0.20, 0.18, 0.16, 0.82)},
			{"r": Rect2(-52.0, -146.0, 104.0, 11.0), "col": Color(0.20, 0.18, 0.16, 0.82)},
			# Left Temple Mandap + Portico
			{"r": Rect2(-14.5, -6.5, 8.2, 9.0), "col": Color(0.62, 0.46, 0.28, 0.92)},
			{"r": Rect2(-8.2, 16.5, 4.5, 5.2), "col": Color(0.46, 0.35, 0.24, 0.90)},
			# Bazaar Haveli Strips along central avenue
			{"r": Rect2(-16.0, -28.0, 6.2, 18.0), "col": Color(0.38, 0.30, 0.23, 0.88)},
			{"r": Rect2(-16.0, -84.0, 6.2, 38.0), "col": Color(0.38, 0.30, 0.23, 0.88)},
			{"r": Rect2(-16.0, -134.0, 6.2, 32.0), "col": Color(0.38, 0.30, 0.23, 0.88)},
			{"r": Rect2(9.2, -28.0, 6.5, 46.0), "col": Color(0.38, 0.30, 0.23, 0.88)},
			{"r": Rect2(9.2, -84.0, 6.5, 38.0), "col": Color(0.38, 0.30, 0.23, 0.88)},
			{"r": Rect2(9.2, -134.0, 6.5, 32.0), "col": Color(0.38, 0.30, 0.23, 0.88)},
			# West Ruined Quarters: Guard Barracks, Nachan Ki Haveli, Gopinath Temple, West Watchtower
			{"r": Rect2(-44.0, -18.0, 18.0, 26.0), "col": Color(0.42, 0.33, 0.25, 0.90)},
			{"r": Rect2(-48.0, -68.0, 22.0, 22.0), "col": Color(0.50, 0.38, 0.28, 0.92)},
			{"r": Rect2(-46.0, -124.0, 18.0, 18.0), "col": Color(0.62, 0.46, 0.28, 0.92)},
			{"r": Rect2(-44.0, -162.0, 12.0, 12.0), "col": Color(0.46, 0.36, 0.28, 0.90)},
			# East Ruined Quarters: Merchant Havelis, Baori Stepwell, Royal Granary, East Watchtower
			{"r": Rect2(24.0, -24.0, 20.0, 32.0), "col": Color(0.42, 0.33, 0.25, 0.90)},
			{"r": Rect2(25.0, -64.0, 18.0, 18.0), "col": Color(0.24, 0.34, 0.42, 0.92)},
			{"r": Rect2(24.0, -126.0, 22.0, 22.0), "col": Color(0.44, 0.34, 0.26, 0.90)},
			{"r": Rect2(28.0, -162.0, 12.0, 12.0), "col": Color(0.46, 0.36, 0.28, 0.90)},
			# Main Fort Gate Flanking Towers (Z = -165) & Upper Hilltop Palace Steps
			{"r": Rect2(-12.0, -168.0, 7.6, 6.4), "col": Color(0.56, 0.44, 0.30, 0.95)},
			{"r": Rect2(4.4, -168.0, 7.6, 6.4), "col": Color(0.56, 0.44, 0.30, 0.95)},
			{"r": Rect2(-22.0, -206.0, 44.0, 34.0), "col": Color(0.32, 0.26, 0.22, 0.72)}
		]
		for sh in shapes:
			var rc: Rect2 = sh["r"]
			var p0 = _world_to_map(rc.position.x, rc.position.y, c, map_scale)
			var sz = rc.size * map_scale
			var center_pt = p0 + sz * 0.5
			if center_pt.distance_to(c) < r + 95.0:
				draw_rect(Rect2(p0, sz), sh["col"], true)

		# Parked Rescue SUV icon on incoming approach road
		var suv_mp = _world_to_map(2.2, 30.0, c, map_scale)
		if suv_mp.distance_to(c) < r - 5.0:
			draw_rect(Rect2(suv_mp, Vector2(3.5, 5.5)), Color(0.22, 0.52, 0.86), true)

		# Gate crossbar at Z = -165 (Red if locked, green if open)
		var g0 = _world_to_map(-4.2, -165.0, c, map_scale)
		var g1 = _world_to_map(4.2, -165.0, c, map_scale)
		if g0.distance_to(c) < r - 3.0 or g1.distance_to(c) < r - 3.0:
			draw_line(g0, g1, Color(0.28, 0.92, 0.45) if gate_open else Color(0.95, 0.24, 0.16), 3.0)

		# Circular Stone Well (Kuan) + East Baori Stepwell Marker
		for wp in [Vector2(5.4, 12.5), Vector2(34.0, -55.0)]:
			var well_p = _world_to_map(wp.x, wp.y, c, map_scale)
			if well_p.distance_to(c) < r - 5.0:
				draw_circle(well_p, 3.2, Color(0.18, 0.24, 0.30))
				draw_arc(well_p, 3.6, 0.0, TAU, 16, Color(0.75, 0.62, 0.42), 1.4)

		# Friends dots (Cyan/Emerald)
		for fp in friends:
			var mp = _world_to_map(fp.x, fp.z, c, map_scale)
			if mp.distance_to(c) < r - 6.0:
				draw_circle(mp, 3.2, Color(0.25, 0.88, 0.78))

		# Objective Gold Diamond (clamped to rim if far!)
		var tp = _world_to_map(target_pos.x, target_pos.z, c, map_scale)
		var d_t = tp - c
		if d_t.length() > r - 8.0:
			tp = c + d_t.normalized() * (r - 8.0)
		var diamond = PackedVector2Array([
			tp + Vector2(0, -6), tp + Vector2(6, 0), tp + Vector2(0, 6), tp + Vector2(-6, 0)
		])
		draw_colored_polygon(diamond, Color(1.0, 0.78, 0.20))

		# Player Directional Triangle at Center
		var fwd2d = Vector2(-sin(player_yaw), -cos(player_yaw))
		var rgt2d = Vector2(fwd2d.y, -fwd2d.x)
		var p_tri = PackedVector2Array([
			c + fwd2d * 8.0,
			c - fwd2d * 5.0 + rgt2d * 5.0,
			c - fwd2d * 2.5,
			c - fwd2d * 5.0 - rgt2d * 5.0
		])
		draw_colored_polygon(p_tri, Color(0.98, 0.96, 0.90))

		# Mask outer spillover cleanly + Bronze-Gold Bezel Ring
		draw_arc(c, r + 5.0, 0.0, TAU, 64, Color(0.03, 0.025, 0.03, 0.98), 11.0)
		draw_arc(c, r, 0.0, TAU, 64, Color(0.76, 0.58, 0.28, 0.95), 2.5)
		draw_arc(c, r - 3.0, 0.0, TAU, 64, Color(0.24, 0.16, 0.08, 0.8), 1.5)

		var fnt = ThemeDB.fallback_font
		if fnt:
			draw_circle(Vector2(c.x, c.y - r + 1.0), 8.0, Color(0.10, 0.06, 0.05))
			draw_string(fnt, Vector2(c.x - 4.0, c.y - r + 5.0), "N", HORIZONTAL_ALIGNMENT_CENTER, -1, 11, Color(1.0, 0.84, 0.36))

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
	tex_avatar_daksh = _make_friend_avatar_tex(Color(0.12, 0.78, 0.62), Color(0.12, 0.42, 0.36), false)
	tex_avatar_shivam = _make_friend_avatar_tex(Color(1.0, 0.62, 0.22), Color(0.54, 0.14, 0.18), true)

	_setup_moonlit_atmosphere()
	_setup_audio()
	_build_bhangarh_fort_world()
	_build_player_rig()
	_build_friends_in_courtyard()
	_build_ui()

	_start_arrival_cutscene()

# ==============================================================
# 1. CINEMATIC TWILIGHT INDIGO MOONLIT ARAVALLI ATMOSPHERE & AUDIO
# ==============================================================
func _setup_moonlit_atmosphere() -> void:
	var world_env = WorldEnvironment.new()
	var env = Environment.new()
	var sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.015, 0.032, 0.115)
	sky_mat.sky_horizon_color = Color(0.115, 0.215, 0.455)
	sky_mat.sky_curve = 0.22
	sky_mat.ground_bottom_color = Color(0.018, 0.028, 0.068)
	sky_mat.ground_horizon_color = Color(0.085, 0.155, 0.340)
	sky_mat.ground_curve = 0.15
	sky_mat.sun_angle_max = 0.0
	var sky = Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.18, 0.26, 0.48)
	env.ambient_light_energy = 0.36
	env.fog_enabled = true
	env.fog_light_color = Color(0.12, 0.19, 0.40)
	env.fog_density = 0.011
	env.fog_sky_affect = 0.48
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.12
	env.tonemap_white = 4.2
	env.glow_enabled = true
	env.glow_normalized = true
	env.glow_intensity = 0.92
	env.glow_strength = 1.05
	env.glow_bloom = 0.28
	env.glow_hdr_threshold = 0.82
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE

	# Filmic Split-Tone Color Grading (Cool Indigo Shadows -> Warm Amber Highlights)
	var cg_grad = Gradient.new()
	cg_grad.set_color(0, Color(0.03, 0.05, 0.12))
	cg_grad.add_point(0.32, Color(0.28, 0.34, 0.46))
	cg_grad.add_point(0.68, Color(0.76, 0.72, 0.68))
	cg_grad.set_color(1, Color(1.0, 0.95, 0.86))
	var cg_tex = GradientTexture1D.new()
	cg_tex.gradient = cg_grad
	cg_tex.width = 64
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.04
	env.adjustment_contrast = 1.14
	env.adjustment_saturation = 1.16
	env.adjustment_color_correction = cg_tex
	world_env.environment = env
	add_child(world_env)

	# 3-Point Softbox Moonlight Key & Architectural Bounce Fill Rig
	var moon_dir = DirectionalLight3D.new()
	moon_dir.light_color = Color(0.62, 0.78, 1.0)
	moon_dir.light_energy = 0.56
	moon_dir.shadow_enabled = false
	moon_dir.rotation_degrees = Vector3(-30.0, 22.0, 0.0)
	add_child(moon_dir)

	var softbox_fill = DirectionalLight3D.new()
	softbox_fill.light_color = Color(0.24, 0.36, 0.72)
	softbox_fill.light_energy = 0.24
	softbox_fill.shadow_enabled = false
	softbox_fill.rotation_degrees = Vector3(52.0, -145.0, 0.0)
	add_child(softbox_fill)

	var softbox_rim = DirectionalLight3D.new()
	softbox_rim.light_color = Color(0.45, 0.58, 0.92)
	softbox_rim.light_energy = 0.16
	softbox_rim.shadow_enabled = false
	softbox_rim.rotation_degrees = Vector3(-72.0, 160.0, 0.0)
	add_child(softbox_rim)

	# Glowing Full Moon + Soft Indigo Halo + Starfield
	var moon = CSGSphere3D.new()
	moon.radius = 9.5
	moon.position = Vector3(36.0, 62.0, -255.0)
	moon.material = _create_mat(Color(1.0, 0.96, 0.86), 0.2, 0.0, Color(1.0, 0.95, 0.82), 2.4)
	add_child(moon)

	var moon_halo = CSGSphere3D.new()
	moon_halo.radius = 17.5
	moon_halo.position = Vector3(36.0, 62.0, -260.0)
	moon_halo.material = _create_mat(Color(0.36, 0.52, 0.88), 0.6, 0.0, Color(0.30, 0.46, 0.82), 0.55, 0.12)
	add_child(moon_halo)

	var s_rng = RandomNumberGenerator.new(); s_rng.seed = 4092
	var star_mesh = SphereMesh.new(); star_mesh.radius = 0.24; star_mesh.height = 0.48
	var star_mat = _create_mat(Color(0.85, 0.92, 1.0), 0.2, 0.0, Color(0.80, 0.90, 1.0), 1.8)
	for _si in range(60):
		var st = MeshInstance3D.new()
		st.mesh = star_mesh
		st.position = Vector3(s_rng.randf_range(-190.0, 190.0), s_rng.randf_range(38.0, 115.0), s_rng.randf_range(-275.0, -140.0))
		st.material_override = star_mat
		add_child(st)

func _load_audio_safe(path: String) -> AudioStream:
	if ResourceLoader.exists(path):
		return load(path)
	return null

func _setup_audio() -> void:
	var a_root = Node.new()
	a_root.name = "BhangarhAudio"
	add_child(a_root)

	audio_ambience = AudioStreamPlayer.new()
	audio_ambience.stream = _load_audio_safe("res://audio/bhangarh_ambience.wav")
	audio_ambience.volume_db = -10.0
	a_root.add_child(audio_ambience)
	if audio_ambience.stream: audio_ambience.play()

	audio_footstep = AudioStreamPlayer.new()
	audio_footstep.stream = _load_audio_safe("res://audio/stone_footsteps.wav")
	audio_footstep.volume_db = -9.0
	a_root.add_child(audio_footstep)

	audio_click = AudioStreamPlayer.new()
	audio_click.stream = _load_audio_safe("res://audio/fir_stamp.wav")
	audio_click.volume_db = -7.0
	a_root.add_child(audio_click)

	audio_boom = AudioStreamPlayer.new()
	audio_boom.stream = _load_audio_safe("res://audio/chapter_boom.wav")
	audio_boom.volume_db = -3.0
	a_root.add_child(audio_boom)

	audio_door = AudioStreamPlayer.new()
	audio_door.stream = _load_audio_safe("res://audio/station_door.wav")
	audio_door.volume_db = -2.0
	a_root.add_child(audio_door)

	audio_engine = AudioStreamPlayer.new()
	audio_engine.stream = _load_audio_safe("res://audio/car_engine_loop.wav")
	audio_engine.volume_db = -10.0
	a_root.add_child(audio_engine)

	audio_door_open = AudioStreamPlayer.new()
	audio_door_open.stream = _load_audio_safe("res://audio/car_door_open.wav")
	audio_door_open.volume_db = -2.0
	a_root.add_child(audio_door_open)

	audio_door_close = AudioStreamPlayer.new()
	audio_door_close.stream = _load_audio_safe("res://audio/car_door_close.wav")
	audio_door_close.volume_db = -2.0
	a_root.add_child(audio_door_close)

	audio_voice = AudioStreamPlayer.new()
	audio_voice.volume_db = 4.5
	a_root.add_child(audio_voice)

	for k in [
		"bf_c1_dark", "bf_c2_lights", "bf_c3_haunted", "bf_c4_whatnow",
		"bf_c5_getflash", "bf_c6_takingout", "bf_c7_forward",
		"bf_g1_sahil_pattern", "bf_g2_protag_split", "bf_g3_assign", "bf_g4_shivam_ready",
		"bf_gate_arrived", "bf_gate_daksh"
	]:
		voice_streams[k] = _load_audio_safe("res://audio/%s.mp3" % k)

func _play_voice(key: String) -> void:
	if not audio_voice: return
	audio_voice.stop()
	var st = voice_streams.get(key, null)
	if st:
		audio_voice.stream = st
		audio_voice.play()

# ==============================================================
# 2. PROCEDURAL STONE, PUDDLE, BANNER & PBR MATERIALS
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

var cached_masonry_tex: Texture2D = null

func _get_masonry_tex() -> Texture2D:
	if cached_masonry_tex:
		return cached_masonry_tex
	var w = 256; var h = 256
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 3108
	var row_h = 32
	for y in range(h):
		var row = y / row_h
		var offset = (row % 2) * 32
		var mortar_y = (y % row_h) < 3
		for x in range(w):
			var mortar_x = ((x + offset) % 64) < 3
			var gr = rng.randf_range(-0.035, 0.035)
			if mortar_y or mortar_x:
				img.set_pixel(x, y, Color(0.46 + gr, 0.43 + gr, 0.39 + gr, 1.0))
			else:
				var blk = ((x + offset) / 64) + row * 7
				var v = sin(float(blk) * 12.7) * 0.06
				img.set_pixel(x, y, Color(clampf(0.80 + v + gr, 0.55, 0.95), clampf(0.74 + v + gr, 0.50, 0.90), clampf(0.66 + v + gr, 0.45, 0.85), 1.0))
	cached_masonry_tex = ImageTexture.create_from_image(img)
	return cached_masonry_tex

var cached_stone_albedo_noise: Texture2D = null
var cached_stone_rough_noise: Texture2D = null
var cached_stone_normal_noise: Texture2D = null
var cached_halo_tex: Texture2D = null

func _ensure_procedural_pbr_maps() -> void:
	if cached_stone_normal_noise: return
	var n_alb = FastNoiseLite.new(); n_alb.frequency = 0.07; n_alb.fractal_octaves = 4
	var grad_a = Gradient.new()
	grad_a.set_color(0, Color(0.70, 0.66, 0.62))
	grad_a.set_color(1, Color(1.0, 0.98, 0.95))
	var ta = NoiseTexture2D.new(); ta.width = 256; ta.height = 256; ta.seamless = true; ta.noise = n_alb; ta.color_ramp = grad_a
	cached_stone_albedo_noise = ta

	var n_rgh = FastNoiseLite.new(); n_rgh.seed = 712; n_rgh.frequency = 0.045; n_rgh.fractal_octaves = 3
	var grad_r = Gradient.new()
	grad_r.set_color(0, Color(0.42, 0.42, 0.42))
	grad_r.set_color(1, Color(0.96, 0.96, 0.96))
	var tr = NoiseTexture2D.new(); tr.width = 128; tr.height = 128; tr.seamless = true; tr.noise = n_rgh; tr.color_ramp = grad_r
	cached_stone_rough_noise = tr

	var n_bmp = FastNoiseLite.new(); n_bmp.seed = 903; n_bmp.frequency = 0.09; n_bmp.fractal_octaves = 4
	var tb = NoiseTexture2D.new(); tb.width = 256; tb.height = 256; tb.seamless = true; tb.noise = n_bmp; tb.as_normal_map = true; tb.bump_strength = 8.5
	cached_stone_normal_noise = tb

func _get_halo_tex() -> Texture2D:
	if cached_halo_tex: return cached_halo_tex
	var sz = 64
	var img = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var c = Vector2(32.0, 32.0)
	for y in range(sz):
		for x in range(sz):
			var d = clampf(Vector2(x, y).distance_to(c) / 31.0, 0.0, 1.0)
			var a = pow(1.0 - d, 2.6)
			img.set_pixel(x, y, Color(1.0, 0.72, 0.32, a))
	cached_halo_tex = ImageTexture.create_from_image(img)
	return cached_halo_tex

func _make_water_refraction_mat(tint: Color) -> ShaderMaterial:
	var sh = Shader.new()
	sh.code = """
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back;
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform vec3 water_tint : source_color = vec3(0.10, 0.45, 0.75);
void fragment() {
	vec2 uv1 = UV * 6.0 + vec2(TIME * 0.14, TIME * 0.09);
	vec2 uv2 = UV * 11.0 - vec2(TIME * 0.11, TIME * 0.16);
	float w1 = sin(uv1.x * 3.1 + cos(uv1.y * 2.7)) * 0.5 + 0.5;
	float w2 = cos(uv2.x * 4.3 - sin(uv2.y * 3.9)) * 0.5 + 0.5;
	float wave = (w1 + w2) * 0.5;
	vec3 nrm = normalize(vec3((w1 - 0.5) * 0.42, 1.0, (w2 - 0.5) * 0.42));
	NORMAL = normalize((VIEW_MATRIX * vec4(nrm, 0.0)).xyz);
	vec2 ref_uv = clamp(SCREEN_UV + nrm.xz * 0.032, vec2(0.002), vec2(0.998));
	vec3 bg = texture(SCREEN_TEXTURE, ref_uv).rgb;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 glint = vec3(0.38, 0.84, 1.0) * smoothstep(0.66, 0.96, wave);
	ALBEDO = mix(mix(bg * 0.78, water_tint, 0.34), vec3(0.38, 0.74, 1.0), fres * 0.65) + glint * 0.28;
	EMISSION = water_tint * 0.36 + glint * 0.34;
	ROUGHNESS = 0.06;
	METALLIC = 0.15;
}
"""
	var sm = ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("water_tint", Vector3(tint.r, tint.g, tint.b))
	return sm

func _make_volumetric_steam_mat(col: Color, opacity: float = 0.34) -> ShaderMaterial:
	var sh = Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform vec3 steam_color : source_color = vec3(0.30, 0.48, 0.86);
uniform float steam_alpha = 0.34;
float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x),
	           mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * 3.4 + vec2(TIME * 0.06, -TIME * 0.12);
	float n = vnoise(p) * 0.6 + vnoise(p * 2.2 - vec2(TIME * 0.08, 0.0)) * 0.4;
	float edge = smoothstep(0.50, 0.12, length(UV - vec2(0.5)));
	ALBEDO = steam_color;
	ALPHA = n * edge * steam_alpha;
}
"""
	var sm = ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("steam_color", Vector3(col.r, col.g, col.b))
	sm.set_shader_parameter("steam_alpha", opacity)
	return sm

func _attach_dof_lens(target_cam: Camera3D) -> void:
	if not target_cam: return
	var q = QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	var mi = MeshInstance3D.new()
	mi.mesh = q
	mi.extra_cull_margin = 16384.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sh = Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_disabled;
uniform sampler2D SCREEN_TEXTURE : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D DEPTH_TEXTURE : hint_depth_texture, filter_nearest;
void vertex() {
	POSITION = vec4(VERTEX.xy, 0.0, 1.0);
}
void fragment() {
	float d = texture(DEPTH_TEXTURE, SCREEN_UV).x;
	vec4 view_pos = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d * 2.0 - 1.0, 1.0);
	view_pos.xyz /= max(view_pos.w, 0.0001);
	float dist = -view_pos.z;
	float coc_norm = clamp((dist - 36.0) / 68.0, 0.0, 1.0);
	float coc = coc_norm * 0.0032;
	vec3 col = vec3(0.0);
	if (coc_norm > 0.02) {
		vec3 acc = texture(SCREEN_TEXTURE, SCREEN_UV).rgb;
		acc += texture(SCREEN_TEXTURE, clamp(SCREEN_UV + vec2( coc,  0.0), vec2(0.002), vec2(0.998))).rgb;
		acc += texture(SCREEN_TEXTURE, clamp(SCREEN_UV + vec2(-coc,  0.0), vec2(0.002), vec2(0.998))).rgb;
		acc += texture(SCREEN_TEXTURE, clamp(SCREEN_UV + vec2( 0.0,  coc * 1.6), vec2(0.002), vec2(0.998))).rgb;
		acc += texture(SCREEN_TEXTURE, clamp(SCREEN_UV + vec2( 0.0, -coc * 1.6), vec2(0.002), vec2(0.998))).rgb;
		acc += texture(SCREEN_TEXTURE, clamp(SCREEN_UV + vec2( coc * 0.7,  coc * 1.1), vec2(0.002), vec2(0.998))).rgb;
		acc += texture(SCREEN_TEXTURE, clamp(SCREEN_UV + vec2(-coc * 0.7, -coc * 1.1), vec2(0.002), vec2(0.998))).rgb;
		col = acc / 7.0;
	}
	ALBEDO = col;
	ALPHA = coc_norm * 0.85;
}
"""
	var sm = ShaderMaterial.new()
	sm.shader = sh
	sm.render_priority = 20
	mi.material_override = sm
	target_cam.add_child(mi)

func _create_stone_pbr(col: Color, bump: float = 0.16, freq: float = 1.8, rough: float = 0.92, use_masonry: bool = false) -> StandardMaterial3D:
	_ensure_procedural_pbr_maps()
	var mat = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = rough
	mat.roughness_texture = cached_stone_rough_noise
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	mat.metallic = 0.0
	mat.uv1_triplanar = true
	mat.uv1_world_triplanar = true
	mat.uv1_scale = Vector3(0.32, 0.32, 0.32)
	if use_masonry:
		mat.albedo_texture = _get_masonry_tex()
	else:
		mat.albedo_texture = cached_stone_albedo_noise
	var noise = FastNoiseLite.new()
	noise.frequency = freq * 0.055
	noise.fractal_octaves = 3
	var n_tex = NoiseTexture2D.new()
	n_tex.width = 192; n_tex.height = 192; n_tex.seamless = true
	n_tex.noise = noise
	n_tex.as_normal_map = true
	n_tex.bump_strength = bump * 6.5
	mat.normal_enabled = true
	mat.normal_scale = 1.35
	mat.normal_texture = n_tex
	return mat

func _make_trishul_banner_tex() -> ImageTexture:
	var w = 128; var h = 256
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 4041
	for y in range(h):
		for x in range(w):
			var tattered = y > 215 and absf(sin(float(x) * 0.16)) * 38.0 + 215.0 < float(y)
			if tattered:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var shade = rng.randf_range(-0.04, 0.03)
			var col = Color(0.38 + shade, 0.05, 0.05, 1.0)
			# Gold Trishul emblem in center
			var cx = 64
			var in_shaft = absf(float(x - cx)) <= 3.0 and y >= 45 and y <= 170
			var in_curve = y >= 48 and y <= 98 and absf(absf(float(x - cx)) - 22.0) <= 3.5 and y >= 74 - int(absf(float(x - cx)) * 0.8)
			var in_tip = absf(float(x - cx)) <= 6.0 and y >= 28 and y <= 48 and absf(float(x - cx)) <= float(y - 26) * 0.35
			if in_shaft or in_curve or in_tip:
				col = Color(0.84, 0.62, 0.24, 1.0)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

func _add_collider_box(parent: Node3D, sz: Vector3, pos: Vector3) -> StaticBody3D:
	var sb = StaticBody3D.new()
	sb.position = pos
	var cs = CollisionShape3D.new()
	var sh = BoxShape3D.new()
	sh.size = sz
	cs.shape = sh
	sb.add_child(cs)
	parent.add_child(sb)
	return sb

func _add_warm_fire_light(parent: Node3D, pos: Vector3, col: Color, energy: float, rng_m: float, phase_off: float) -> void:
	var l = OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng_m
	l.shadow_enabled = false
	l.position = pos
	parent.add_child(l)
	flickering_lights.append({"light": l, "base": energy, "phase": phase_off})

	# Soft Practical Light Halo Glow Sprite
	var h_quad = MeshInstance3D.new()
	var h_qm = QuadMesh.new(); h_qm.size = Vector2(1.45, 1.45)
	h_quad.mesh = h_qm
	h_quad.position = pos
	var hm = StandardMaterial3D.new()
	hm.albedo_texture = _get_halo_tex()
	hm.albedo_color = Color(col.r, col.g, col.b, 0.65)
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hm.no_depth_test = false
	h_quad.material_override = hm
	parent.add_child(h_quad)

# ==============================================================
# 3. BUILD COMPLETE BHANGARH COURTYARD, TEMPLE, WELL, GATE & PALACE
# ==============================================================
func _build_bhangarh_fort_world() -> void:
	var w_root = Node3D.new()
	w_root.name = "BhangarhFortWorld"
	add_child(w_root)

	var mat_stone = _create_stone_pbr(Color(0.56, 0.47, 0.36), 0.18, 1.8, 0.90, true)
	var mat_wall = _create_stone_pbr(Color(0.46, 0.38, 0.29), 0.20, 2.0, 0.92, true)
	var mat_dark_stone = _create_stone_pbr(Color(0.28, 0.24, 0.21), 0.16, 2.0, 0.94, false)
	var mat_flagstone = _create_stone_pbr(Color(0.58, 0.49, 0.38), 0.16, 2.2, 0.86, true)
	var mat_dirt = _create_stone_pbr(Color(0.26, 0.22, 0.19), 0.14, 1.6, 0.96, false)
	var mat_wood = _create_stone_pbr(Color(0.24, 0.15, 0.10), 0.14, 2.2, 0.90, false)
	var mat_canvas = _create_mat(Color(0.38, 0.28, 0.20), 0.94)
	var mat_brass = _create_mat(Color(0.88, 0.68, 0.26), 0.30, 0.85)
	var mat_iron = _create_mat(Color(0.14, 0.14, 0.16), 0.55, 0.78)
	var mat_flame = _create_mat(Color(1.0, 0.62, 0.18), 0.25, 0.0, Color(1.0, 0.54, 0.14), 3.4)
	var mat_puddle = _create_mat(Color(0.16, 0.42, 0.68), 0.06, 0.75, Color(0.12, 0.34, 0.58), 0.35)
	var mat_mist = _create_mat(Color(0.26, 0.44, 0.82), 0.95, 0.0, Color(0.16, 0.32, 0.68), 0.45, 0.16)
	var mat_moss = _create_mat(Color(0.12, 0.16, 0.09), 0.95)
	var mat_forest_fol1 = _create_mat(Color(0.04, 0.08, 0.05), 0.94)
	var mat_forest_fol2 = _create_mat(Color(0.03, 0.06, 0.04), 0.95)

	var rng = RandomNumberGenerator.new()
	rng.seed = 1998

	# --- GROUND, APPROACH ROAD & 5X BIGGER FLAGSTONE BAZAAR + CROSS-LANES ---
	var ground = CSGBox3D.new()
	ground.size = Vector3(290.0, 0.4, 380.0)
	ground.position = Vector3(0.0, -0.2, -80.0)
	ground.material = mat_dirt
	w_root.add_child(ground)
	_add_collider_box(w_root, Vector3(290.0, 1.0, 380.0), Vector3(0.0, -0.5, -80.0))

	# Shared MeshInstance3D builders (low-poly faceted spheres for stylized banyan canopies!)
	var box_mesh_1 = BoxMesh.new(); box_mesh_1.size = Vector3(1.0, 1.0, 1.0)
	var cyl_mesh_1 = CylinderMesh.new(); cyl_mesh_1.top_radius = 0.5; cyl_mesh_1.bottom_radius = 0.5; cyl_mesh_1.height = 1.0
	var sph_mesh_1 = SphereMesh.new(); sph_mesh_1.radius = 1.0; sph_mesh_1.height = 2.0; sph_mesh_1.radial_segments = 8; sph_mesh_1.rings = 4

	# 1. STAGGERED 3D CHUNKY SANDSTONE FLAGSTONES (MultiMesh: 1 Draw Call!)
	var mm_stone_xforms: Array[Transform3D] = []
	var mm_stone_cols: Array[Color] = []
	for zi in range(88):
		var z_c = 27.5 - float(zi) * 2.25
		var row_off = 0.85 if (zi % 2 == 0) else 0.0
		var num_cols = 4 if (zi % 2 == 0) else 5
		for xi in range(num_cols):
			var x_c = (float(xi) - float(num_cols - 1) * 0.5) * 2.05 + rng.randf_range(-0.08, 0.08) + row_off * 0.15
			var sc = Vector3(rng.randf_range(1.68, 1.92), rng.randf_range(0.14, 0.22), rng.randf_range(1.92, 2.15))
			var bs = Basis().rotated(Vector3.UP, deg_to_rad(rng.randf_range(-2.2, 2.2))).scaled(sc)
			mm_stone_xforms.append(Transform3D(bs, Vector3(x_c, sc.y * 0.35 + rng.randf_range(-0.02, 0.02), z_c)))
			var v = rng.randf_range(-0.08, 0.07)
			mm_stone_cols.append(Color(0.58 + v, 0.49 + v, 0.38 + v))

	# Inner Courtyard Flagstone Spine (beyond Gate Z = -168 .. -204)
	for zi in range(16):
		var z_c = -168.5 - float(zi) * 2.25
		for xi in range(-2, 3):
			var sc = Vector3(rng.randf_range(1.70, 1.95), 0.18, rng.randf_range(1.92, 2.12))
			var bs = Basis().rotated(Vector3.UP, deg_to_rad(rng.randf_range(-2.0, 2.0))).scaled(sc)
			mm_stone_xforms.append(Transform3D(bs, Vector3(float(xi) * 2.0, 0.06, z_c)))
			var v = rng.randf_range(-0.07, 0.06)
			mm_stone_cols.append(Color(0.56 + v, 0.47 + v, 0.37 + v))

	# 3 East-West Ruined Stone Cross-Lanes connecting West & East Quarters!
	for lane_z in [-36.0, -92.0, -140.0]:
		for xi in range(-24, 25):
			if absf(float(xi) * 2.1) < 5.2: continue
			for zi_off in [-2.0, 0.0, 2.0]:
				var sc = Vector3(rng.randf_range(1.80, 2.02), 0.16, rng.randf_range(1.75, 1.95))
				var bs = Basis().rotated(Vector3.UP, deg_to_rad(rng.randf_range(-3.0, 3.0))).scaled(sc)
				mm_stone_xforms.append(Transform3D(bs, Vector3(float(xi) * 2.1, 0.05, lane_z + zi_off)))
				var v = rng.randf_range(-0.07, 0.06)
				mm_stone_cols.append(Color(0.54 + v, 0.45 + v, 0.35 + v))

	# Jagged Stacked-Block Ruined Low Walls lining Bazaar Road & Courtyard!
	for sx in [-1.0, 1.0]:
		for wi in range(52):
			var bz = 24.0 - float(wi) * 3.55
			if absf(bz + 36.0) < 4.8 or absf(bz + 92.0) < 4.8 or absf(bz + 140.0) < 4.8:
				continue
			if sx > 0.0 and bz > -3.0 and bz < 12.0: continue # Open for glowing Stepwell Kund!
			if sx < 0.0 and bz > -8.0 and bz < 5.0: continue  # Open for Left Temple steps!
			var courses = rng.randi_range(1, 5)
			for ci in range(courses):
				var bx = sx * (5.9 + rng.randf_range(-0.18, 0.18))
				var sc = Vector3(rng.randf_range(0.85, 1.15), 0.52, rng.randf_range(1.65, 2.55))
				var bs = Basis().rotated(Vector3.UP, deg_to_rad(rng.randf_range(-4.0, 4.0))).scaled(sc)
				mm_stone_xforms.append(Transform3D(bs, Vector3(bx, 0.26 + float(ci) * 0.50, bz)))
				var v = rng.randf_range(-0.09, 0.07)
				mm_stone_cols.append(Color(0.50 + v, 0.42 + v, 0.33 + v))

	var mm_stone_res = MultiMesh.new()
	mm_stone_res.transform_format = MultiMesh.TRANSFORM_3D
	mm_stone_res.use_colors = true
	mm_stone_res.mesh = box_mesh_1
	mm_stone_res.instance_count = mm_stone_xforms.size()
	for i in range(mm_stone_xforms.size()):
		mm_stone_res.set_instance_transform(i, mm_stone_xforms[i])
		mm_stone_res.set_instance_color(i, mm_stone_cols[i])
	var mm_stone_inst = MultiMeshInstance3D.new()
	mm_stone_inst.multimesh = mm_stone_res
	_ensure_procedural_pbr_maps()
	var mat_mm_stone = StandardMaterial3D.new()
	mat_mm_stone.vertex_color_use_as_albedo = true
	mat_mm_stone.albedo_texture = cached_stone_albedo_noise
	mat_mm_stone.roughness = 0.88
	mat_mm_stone.roughness_texture = cached_stone_rough_noise
	mat_mm_stone.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	mat_mm_stone.normal_enabled = true
	mat_mm_stone.normal_scale = 1.65
	mat_mm_stone.normal_texture = cached_stone_normal_noise
	mat_mm_stone.uv1_triplanar = true
	mat_mm_stone.uv1_world_triplanar = true
	mat_mm_stone.uv1_scale = Vector3(0.42, 0.42, 0.42)
	mm_stone_inst.material_override = mat_mm_stone
	w_root.add_child(mm_stone_inst)

	# 1b. INSTANCE SCATTERING: 1,200 Pebbles, Crumbled Bricks & Stone Chips along Edges!
	var mm_pebble_res = MultiMesh.new()
	mm_pebble_res.transform_format = MultiMesh.TRANSFORM_3D
	mm_pebble_res.use_colors = true
	mm_pebble_res.mesh = sph_mesh_1
	var mm_pebble_xforms: Array[Transform3D] = []
	var mm_pebble_cols: Array[Color] = []
	for pi in range(1200):
		var px = rng.randf_range(-44.0, 44.0)
		var pz = rng.randf_range(-198.0, 26.0)
		if absf(px) < 4.3 and rng.randf() < 0.78:
			px = (1.0 if px >= 0.0 else -1.0) * rng.randf_range(4.3, 9.2)
		var sc = Vector3(rng.randf_range(0.08, 0.28), rng.randf_range(0.05, 0.16), rng.randf_range(0.08, 0.28))
		var bs = Basis().rotated(Vector3.UP, rng.randf_range(0.0, TAU)).rotated(Vector3.RIGHT, rng.randf_range(-0.3, 0.3)).scaled(sc)
		mm_pebble_xforms.append(Transform3D(bs, Vector3(px, sc.y * 0.45, pz)))
		var pv = rng.randf_range(-0.10, 0.08)
		mm_pebble_cols.append(Color(0.46 + pv, 0.39 + pv, 0.32 + pv))
	mm_pebble_res.instance_count = mm_pebble_xforms.size()
	for i in range(mm_pebble_xforms.size()):
		mm_pebble_res.set_instance_transform(i, mm_pebble_xforms[i])
		mm_pebble_res.set_instance_color(i, mm_pebble_cols[i])
	var mm_pebble_inst = MultiMeshInstance3D.new()
	mm_pebble_inst.multimesh = mm_pebble_res
	mm_pebble_inst.material_override = mat_mm_stone
	w_root.add_child(mm_pebble_inst)

	# 2. DESERT GRASS TUFTS SPROUTING BETWEEN STONE SEAMS & COURTYARD (MultiMesh + Wind Sway!)
	var grass_mesh = BoxMesh.new(); grass_mesh.size = Vector3(0.055, 0.48, 0.055)
	var mm_grass_res = MultiMesh.new()
	mm_grass_res.transform_format = MultiMesh.TRANSFORM_3D
	mm_grass_res.use_colors = true
	mm_grass_res.mesh = grass_mesh
	var mm_grass_xforms: Array[Transform3D] = []
	var mm_grass_cols: Array[Color] = []
	for gi in range(1400):
		var gx = rng.randf_range(-46.0, 46.0)
		var gz = rng.randf_range(-198.0, 26.0)
		if absf(gx) < 4.6 and rng.randf() < 0.72:
			gx = (1.0 if gx >= 0.0 else -1.0) * rng.randf_range(4.4, 7.8)
		var g_h = rng.randf_range(0.65, 1.45)
		var bs = Basis().rotated(Vector3.UP, rng.randf_range(0.0, TAU)).rotated(Vector3.RIGHT, rng.randf_range(-0.30, 0.30)).scaled(Vector3(1.0, g_h, 1.0))
		mm_grass_xforms.append(Transform3D(bs, Vector3(gx, 0.18 * g_h, gz)))
		var gv = rng.randf_range(-0.06, 0.06)
		mm_grass_cols.append(Color(0.27 + gv, 0.24 + gv, 0.15 + gv))
	mm_grass_res.instance_count = mm_grass_xforms.size()
	for i in range(mm_grass_xforms.size()):
		mm_grass_res.set_instance_transform(i, mm_grass_xforms[i])
		mm_grass_res.set_instance_color(i, mm_grass_cols[i])
	var mm_grass_inst = MultiMeshInstance3D.new()
	mm_grass_inst.multimesh = mm_grass_res
	var grass_sh = Shader.new()
	grass_sh.code = """
shader_type spatial;
render_mode cull_disabled;
void vertex() {
	float h = clamp(VERTEX.y + 0.24, 0.0, 0.6);
	vec3 wpos = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	VERTEX.x += sin(TIME * 2.2 + wpos.x * 0.7 + wpos.z * 0.5) * 0.14 * h;
	VERTEX.z += cos(TIME * 1.7 + wpos.z * 0.6) * 0.08 * h;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.92;
}
"""
	var mat_grass = ShaderMaterial.new()
	mat_grass.shader = grass_sh
	mm_grass_inst.material_override = mat_grass
	w_root.add_child(mm_grass_inst)

	# 3. RIGHT COURTYARD STEPWELL POOL (KUND) WITH UNDERWATER STEPS & REAL SCREEN-SPACE WATER REFRACTION!
	var kund = Node3D.new()
	kund.position = Vector3(10.0, 0.0, 4.5)
	w_root.add_child(kund)
	_add_collider_box(kund, Vector3(7.4, 1.2, 9.6), Vector3(0.0, 0.6, 0.0))
	for kx in [-3.4, 3.4]:
		var kw = MeshInstance3D.new(); kw.mesh = box_mesh_1
		kw.scale = Vector3(0.75, 0.68, 9.8); kw.position = Vector3(kx, 0.34, 0.0); kw.material_override = mat_stone
		kund.add_child(kw)
	for kz in [-4.5, 4.5]:
		var kw = MeshInstance3D.new(); kw.mesh = box_mesh_1
		kw.scale = Vector3(7.5, 0.68, 0.75); kw.position = Vector3(0.0, 0.34, kz); kw.material_override = mat_stone
		kund.add_child(kw)
	# Underwater Sandstone Floor & Stepped Ghats visible refracting through Water!
	var kund_bed = MeshInstance3D.new(); kund_bed.mesh = box_mesh_1
	kund_bed.scale = Vector3(6.2, 0.08, 8.4); kund_bed.position = Vector3(0.0, 0.04, 0.0)
	kund_bed.material_override = _create_stone_pbr(Color(0.24, 0.36, 0.42), 0.16, 2.4, 0.75, true)
	kund.add_child(kund_bed)
	for st_k in range(3):
		var u_step = MeshInstance3D.new(); u_step.mesh = box_mesh_1
		u_step.scale = Vector3(5.8, 0.12, 1.1); u_step.position = Vector3(0.0, 0.12 + float(st_k) * 0.08, -3.4 + float(st_k) * 0.85)
		u_step.material_override = mat_stone
		kund.add_child(u_step)
	var kund_water = MeshInstance3D.new()
	var kw_quad = QuadMesh.new(); kw_quad.size = Vector2(6.2, 8.4)
	kund_water.mesh = kw_quad
	kund_water.position = Vector3(0.0, 0.36, 0.0)
	kund_water.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	kund_water.material_override = _make_water_refraction_mat(Color(0.14, 0.54, 0.88))
	kund.add_child(kund_water)
	var kund_light = OmniLight3D.new()
	kund_light.light_color = Color(0.24, 0.70, 1.0)
	kund_light.light_energy = 1.75
	kund_light.omni_range = 11.5
	kund_light.shadow_enabled = false
	kund_light.position = Vector3(0.0, 1.35, 0.0)
	kund.add_child(kund_light)

	# Volumetric Steam Clouds rising off Kund Water & drifting across Courtyard Stones!
	var mat_steam_blue = _make_volumetric_steam_mat(Color(0.28, 0.52, 0.88), 0.36)
	var mat_steam_mist = _make_volumetric_steam_mat(Color(0.22, 0.32, 0.58), 0.28)
	for st_i in range(4):
		var sm_p = MeshInstance3D.new()
		var sm_q = QuadMesh.new(); sm_q.size = Vector2(6.5, 4.2)
		sm_p.mesh = sm_q
		sm_p.position = Vector3(10.0 + sin(float(st_i)) * 1.4, 1.15 + float(st_i) * 0.25, 1.5 + float(st_i) * 2.0)
		sm_p.rotation_degrees = Vector3(0.0, float(st_i) * 28.0, 0.0)
		sm_p.material_override = mat_steam_blue
		w_root.add_child(sm_p)
	for mp_i in range(18):
		var g_steam = MeshInstance3D.new()
		var gs_q = QuadMesh.new(); gs_q.size = Vector2(12.0, 4.6)
		g_steam.mesh = gs_q
		g_steam.position = Vector3(sin(float(mp_i) * 1.7) * 8.5, 1.35, 16.0 - float(mp_i) * 10.5)
		g_steam.rotation_degrees = Vector3(0.0, float(mp_i) * 35.0, 0.0)
		g_steam.material_override = mat_steam_mist
		w_root.add_child(g_steam)

	# 4. WARM AMBER PRACTICAL PATH TORCHERES ALONG AVENUE (Warm vs Indigo Contrast!)
	for t_z in [18.0, 2.0, -24.0, -64.0, -104.0, -136.0, -156.0]:
		for sx in [-1.0, 1.0]:
			var tor = Node3D.new()
			tor.position = Vector3(sx * 5.05, 0.0, t_z)
			w_root.add_child(tor)
			var t_post = MeshInstance3D.new(); t_post.mesh = cyl_mesh_1
			t_post.scale = Vector3(0.20, 2.35, 0.20); t_post.position = Vector3(0.0, 1.18, 0.0); t_post.material_override = mat_iron
			tor.add_child(t_post)
			var t_bowl = MeshInstance3D.new(); t_bowl.mesh = cyl_mesh_1
			t_bowl.scale = Vector3(0.55, 0.26, 0.55); t_bowl.position = Vector3(0.0, 2.32, 0.0); t_bowl.material_override = mat_stone
			tor.add_child(t_bowl)
			var t_orb = MeshInstance3D.new(); t_orb.mesh = sph_mesh_1
			t_orb.scale = Vector3(0.22, 0.30, 0.22); t_orb.position = Vector3(0.0, 2.62, 0.0); t_orb.material_override = mat_flame
			tor.add_child(t_orb)
			if int(t_z) % 4 == 0 or t_z <= -136.0:
				_add_warm_fire_light(tor, Vector3(0.0, 2.75, 0.0), Color(1.0, 0.58, 0.20), 1.65, 9.5, absf(t_z) * 0.1 + sx)

	# Damp moonlit puddles along the bazaar avenue with Screen-Space Water Refraction!
	var mat_puddle_ref = _make_water_refraction_mat(Color(0.08, 0.16, 0.28))
	for p_pos in [Vector3(0.9, 0.09, 4.2), Vector3(-1.4, 0.09, -56.0), Vector3(1.2, 0.09, -118.0)]:
		var puddle = MeshInstance3D.new()
		var pq_m = QuadMesh.new(); pq_m.size = Vector2(3.6, 4.4)
		puddle.mesh = pq_m
		puddle.position = p_pos
		puddle.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		puddle.material_override = mat_puddle_ref
		w_root.add_child(puddle)

	# 5x Bigger Boundary Colliders (X = +/-55.5, Z = -175..+52)
	_add_collider_box(w_root, Vector3(36.0, 4.0, 1.5), Vector3(0.0, 2.0, 52.0))
	_add_collider_box(w_root, Vector3(1.5, 8.0, 210.0), Vector3(-55.5, 4.0, -68.0))
	_add_collider_box(w_root, Vector3(1.5, 8.0, 210.0), Vector3(55.5, 4.0, -68.0))
	# Southern perimeter walls flanking the approach road opening (X from +/-12 to +/-55.5 at Z=+27)
	for sx in [-1.0, 1.0]:
		_add_collider_box(w_root, Vector3(44.0, 6.0, 1.8), Vector3(sx * 34.0, 3.0, 27.5))
		for si in range(6):
			var sw_box = MeshInstance3D.new()
			sw_box.mesh = box_mesh_1
			var sh_h = rng.randf_range(2.2, 4.2)
			sw_box.scale = Vector3(6.8, sh_h, 1.1)
			sw_box.position = Vector3(sx * (15.5 + float(si) * 6.9), sh_h * 0.5, 27.5)
			sw_box.material_override = mat_wall
			w_root.add_child(sw_box)

	# Overgrown Outer Fortification Stone Walls along X = +/-54.8 (Z = +26 to -165)
	for sx in [-1.0, 1.0]:
		for wi in range(28):
			var bz = 24.0 - float(wi) * 6.8
			var bwall = MeshInstance3D.new()
			bwall.mesh = box_mesh_1
			var bh = rng.randf_range(2.2, 5.2)
			bwall.scale = Vector3(1.1, bh, 6.2)
			bwall.position = Vector3(sx * 54.8, bh * 0.5, bz)
			bwall.material_override = mat_wall
			w_root.add_child(bwall)

	# INCOMING APPROACH ROAD WE DROVE IN ON (Z = +28 down to +96, curving through forest!)
	var mat_asphalt = _create_stone_pbr(Color(0.07, 0.07, 0.085), 0.16, 2.8, 0.90)
	var mat_dash = _create_mat(Color(0.62, 0.50, 0.18), 0.78)
	var mat_edge = _create_mat(Color(0.55, 0.55, 0.58), 0.80)
	for ri in range(10):
		var z0 = 28.0 + float(ri) * 7.0
		var z1 = z0 + 7.0
		var zc = (z0 + z1) * 0.5
		var x0 = 0.0 if z0 < 48.0 else pow((z0 - 48.0) * 0.14, 2.0) * 2.5
		var x1 = 0.0 if z1 < 48.0 else pow((z1 - 48.0) * 0.14, 2.0) * 2.5
		var xc = (x0 + x1) * 0.5
		var r_ang = atan2(x1 - x0, z1 - z0)
		var r_seg = Node3D.new()
		r_seg.position = Vector3(xc, 0.0, zc)
		r_seg.rotation.y = r_ang
		w_root.add_child(r_seg)

		var a_box = MeshInstance3D.new()
		a_box.mesh = box_mesh_1; a_box.scale = Vector3(9.0, 0.08, 7.6); a_box.position = Vector3(0.0, 0.02, 0.0); a_box.material_override = mat_asphalt
		r_seg.add_child(a_box)
		var rd_dash = MeshInstance3D.new()
		rd_dash.mesh = box_mesh_1; rd_dash.scale = Vector3(0.16, 0.02, 3.2); rd_dash.position = Vector3(0.0, 0.065, 0.0); rd_dash.material_override = mat_dash
		r_seg.add_child(rd_dash)
		for side in [-1.0, 1.0]:
			var ed = MeshInstance3D.new()
			ed.mesh = box_mesh_1; ed.scale = Vector3(0.14, 0.02, 7.4); ed.position = Vector3(side * 4.1, 0.065, 0.0); ed.material_override = mat_edge
			r_seg.add_child(ed)

	# RESCUE SUV ARRIVING ON APPROACH ROAD (Starts at Z=56 -> Brakes to a stop at Z=31.6!)
	suv_root = _build_parked_suv(mat_iron)
	suv_root.position = Vector3(2.9, 0.06, 56.0)
	suv_root.rotation_degrees = Vector3(0.0, 0.0, 0.0)
	w_root.add_child(suv_root)
	_add_collider_box(w_root, Vector3(2.2, 2.0, 4.8), Vector3(2.9, 1.0, 31.6))

	# MASSIVE SURROUNDING HAUNTED ARAVALLI FOREST (320+ Shared-Mesh Trees on All 4 Sides!)
	for ti in range(320):
		var tx: float
		var tz: float
		if ti < 105:
			tx = -rng.randf_range(57.0, 118.0)
			tz = rng.randf_range(-190.0, 88.0)
		elif ti < 210:
			tx = rng.randf_range(57.0, 118.0)
			tz = rng.randf_range(-190.0, 88.0)
		elif ti < 265:
			var r_z = rng.randf_range(31.0, 96.0)
			var r_cx = 0.0 if r_z < 48.0 else pow((r_z - 48.0) * 0.14, 2.0) * 2.5
			var s_sign = -1.0 if ti % 2 == 0 else 1.0
			tx = r_cx + s_sign * rng.randf_range(6.8, 52.0)
			tz = r_z
		else:
			tx = rng.randf_range(-110.0, 110.0)
			tz = rng.randf_range(-225.0, -172.0)
			if absf(tx) < 12.0:
				tx += 22.0 if tx >= 0.0 else -22.0

		var ty = 0.0 if tz > -172.0 else clampf((-tz - 172.0) * 0.38, 0.0, 22.0)
		var th = rng.randf_range(7.5, 15.5)
		var tr = rng.randf_range(0.50, 0.92)
		var tree_root = Node3D.new()
		tree_root.position = Vector3(tx, ty, tz)
		w_root.add_child(tree_root)

		var trunk = MeshInstance3D.new()
		trunk.mesh = cyl_mesh_1; trunk.scale = Vector3(tr, th, tr)
		trunk.position = Vector3(0.0, th * 0.48, 0.0); trunk.material_override = mat_wood
		tree_root.add_child(trunk)

		for bi in range(2):
			var br = MeshInstance3D.new()
			br.mesh = cyl_mesh_1; br.scale = Vector3(tr * 0.48, th * 0.44, tr * 0.48)
			br.position = Vector3((-1.0 if bi == 0 else 1.0) * 1.1, th * 0.72, 0.0)
			br.rotation_degrees = Vector3(rng.randf_range(-12, 12), rng.randf_range(0, 180), (-36.0 if bi == 0 else 36.0))
			br.material_override = mat_wood
			tree_root.add_child(br)

		var cr = rng.randf_range(2.3, 4.0)
		var canopy = MeshInstance3D.new()
		canopy.mesh = sph_mesh_1; canopy.scale = Vector3(cr * 1.25, cr * 0.88, cr * 1.25)
		canopy.position = Vector3(0.0, th * 0.88, 0.0)
		canopy.material_override = mat_forest_fol1 if ti % 2 == 0 else mat_forest_fol2
		tree_root.add_child(canopy)

	# Scattered Jungle Boulders, Rubble Heaps & Ruined Broken Pillars across the 5x Ground!
	for bi in range(135):
		var bx = rng.randf_range(-52.0, 52.0)
		var bz = rng.randf_range(-158.0, 74.0)
		var road_cx = 0.0 if bz < 48.0 else pow((bz - 48.0) * 0.14, 2.0) * 2.5
		if (bz > 26.0 and absf(bx - road_cx) < 6.0) or (bz <= 26.0 and absf(bx) < 6.5):
			continue
		var boulder = MeshInstance3D.new()
		boulder.mesh = sph_mesh_1
		boulder.scale = Vector3(rng.randf_range(0.65, 1.85), rng.randf_range(0.45, 0.95), rng.randf_range(0.65, 1.85))
		boulder.position = Vector3(bx, 0.25, bz)
		boulder.material_override = mat_dark_stone if bi % 2 == 0 else mat_moss
		w_root.add_child(boulder)

	# Foreground low ruined brick walls + earthen pots (matching bottom foreground)
	for side in [-1.0, 1.0]:
		var rw = CSGBox3D.new()
		rw.size = Vector3(4.2, 1.05, 0.8)
		rw.position = Vector3(side * 4.8, 0.52, 23.0)
		rw.material = mat_wall
		w_root.add_child(rw)
		_add_collider_box(w_root, Vector3(4.2, 2.0, 0.8), Vector3(side * 4.8, 1.0, 23.0))

	# --- LEFT FOREGROUND PILLARED PORTICO + HANGING LANTERN + TRISHUL BANNER ---
	var fg_port = Node3D.new()
	fg_port.position = Vector3(-5.8, 0.0, 19.2)
	w_root.add_child(fg_port)

	var fp_base = CSGBox3D.new()
	fp_base.size = Vector3(3.6, 0.45, 4.6)
	fp_base.position = Vector3(0.0, 0.22, 0.0)
	fp_base.material = mat_stone
	fg_port.add_child(fp_base)
	_add_collider_box(fg_port, Vector3(3.6, 4.0, 4.6), Vector3(0.0, 2.0, 0.0))

	for pz in [-1.6, 1.6]:
		var pil = CSGCylinder3D.new()
		pil.radius = 0.26; pil.height = 3.1
		pil.position = Vector3(1.3, 1.95, pz)
		pil.material = mat_stone
		fg_port.add_child(pil)
		var cap = CSGBox3D.new()
		cap.size = Vector3(0.76, 0.28, 0.76)
		cap.position = Vector3(1.3, 3.45, pz)
		cap.material = mat_stone
		fg_port.add_child(cap)

	var fp_roof = CSGBox3D.new()
	fp_roof.size = Vector3(4.2, 0.45, 5.2)
	fp_roof.position = Vector3(0.2, 3.78, 0.0)
	fp_roof.material = mat_stone
	fg_port.add_child(fp_roof)

	# Hanging unlit iron lantern
	var l_chain = CSGCylinder3D.new()
	l_chain.radius = 0.02; l_chain.height = 0.75
	l_chain.position = Vector3(1.5, 3.20, 0.5)
	l_chain.material = mat_iron
	fg_port.add_child(l_chain)
	var lan_glow = CSGBox3D.new()
	lan_glow.size = Vector3(0.22, 0.30, 0.22)
	lan_glow.position = Vector3(1.5, 2.75, 0.5)
	lan_glow.material = mat_iron
	fg_port.add_child(lan_glow)

	# Hanging crimson Trishul Banner
	var mat_ban = StandardMaterial3D.new()
	mat_ban.albedo_texture = _make_trishul_banner_tex()
	mat_ban.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat_ban.cull_mode = BaseMaterial3D.CULL_DISABLED
	var ban_mesh = MeshInstance3D.new()
	var pq = QuadMesh.new(); pq.size = Vector2(1.05, 2.15)
	ban_mesh.mesh = pq
	ban_mesh.position = Vector3(1.72, 2.35, -0.65)
	ban_mesh.rotation_degrees = Vector3(0.0, 32.0, 0.0)
	ban_mesh.material_override = mat_ban
	fg_port.add_child(ban_mesh)

	# --- LEFT CARVED HINDU TEMPLE (MANDAP + SHIKHARA SPIRE + BELL) ---
	var temple = Node3D.new()
	temple.position = Vector3(-10.5, 0.0, -2.0)
	w_root.add_child(temple)

	var t_plinth = CSGBox3D.new()
	t_plinth.size = Vector3(7.6, 1.25, 8.4)
	t_plinth.position = Vector3(0.0, 0.62, 0.0)
	t_plinth.material = mat_stone
	temple.add_child(t_plinth)
	_add_collider_box(temple, Vector3(7.4, 6.0, 8.2), Vector3(0.0, 3.0, 0.0))

	# Front carved stone staircase facing East (+X toward courtyard)
	for si in range(5):
		var st = CSGBox3D.new()
		st.size = Vector3(0.55, 0.25, 3.4)
		st.position = Vector3(4.0 + float(4 - si) * 0.42, 0.12 + float(si) * 0.25, 0.0)
		st.material = mat_stone
		temple.add_child(st)

	# 8 Mandap Pillars + Roof
	for px in [-2.6, 0.0, 2.8]:
		for pz in [-3.1, 3.1]:
			var tp = CSGCylinder3D.new()
			tp.radius = 0.24; tp.height = 3.2
			tp.position = Vector3(px, 2.85, pz)
			tp.material = mat_stone
			temple.add_child(tp)
	for pz in [-1.2, 1.2]:
		var tp_f = CSGCylinder3D.new()
		tp_f.radius = 0.22; tp_f.height = 3.2
		tp_f.position = Vector3(2.8, 2.85, pz)
		tp_f.material = mat_stone
		temple.add_child(tp_f)

	var t_eave = CSGBox3D.new()
	t_eave.size = Vector3(7.8, 0.45, 8.2)
	t_eave.position = Vector3(0.0, 4.55, 0.0)
	t_eave.material = mat_stone
	temple.add_child(t_eave)

	# Stepped Carved Shikhara Spire + Golden Kalash (11 Tapered Masonry Tiers!)
	for sh_i in range(11):
		var f = float(sh_i) / 11.0
		var tier = CSGBox3D.new()
		var tw = lerpf(5.4, 1.0, f)
		tier.size = Vector3(tw, 0.56, tw)
		tier.position = Vector3(-0.8, 5.0 + float(sh_i) * 0.54, 0.0)
		tier.material = mat_stone if sh_i % 2 == 0 else mat_wall
		temple.add_child(tier)

	var kalash = CSGSphere3D.new()
	kalash.radius = 0.45
	kalash.position = Vector3(-0.8, 11.2, 0.0)
	kalash.material = mat_brass
	temple.add_child(kalash)

	# Hanging Temple Brass Bell (Interactive!)
	bell_pivot = Node3D.new()
	bell_pivot.position = Vector3(2.4, 4.2, 0.0)
	temple.add_child(bell_pivot)
	var b_rope = CSGCylinder3D.new()
	b_rope.radius = 0.025; b_rope.height = 0.8
	b_rope.position = Vector3(0.0, -0.4, 0.0)
	b_rope.material = mat_iron
	bell_pivot.add_child(b_rope)
	var bell_cone = CSGCylinder3D.new()
	bell_cone.radius = 0.24; bell_cone.height = 0.38; bell_cone.cone = true
	bell_cone.position = Vector3(0.0, -0.9, 0.0)
	bell_cone.material = mat_brass
	bell_pivot.add_child(bell_cone)

	# --- RIGHT CIRCULAR STONE WELL (KUAN) + HANGING PULLEY ---
	var well = Node3D.new()
	well.position = Vector3(5.4, 0.0, 12.5)
	w_root.add_child(well)

	var w_ring = CSGCylinder3D.new()
	w_ring.radius = 1.65; w_ring.height = 1.05
	w_ring.position = Vector3(0.0, 0.52, 0.0)
	w_ring.material = mat_stone
	well.add_child(w_ring)
	var w_hole = CSGCylinder3D.new()
	w_hole.radius = 1.22; w_hole.height = 0.90
	w_hole.position = Vector3(0.0, 0.62, 0.0)
	w_hole.material = _create_mat(Color(0.02, 0.02, 0.03), 0.95)
	well.add_child(w_hole)
	_add_collider_box(well, Vector3(3.4, 2.0, 3.4), Vector3(0.0, 1.0, 0.0))

	for wx in [-1.55, 1.55]:
		var wp = CSGBox3D.new()
		wp.size = Vector3(0.18, 2.8, 0.18)
		wp.position = Vector3(wx, 1.4, 0.0)
		wp.material = mat_wood
		well.add_child(wp)
	var w_beam = CSGBox3D.new()
	w_beam.size = Vector3(3.6, 0.18, 0.22)
	w_beam.position = Vector3(0.0, 2.72, 0.0)
	w_beam.material = mat_wood
	well.add_child(w_beam)
	var w_bucket = CSGCylinder3D.new()
	w_bucket.radius = 0.22; w_bucket.height = 0.32
	w_bucket.position = Vector3(0.0, 1.75, 0.0)
	w_bucket.material = mat_iron
	well.add_child(w_bucket)

	# Cold unlit rusted iron brazier near Well (no fire light in abandoned fort!)
	var br_well = CSGCylinder3D.new()
	br_well.radius = 0.36; br_well.height = 1.15
	br_well.position = Vector3(2.3, 0.58, -1.8)
	br_well.material = mat_iron
	well.add_child(br_well)
	var br_fire = CSGSphere3D.new()
	br_fire.radius = 0.25
	br_fire.position = Vector3(2.3, 1.20, -1.8)
	br_fire.material = mat_flame
	well.add_child(br_fire)

	# --- TWO-STORY RUINED BAZAAR HAVELIS ALONG 190M JOHARI BAZAAR (With Cross-Lane Gaps!) ---
	var haveli_specs = [
		[-12.2, -16.0, 0.0],
		[-12.2, -52.0, 0.0], [-12.2, -64.0, 0.0], [-12.2, -76.0, 0.0],
		[-12.2, -108.0, 0.0], [-12.2, -120.0, 0.0], [-12.2, -130.0, 0.0],
		[-12.2, -153.0, 0.0],
		[12.2, 15.0, PI], [12.2, 2.0, PI], [12.2, -12.0, PI], [12.2, -24.0, PI],
		[12.2, -52.0, PI], [12.2, -64.0, PI], [12.2, -76.0, PI],
		[12.2, -108.0, PI], [12.2, -120.0, PI], [12.2, -130.0, PI],
		[12.2, -153.0, PI]
	]
	for hs in haveli_specs:
		var hav = Node3D.new()
		hav.position = Vector3(hs[0], 0.0, hs[1])
		hav.rotation.y = hs[2]
		w_root.add_child(hav)
		_add_collider_box(hav, Vector3(6.8, 6.0, 10.6), Vector3(-1.2, 3.0, 0.0))

		# Solid raised stone plinth & dark interior floor
		var plinth = MeshInstance3D.new(); plinth.mesh = box_mesh_1
		plinth.scale = Vector3(6.8, 0.36, 10.6); plinth.position = Vector3(-1.1, 0.18, 0.0); plinth.material_override = mat_dark_stone
		hav.add_child(plinth)

		# Solid Back Wall (full height ground + upper ruined wall)
		var g_back = MeshInstance3D.new(); g_back.mesh = box_mesh_1
		g_back.scale = Vector3(0.75, 4.0, 10.6); g_back.position = Vector3(-4.1, 2.0, 0.0); g_back.material_override = mat_wall
		hav.add_child(g_back)

		# Solid Left & Right Enclosing Masonry Side Walls (NOT an open table!)
		for sz in [-4.95, 4.95]:
			var s_wall = MeshInstance3D.new(); s_wall.mesh = box_mesh_1
			s_wall.scale = Vector3(6.4, 4.0, 0.70); s_wall.position = Vector3(-1.1, 2.0, sz); s_wall.material_override = mat_wall
			hav.add_child(s_wall)
			var up_sw = MeshInstance3D.new(); up_sw.mesh = box_mesh_1
			up_sw.scale = Vector3(5.6, rng.randf_range(1.4, 2.4), 0.65); up_sw.position = Vector3(-1.5, 4.1 + up_sw.scale.y * 0.5, sz); up_sw.material_override = mat_wall
			hav.add_child(up_sw)

		# Front Masonry Facade: solid corner walls, center divider wall, door/window lintels & window waist wall
		for pz in [-4.6, -1.7, 1.7, 4.6]:
			var h_pier = MeshInstance3D.new(); h_pier.mesh = box_mesh_1
			h_pier.scale = Vector3(0.75, 3.9, 1.35); h_pier.position = Vector3(2.0, 1.95, pz); h_pier.material_override = mat_wall
			hav.add_child(h_pier)
		# Continuous front lintel header above shop doorways & windows (y = 2.65 to 3.95)
		var f_lintel = MeshInstance3D.new(); f_lintel.mesh = box_mesh_1
		f_lintel.scale = Vector3(0.78, 1.25, 10.6); f_lintel.position = Vector3(2.0, 3.30, 0.0); f_lintel.material_override = mat_stone
		hav.add_child(f_lintel)
		# Solid lower waist walls inside side window bays (leaving center doorway open!)
		for wz in [-3.15, 3.15]:
			var sill = MeshInstance3D.new(); sill.mesh = box_mesh_1
			sill.scale = Vector3(0.70, 1.15, 1.95); sill.position = Vector3(2.0, 0.58, wz); sill.material_override = mat_wall
			hav.add_child(sill)

		# 2nd-Story Mid Ledge + Enclosed Crumbling Upper Parapet + Partial Rear Roof Slab
		var mid_ledge = MeshInstance3D.new(); mid_ledge.mesh = box_mesh_1
		mid_ledge.scale = Vector3(6.9, 0.42, 10.7); mid_ledge.position = Vector3(-1.1, 4.0, 0.0); mid_ledge.material_override = mat_stone
		hav.add_child(mid_ledge)

		var up_back = MeshInstance3D.new(); up_back.mesh = box_mesh_1
		up_back.scale = Vector3(0.75, 2.8, 10.6); up_back.position = Vector3(-4.1, 5.5, 0.0); up_back.material_override = mat_wall
		hav.add_child(up_back)

		# Jagged ruined 2nd-floor front parapet wall sections
		for uz in [-3.6, 0.0, 3.6]:
			var uh = rng.randf_range(1.2, 2.4)
			var up_col = MeshInstance3D.new(); up_col.mesh = box_mesh_1
			up_col.scale = Vector3(0.68, uh, 2.8); up_col.position = Vector3(1.9, 4.2 + uh * 0.5, uz); up_col.material_override = mat_wall
			hav.add_child(up_col)

		# Partial collapsed rear roof slab covering back 45% of 2nd story
		var half_roof = MeshInstance3D.new(); half_roof.mesh = box_mesh_1
		half_roof.scale = Vector3(3.1, 0.28, 10.4); half_roof.position = Vector3(-2.7, 6.85, 0.0); half_roof.material_override = mat_stone
		hav.add_child(half_roof)

		for ri in range(4):
			var raft = MeshInstance3D.new(); raft.mesh = box_mesh_1
			raft.scale = Vector3(5.6, 0.16, 0.18); raft.position = Vector3(-1.0, 6.7, -3.5 + float(ri) * 2.3)
			raft.rotation_degrees = Vector3(0.0, rng.randf_range(-6.0, 6.0), rng.randf_range(-8.0, 5.0)); raft.material_override = mat_wood
			hav.add_child(raft)

	# ==============================================================
	# NEW KHANDAR DISTRICTS (WEST & EAST QUARTERS — 5X BIGGER RUINED CITY!)
	# ==============================================================
	# 1. WEST GUARD BARRACKS & COLLAPSED ARCADE (-35, -5)
	_build_ruined_compound(w_root, box_mesh_1, mat_stone, mat_wall, mat_wood, Vector3(-35.0, 0.0, -5.0), 16.0, 22.0, 2, rng)

	# 2. WEST NACHAN KI HAVELI — Grand Ruined Dancer's Palace (-37, -57)
	_build_ruined_compound(w_root, box_mesh_1, mat_stone, mat_wall, mat_wood, Vector3(-37.0, 0.0, -57.0), 20.0, 20.0, 3, rng)
	_build_ruined_chhatri(w_root, box_mesh_1, cyl_mesh_1, sph_mesh_1, mat_stone, Vector3(-25.0, 0.0, -49.0))

	# 3. WEST GOPINATH RUINED TEMPLE (-37, -115) — Crumbled 2nd Temple + Shikhara!
	_build_ruined_compound(w_root, box_mesh_1, mat_stone, mat_wall, mat_wood, Vector3(-37.0, 0.0, -115.0), 16.0, 16.0, 2, rng)
	for sh_i in range(5):
		var tier = MeshInstance3D.new(); tier.mesh = box_mesh_1
		var tw = lerpf(4.8, 1.6, float(sh_i) / 5.0)
		tier.scale = Vector3(tw, 0.8, tw); tier.position = Vector3(-37.0, 6.2 + float(sh_i) * 0.78, -115.0)
		tier.material_override = mat_stone if sh_i % 2 == 0 else mat_wall
		w_root.add_child(tier)
	_build_ruined_chhatri(w_root, box_mesh_1, cyl_mesh_1, sph_mesh_1, mat_stone, Vector3(-26.0, 0.0, -104.0))

	# 4. EAST MERCHANT HAVELIS (-/+ side: +34, -8)
	_build_ruined_compound(w_root, box_mesh_1, mat_stone, mat_wall, mat_wood, Vector3(34.0, 0.0, -8.0), 18.0, 26.0, 2, rng)

	# 5. EAST SUNKEN BAORI STEPWELL (+34, -55) — Iconic Ruined Stepwell holding Fort Key!
	_build_baori_stepwell(w_root, box_mesh_1, cyl_mesh_1, mat_stone, mat_wall, mat_dark_stone, Vector3(34.0, 0.0, -55.0))
	_build_ruined_chhatri(w_root, box_mesh_1, cyl_mesh_1, sph_mesh_1, mat_stone, Vector3(24.0, 0.0, -47.0))

	# 6. EAST COLLAPSED ROYAL GRANARY (+35, -115)
	_build_ruined_compound(w_root, box_mesh_1, mat_stone, mat_wall, mat_wood, Vector3(35.0, 0.0, -115.0), 20.0, 20.0, 3, rng)

	# 7. NORTH-WEST & NORTH-EAST RUINED BASTION WATCHTOWERS (Z = -156)
	for wx in [-38.0, 34.0]:
		var wt = MeshInstance3D.new(); wt.mesh = box_mesh_1
		wt.scale = Vector3(11.0, 9.2, 11.0); wt.position = Vector3(wx, 4.6, -156.0); wt.material_override = mat_stone
		w_root.add_child(wt)
		_add_collider_box(w_root, Vector3(11.0, 10.0, 11.0), Vector3(wx, 5.0, -156.0))
		_build_ruined_chhatri(w_root, box_mesh_1, cyl_mesh_1, sph_mesh_1, mat_stone, Vector3(wx, 9.2, -156.0))

	# Additional Ruined Courtyard Chhatris & Broken Columns
	for cp in [Vector3(-23.0, 0.0, 10.0), Vector3(22.0, 0.0, 16.0), Vector3(-24.0, 0.0, -84.0), Vector3(23.0, 0.0, -84.0)]:
		_build_ruined_chhatri(w_root, box_mesh_1, cyl_mesh_1, sph_mesh_1, mat_stone, cp)

	# --- BAZAAR MARKET STALLS, CLAY POTS & SPOKED WOODEN CARTS ---
	var stall_positions = [
		Vector3(-5.0, 0.0, 7.6), Vector3(5.6, 0.0, 2.6),
		Vector3(-5.2, 0.0, -60.0), Vector3(5.4, 0.0, -78.0),
		Vector3(-5.0, 0.0, -118.0), Vector3(5.5, 0.0, -128.0)
	]
	for sp in stall_positions:
		var st_n = Node3D.new()
		st_n.position = sp
		w_root.add_child(st_n)
		_add_collider_box(st_n, Vector3(3.2, 2.5, 4.2), Vector3(0.0, 1.2, 0.0))
		for sx in [-1.3, 1.3]:
			for sz in [-1.7, 1.7]:
				var post = MeshInstance3D.new(); post.mesh = cyl_mesh_1
				post.scale = Vector3(0.14, 2.6, 0.14); post.position = Vector3(sx, 1.3, sz); post.material_override = mat_wood
				st_n.add_child(post)
		var canopy = MeshInstance3D.new(); canopy.mesh = box_mesh_1
		canopy.scale = Vector3(3.4, 0.08, 4.3); canopy.position = Vector3(0.0, 2.55, 0.0)
		canopy.rotation_degrees = Vector3(4.0, 0.0, -5.0 if sp.x < 0 else 5.0); canopy.material_override = mat_canvas
		st_n.add_child(canopy)
		var crate = MeshInstance3D.new(); crate.mesh = box_mesh_1
		crate.scale = Vector3(1.1, 0.85, 1.2); crate.position = Vector3(0.0, 0.42, 0.5); crate.material_override = mat_wood
		st_n.add_child(crate)

	# Old Wooden Spoked Handcarts
	for cp in [Vector3(-3.6, 0.0, 3.8), Vector3(3.2, 0.0, -64.0), Vector3(-3.4, 0.0, -112.0)]:
		var cart = Node3D.new()
		cart.position = cp; cart.rotation_degrees = Vector3(0.0, 24.0 if cp.x < 0 else -32.0, 0.0)
		w_root.add_child(cart)
		var c_bed = MeshInstance3D.new(); c_bed.mesh = box_mesh_1
		c_bed.scale = Vector3(1.45, 0.14, 2.2); c_bed.position = Vector3(0.0, 0.62, 0.0); c_bed.material_override = mat_wood
		cart.add_child(c_bed)
		for wx in [-0.82, 0.82]:
			var cw = MeshInstance3D.new(); cw.mesh = cyl_mesh_1
			cw.scale = Vector3(1.04, 0.10, 1.04); cw.rotation_degrees = Vector3(0.0, 0.0, 90.0); cw.position = Vector3(wx, 0.52, 0.0); cw.material_override = mat_wood
			cart.add_child(cw)

	# Clay Earthen Matkas scattered beside stalls & wall
	var mat_clay = _create_mat(Color(0.36, 0.20, 0.12), 0.90)
	for mp in [Vector3(-4.0, 0.35, 16.5), Vector3(6.8, 0.35, 16.0), Vector3(4.2, 0.35, 0.8), Vector3(-4.2, 0.35, -56.0), Vector3(4.4, 0.35, -114.0)]:
		var pot = MeshInstance3D.new(); pot.mesh = sph_mesh_1
		pot.scale = Vector3(0.38, 0.46, 0.38); pot.position = mp
		pot.material_override = mat_clay
		w_root.add_child(pot)

	# --- MAIN BHANGARH CYLINDRICAL TWIN-TOWER GATE + COBALT BLUE PORTAL GLOW (Z = -165) ---
	var gate_root = Node3D.new()
	gate_root.position = Vector3(0.0, 0.0, -165.0)
	w_root.add_child(gate_root)

	# Left & Right Cylindrical Bastion Watchtowers + Domed Chhatris + Battlements!
	for sx in [-1.0, 1.0]:
		var curtain = MeshInstance3D.new(); curtain.mesh = box_mesh_1
		curtain.scale = Vector3(44.0, 8.5, 3.2); curtain.position = Vector3(sx * 33.0, 4.25, 0.0); curtain.material_override = mat_wall
		gate_root.add_child(curtain)
		_add_collider_box(gate_root, Vector3(44.0, 9.0, 3.2), Vector3(sx * 33.0, 4.5, 0.0))

		var tow = CSGCylinder3D.new()
		tow.radius = 3.8; tow.height = 12.6
		tow.position = Vector3(sx * 7.8, 6.3, 0.0)
		tow.material = mat_stone
		gate_root.add_child(tow)
		_add_collider_box(gate_root, Vector3(7.6, 13.0, 7.6), Vector3(sx * 7.8, 6.5, 0.0))

		# Stone Cornice Collar Rings around Cylindrical Watchtower
		for ry in [4.5, 8.8, 12.4]:
			var ring_b = CSGCylinder3D.new()
			ring_b.radius = 4.05; ring_b.height = 0.42
			ring_b.position = Vector3(sx * 7.8, ry, 0.0)
			ring_b.material = mat_wall
			gate_root.add_child(ring_b)

		# Curved Crenellated Battlement Merlons around Watchtower Rim
		for mi in range(10):
			var ang = float(mi) * (TAU / 10.0)
			var mer = CSGBox3D.new()
			mer.size = Vector3(1.15, 1.25, 0.65)
			mer.position = Vector3(sx * 7.8 + cos(ang) * 3.45, 13.2, sin(ang) * 3.45)
			mer.rotation.y = -ang + PI * 0.5
			mer.material = mat_stone
			gate_root.add_child(mer)

		# Domed Chhatri Atop Each Gate Bastion Tower!
		_build_ruined_chhatri(gate_root, box_mesh_1, cyl_mesh_1, sph_mesh_1, mat_stone, Vector3(sx * 7.8, 12.6, 0.0))

		var tor_stand = CSGCylinder3D.new()
		tor_stand.radius = 0.28; tor_stand.height = 1.8
		tor_stand.position = Vector3(sx * 4.5, 0.9, 3.4)
		tor_stand.material = mat_iron
		gate_root.add_child(tor_stand)
		var t_flame = CSGSphere3D.new()
		t_flame.radius = 0.30
		t_flame.position = Vector3(sx * 4.5, 1.92, 3.4)
		t_flame.material = mat_flame
		gate_root.add_child(t_flame)
		_add_warm_fire_light(gate_root, Vector3(sx * 4.5, 2.1, 3.4), Color(1.0, 0.56, 0.18), 2.2, 12.0, sx + 1.5)

	# Upper Gateway Arch Lintel + Stepped Arch Voussoir Stones + Top Merlons
	var g_lintel = CSGBox3D.new()
	g_lintel.size = Vector3(9.6, 3.6, 4.6)
	g_lintel.position = Vector3(0.0, 8.6, 0.0)
	g_lintel.material = mat_stone
	gate_root.add_child(g_lintel)
	for ci in range(-4, 5):
		var mer_g = CSGBox3D.new(); mer_g.size = Vector3(0.95, 1.05, 0.65)
		mer_g.position = Vector3(float(ci) * 1.15, 10.9, 2.0); mer_g.material = mat_wall
		gate_root.add_child(mer_g)
	for ai in range(9):
		var ang_a = lerpf(-PI * 0.44, PI * 0.44, float(ai) / 8.0)
		var arch_blk = CSGBox3D.new(); arch_blk.size = Vector3(1.1, 0.85, 4.8)
		arch_blk.position = Vector3(sin(ang_a) * 4.1, 5.4 + cos(ang_a) * 1.85, 0.0)
		arch_blk.rotation.z = -ang_a
		arch_blk.material = mat_wall
		gate_root.add_child(arch_blk)

	# Eerie Cobalt-Blue Portal Glow & Atmospheric Haze Pouring from Behind Gate Arch!
	var blue_portal_light = OmniLight3D.new()
	blue_portal_light.light_color = Color(0.24, 0.58, 1.0)
	blue_portal_light.light_energy = 4.8
	blue_portal_light.omni_range = 25.0
	blue_portal_light.shadow_enabled = false
	blue_portal_light.position = Vector3(0.0, 4.0, -4.5)
	gate_root.add_child(blue_portal_light)

	var blue_glow_haze = MeshInstance3D.new()
	var bgh_q = QuadMesh.new(); bgh_q.size = Vector2(10.8, 7.6)
	blue_glow_haze.mesh = bgh_q
	blue_glow_haze.position = Vector3(0.0, 3.6, -3.4)
	blue_glow_haze.material_override = _make_volumetric_steam_mat(Color(0.28, 0.64, 1.0), 0.50)
	gate_root.add_child(blue_glow_haze)

	# Swinging Heavy Timber Studded Gate Doors
	gate_l_pivot = Node3D.new()
	gate_l_pivot.position = Vector3(-4.1, 0.0, 0.4)
	gate_root.add_child(gate_l_pivot)
	var gl_door = CSGBox3D.new()
	gl_door.size = Vector3(4.0, 6.4, 0.32)
	gl_door.position = Vector3(2.0, 3.2, 0.0)
	gl_door.material = mat_wood
	gate_l_pivot.add_child(gl_door)

	gate_r_pivot = Node3D.new()
	gate_r_pivot.position = Vector3(4.1, 0.0, 0.4)
	gate_root.add_child(gate_r_pivot)
	var gr_door = CSGBox3D.new()
	gr_door.size = Vector3(4.0, 6.4, 0.32)
	gr_door.position = Vector3(-2.0, 3.2, 0.0)
	gr_door.material = mat_wood
	gate_r_pivot.add_child(gr_door)

	# Occult Gate Seal Pattern (4 Shapes + Central Keyhole) mounted across center of Main Gate!
	seal_tex = load("res://textures/bhangarh_gate_seal.jpg")
	gate_seal_root = Node3D.new()
	gate_seal_root.name = "GateOccultSeal"
	gate_seal_root.position = Vector3(-4.1, 2.58, 0.21)
	gate_r_pivot.add_child(gate_seal_root)

	var seal_plate = CSGCylinder3D.new()
	seal_plate.radius = 1.98; seal_plate.height = 0.09
	seal_plate.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	seal_plate.material = mat_iron
	gate_seal_root.add_child(seal_plate)

	var seal_quad = MeshInstance3D.new()
	var sq_mesh = QuadMesh.new()
	sq_mesh.size = Vector2(3.65, 3.65)
	seal_quad.mesh = sq_mesh
	seal_quad.position = Vector3(0.0, 0.0, 0.055)
	gate_seal_mat = StandardMaterial3D.new()
	gate_seal_mat.roughness = 0.62
	gate_seal_mat.metallic = 0.14
	if seal_tex:
		gate_seal_mat.albedo_texture = seal_tex
		gate_seal_mat.emission_enabled = true
		gate_seal_mat.emission = Color(1.0, 1.0, 1.0)
		gate_seal_mat.emission_texture = seal_tex
		gate_seal_mat.emission_energy_multiplier = 0.14
	else:
		gate_seal_mat.albedo_color = Color(0.28, 0.06, 0.06)
	seal_quad.material_override = gate_seal_mat
	gate_seal_root.add_child(seal_quad)

	# Forged-Iron Chains anchoring the Seal diagonally to the heavy timber doors
	for ch_x in [-1.0, 1.0]:
		var ch = CSGBox3D.new()
		ch.size = Vector3(0.14, 1.45, 0.10)
		ch.position = Vector3(ch_x * 1.95, 1.65, 0.02)
		ch.rotation_degrees = Vector3(0.0, 0.0, ch_x * 42.0)
		ch.material = mat_iron
		gate_seal_root.add_child(ch)

	gate_blocker = _add_collider_box(gate_root, Vector3(8.4, 6.5, 0.8), Vector3(0.0, 3.25, 0.4))

	# Wide Ascending Grand Stone Stairway beyond Gate (Z = -170 down to -200!)
	for st_i in range(20):
		var step = CSGBox3D.new()
		step.size = Vector3(12.0, 0.48, 1.55)
		step.position = Vector3(0.0, 0.24 + float(st_i) * 0.46, -169.5 - float(st_i) * 1.45)
		step.material = mat_stone
		w_root.add_child(step)
	_add_collider_box(w_root, Vector3(13.0, 8.0, 2.0), Vector3(0.0, 4.0, -182.0))

	# --- GRAND ARCHED RAJASTHANI HILLTOP ROYAL PALACE (Z = -214, Visible Beyond Gate!) ---
	var hill_bg = CSGBox3D.new()
	hill_bg.size = Vector3(230.0, 34.0, 64.0)
	hill_bg.position = Vector3(0.0, 10.0, -234.0)
	hill_bg.material = mat_dark_stone
	w_root.add_child(hill_bg)

	for mi in range(8):
		var mist = MeshInstance3D.new()
		var mq = QuadMesh.new(); mq.size = Vector2(36.0, 10.0)
		mist.mesh = mq
		mist.position = Vector3(-72.0 + float(mi) * 20.0, 4.2 + sin(float(mi)) * 1.4, -184.0 - float(mi % 3) * 14.0)
		mist.material_override = mat_steam_mist
		w_root.add_child(mist)
		mist_planes.append(mist)

	var palace = Node3D.new()
	palace.position = Vector3(0.0, 9.2, -214.0)
	w_root.add_child(palace)

	var p_wall = CSGBox3D.new()
	p_wall.size = Vector3(112.0, 12.0, 8.0)
	p_wall.position = Vector3(0.0, 5.5, -3.0)
	p_wall.material = mat_wall
	palace.add_child(p_wall)

	# 2-Story Recessed Pointed Rajasthani Arch Bays + Warm Amber Courtyard Torches!
	var mat_arch_glow = _create_mat(Color(0.24, 0.14, 0.08), 0.90, 0.0, Color(0.85, 0.45, 0.16), 0.55)
	for ax in range(-44, 46, 8):
		var col_p = MeshInstance3D.new(); col_p.mesh = box_mesh_1
		col_p.scale = Vector3(1.5, 11.5, 1.8); col_p.position = Vector3(float(ax), 5.8, 1.6); col_p.material_override = mat_stone
		palace.add_child(col_p)
		if ax < 40:
			var bay_glow = MeshInstance3D.new(); bay_glow.mesh = box_mesh_1
			bay_glow.scale = Vector3(5.8, 4.4, 0.4); bay_glow.position = Vector3(float(ax) + 4.0, 2.8, 1.0); bay_glow.material_override = mat_arch_glow
			palace.add_child(bay_glow)
			var arch_lint = MeshInstance3D.new(); arch_lint.mesh = box_mesh_1
			arch_lint.scale = Vector3(7.6, 1.5, 1.6); arch_lint.position = Vector3(float(ax) + 4.0, 6.0, 1.6); arch_lint.material_override = mat_stone
			palace.add_child(arch_lint)
			var arch_up = MeshInstance3D.new(); arch_up.mesh = box_mesh_1
			arch_up.scale = Vector3(7.6, 1.5, 1.4); arch_up.position = Vector3(float(ax) + 4.0, 11.2, 1.6); arch_up.material_override = mat_stone
			palace.add_child(arch_up)

	# Upper Royal Pavilion + 3 Prominent Domed Rooftop Chhatris silhouetted against Moon!
	var p_upper = CSGBox3D.new()
	p_upper.size = Vector3(64.0, 7.5, 7.0)
	p_upper.position = Vector3(0.0, 15.2, -2.5)
	p_upper.material = mat_stone
	palace.add_child(p_upper)

	for tx in [-32.0, -14.0, 0.0, 14.0, 32.0]:
		_build_ruined_chhatri(palace, box_mesh_1, cyl_mesh_1, sph_mesh_1, mat_stone, Vector3(tx, 18.9 if absf(tx) < 20.0 else 12.0, 0.2))
	for fx in [-24.0, 0.0, 24.0]:
		_add_warm_fire_light(palace, Vector3(fx, 3.2, 4.2), Color(1.0, 0.56, 0.20), 2.4, 16.0, fx * 0.1)

	# Haunted Banyan Trees with Dangling Aerial Roots + Gnarled Dead Trees!
	for bp in [Vector3(-11.0, 0.0, 21.0), Vector3(11.5, 0.0, 21.5), Vector3(-16.5, 0.0, -28.0), Vector3(16.5, 0.0, -34.0), Vector3(-16.5, 0.0, -124.0), Vector3(16.5, 0.0, -126.0), Vector3(-15.5, 0.0, -184.0), Vector3(15.5, 0.0, -184.0)]:
		var ban = Node3D.new(); ban.position = bp; w_root.add_child(ban)
		var b_tr = MeshInstance3D.new(); b_tr.mesh = cyl_mesh_1
		b_tr.scale = Vector3(1.15, 8.2, 1.15); b_tr.position = Vector3(0.0, 4.0, 0.0); b_tr.material_override = mat_wood
		ban.add_child(b_tr)
		for ci in range(4):
			var c_ang = float(ci) * (TAU / 4.0) + bp.z * 0.1
			var cr_p = MeshInstance3D.new(); cr_p.mesh = sph_mesh_1
			cr_p.scale = Vector3(rng.randf_range(2.6, 3.4), rng.randf_range(1.8, 2.5), rng.randf_range(2.6, 3.4))
			cr_p.position = Vector3(cos(c_ang) * 1.4, 7.8 + (ci % 2) * 0.8, sin(c_ang) * 1.4)
			cr_p.material_override = mat_forest_fol1 if ci % 2 == 0 else mat_forest_fol2
			ban.add_child(cr_p)
		# Dangling Aerial Banyan Roots!
		for vi in range(6):
			var v_ang = float(vi) * (TAU / 6.0)
			var vine = MeshInstance3D.new(); vine.mesh = cyl_mesh_1
			var vh = rng.randf_range(3.2, 5.4)
			vine.scale = Vector3(0.07, vh, 0.07)
			vine.position = Vector3(cos(v_ang) * 2.2, 7.2 - vh * 0.5, sin(v_ang) * 2.2)
			vine.material_override = mat_wood
			ban.add_child(vine)

	for tp in [Vector3(-14.5, 0.0, 9.0), Vector3(-26.0, 0.0, -30.0), Vector3(24.0, 0.0, -32.0), Vector3(-28.0, 0.0, -88.0), Vector3(26.0, 0.0, -96.0)]:
		var dt = MeshInstance3D.new(); dt.mesh = cyl_mesh_1
		dt.scale = Vector3(0.68, 9.5, 0.68); dt.position = Vector3(tp.x, 4.7, tp.z); dt.material_override = mat_wood
		w_root.add_child(dt)
		for bi in [-1.0, 1.0]:
			var br = MeshInstance3D.new(); br.mesh = cyl_mesh_1
			br.scale = Vector3(0.24, 4.2, 0.24); br.position = Vector3(tp.x + bi * 1.1, 8.6, tp.z)
			br.rotation_degrees = Vector3(0.0, 0.0, -bi * 38.0); br.material_override = mat_wood
			w_root.add_child(br)

	# 48 Floating Glowing Fireflies & Spirit Motes across Courtyard!
	var ff_mesh = SphereMesh.new(); ff_mesh.radius = 0.08; ff_mesh.height = 0.16
	var ff_mat_gold = _create_mat(Color(1.0, 0.88, 0.45), 0.1, 0.0, Color(1.0, 0.82, 0.35), 3.6)
	var ff_mat_cyan = _create_mat(Color(0.45, 0.85, 1.0), 0.1, 0.0, Color(0.35, 0.78, 1.0), 3.2)
	for fi in range(48):
		var ff = MeshInstance3D.new(); ff.mesh = ff_mesh
		var bp_f = Vector3(rng.randf_range(-24.0, 24.0), rng.randf_range(0.7, 3.8), rng.randf_range(-196.0, 24.0))
		ff.position = bp_f
		ff.material_override = ff_mat_gold if fi % 2 == 0 else ff_mat_cyan
		w_root.add_child(ff)
		fireflies.append({"node": ff, "base": bp_f, "ph": rng.randf_range(0.0, TAU), "spd": rng.randf_range(0.7, 1.5)})

	# --- INTERACTIVE PICKUPS & SECRETS ACROSS THE 5X MAP ---
	# 1. Ancient Brass Fort Key hidden inside East Sunken Baori Stepwell (34.0, -55.0)!
	pickup_key_node = Node3D.new()
	pickup_key_node.position = Vector3(34.0, 0.92, -55.0)
	w_root.add_child(pickup_key_node)
	var k_ring = CSGCylinder3D.new()
	k_ring.radius = 0.20; k_ring.height = 0.06
	k_ring.material = mat_brass
	pickup_key_node.add_child(k_ring)
	var k_shaft = CSGBox3D.new()
	k_shaft.size = Vector3(0.07, 0.06, 0.48)
	k_shaft.position = Vector3(0.0, 0.0, 0.28)
	k_shaft.material = mat_brass
	pickup_key_node.add_child(k_shaft)

	# 2. First Aid Medkit on Left Bazaar Crate
	pickup_med_node = Node3D.new()
	pickup_med_node.position = Vector3(-5.0, 0.96, 8.1)
	w_root.add_child(pickup_med_node)
	var med_box = CSGBox3D.new()
	med_box.size = Vector3(0.46, 0.22, 0.34)
	med_box.material = _create_mat(Color(0.92, 0.92, 0.90), 0.5)
	pickup_med_node.add_child(med_box)
	var med_c1 = CSGBox3D.new()
	med_c1.size = Vector3(0.20, 0.04, 0.06); med_c1.position = Vector3(0, 0.12, 0)
	med_c1.material = _create_mat(Color(0.88, 0.12, 0.10), 0.3)
	pickup_med_node.add_child(med_c1)

	# 3. Sacred Gangajal Flask on Temple Steps
	pickup_pot_node = Node3D.new()
	pickup_pot_node.position = Vector3(-5.8, 0.55, -2.0)
	w_root.add_child(pickup_pot_node)
	var fl = CSGCylinder3D.new()
	fl.radius = 0.11; fl.height = 0.34
	fl.material = _create_mat(Color(0.32, 0.72, 0.92), 0.15, 0.1, Color.BLACK, 0.0, 0.85)
	pickup_pot_node.add_child(fl)

	interactables = [
		{"id": "key", "pos": Vector3(34.0, 0.0, -55.0), "radius": 3.8, "prompt": "[E / TAP] 🗝️ बावड़ी (Stepwell) से प्राचीन किले की चाबी उठाएँ", "active": true},
		{"id": "medkit", "pos": Vector3(-5.0, 0.0, 8.1), "radius": 3.2, "prompt": "[E / TAP] 🩹 फर्स्ट-एड बॉक्स उठाएँ", "active": true},
		{"id": "potion", "pos": Vector3(-5.8, 0.0, -2.0), "radius": 3.2, "prompt": "[E / TAP] 🧪 मंदिर से पवित्र जल उठाएँ", "active": true},
		{"id": "bell", "pos": Vector3(-7.6, 0.0, -2.0), "radius": 3.5, "prompt": "[E / TAP] 🔔 मंदिर की घंटी बजाएँ", "active": true},
		{"id": "well_inspect", "pos": Vector3(5.4, 0.0, 12.5), "radius": 3.2, "prompt": "[E / TAP] 🕳️ सूखे गोल कुएं में झाँकें", "active": true},
		{"id": "gopinath", "pos": Vector3(-31.0, 0.0, -115.0), "radius": 4.2, "prompt": "[E / TAP] 🛕 गोपीनाथ मंदिर के खंडहर जाँचें", "active": true},
		{"id": "gate", "pos": Vector3(0.0, 0.0, -161.5), "radius": 5.0, "prompt": "[E / TAP] 🏛️ मुख्य किला द्वार खोलें", "active": true}
	]

func _build_ruined_compound(parent: Node3D, bm: BoxMesh, mat_st: Material, mat_wl: Material, mat_wd: Material, center: Vector3, w: float, d: float, stories: int, rng: RandomNumberGenerator) -> void:
	var root = Node3D.new()
	root.position = center
	parent.add_child(root)
	# Enclosed 4-walled crumbling sandstone ruined haveli/temple compound
	var plinth = MeshInstance3D.new(); plinth.mesh = bm
	plinth.scale = Vector3(w, 0.36, d); plinth.position = Vector3(0.0, 0.18, 0.0); plinth.material_override = mat_st
	root.add_child(plinth)

	var h_wall = 3.8 if stories == 2 else 5.6
	# Solid Back Wall
	var bw = MeshInstance3D.new(); bw.mesh = bm
	bw.scale = Vector3(w, h_wall, 0.95); bw.position = Vector3(0.0, h_wall * 0.5, -d * 0.48); bw.material_override = mat_wl
	root.add_child(bw)
	_add_collider_box(root, Vector3(w, h_wall + 1.0, 0.95), Vector3(0.0, h_wall * 0.5, -d * 0.48))

	# Solid Left & Right Side Walls
	for sx in [-1.0, 1.0]:
		var sw = MeshInstance3D.new(); sw.mesh = bm
		sw.scale = Vector3(0.95, h_wall * rng.randf_range(0.82, 1.05), d); sw.position = Vector3(sx * w * 0.48, sw.scale.y * 0.5, 0.0); sw.material_override = mat_wl
		root.add_child(sw)
		_add_collider_box(root, Vector3(0.95, h_wall + 1.0, d), Vector3(sx * w * 0.48, h_wall * 0.5, 0.0))

	# Solid Front Facade Walls with Framed Central Entrance Gateway & Side Windows
	var side_w = w * 0.34
	for sx in [-1.0, 1.0]:
		var fw = MeshInstance3D.new(); fw.mesh = bm
		fw.scale = Vector3(side_w, h_wall * 0.92, 0.90); fw.position = Vector3(sx * (w * 0.5 - side_w * 0.5), fw.scale.y * 0.5, d * 0.47); fw.material_override = mat_wl
		root.add_child(fw)
		_add_collider_box(root, Vector3(side_w, h_wall, 0.90), Vector3(sx * (w * 0.5 - side_w * 0.5), h_wall * 0.5, d * 0.47))

	# Heavy Stone Lintel Header over Front Entry Doorway + Upper Crumbling Roof Cornice
	var gate_hdr = MeshInstance3D.new(); gate_hdr.mesh = bm
	gate_hdr.scale = Vector3(w * 0.36, 1.25, 0.95); gate_hdr.position = Vector3(0.0, h_wall - 0.65, d * 0.47); gate_hdr.material_override = mat_st
	root.add_child(gate_hdr)

	# Interior Partition Wall & Partially Collapsed Rear Stone Roof Slab
	var mid_div = MeshInstance3D.new(); mid_div.mesh = bm
	mid_div.scale = Vector3(w * 0.62, h_wall * 0.78, 0.75); mid_div.position = Vector3(-w * 0.14, h_wall * 0.39, -d * 0.06); mid_div.material_override = mat_wl
	root.add_child(mid_div)
	_add_collider_box(root, Vector3(w * 0.62, h_wall * 0.78, 0.75), Vector3(-w * 0.14, h_wall * 0.39, -d * 0.06))

	var rear_roof = MeshInstance3D.new(); rear_roof.mesh = bm
	rear_roof.scale = Vector3(w * 0.96, 0.34, d * 0.44); rear_roof.position = Vector3(0.0, h_wall * 0.94, -d * 0.27); rear_roof.material_override = mat_st
	root.add_child(rear_roof)

	for ri in range(4):
		var rf = MeshInstance3D.new(); rf.mesh = bm
		rf.scale = Vector3(0.24, 0.24, d * 0.52); rf.position = Vector3(-w * 0.32 + float(ri) * (w * 0.21), h_wall + 0.08, d * 0.14)
		rf.rotation_degrees = Vector3(rng.randf_range(-8.0, 8.0), 0.0, 0.0); rf.material_override = mat_wd
		root.add_child(rf)

func _build_ruined_chhatri(parent: Node3D, bm: BoxMesh, cm: CylinderMesh, sm: SphereMesh, mat_st: Material, pos: Vector3) -> void:
	var ch = Node3D.new(); ch.position = pos; parent.add_child(ch)
	var base = MeshInstance3D.new(); base.mesh = bm
	base.scale = Vector3(3.4, 0.45, 3.4); base.position = Vector3(0.0, 0.22, 0.0); base.material_override = mat_st
	ch.add_child(base)
	for px in [-1.25, 1.25]:
		for pz in [-1.25, 1.25]:
			var p = MeshInstance3D.new(); p.mesh = cm
			p.scale = Vector3(0.32, 3.0, 0.32); p.position = Vector3(px, 1.9, pz); p.material_override = mat_st
			ch.add_child(p)
	var roof = MeshInstance3D.new(); roof.mesh = bm
	roof.scale = Vector3(3.6, 0.35, 3.6); roof.position = Vector3(0.0, 3.55, 0.0); roof.material_override = mat_st
	ch.add_child(roof)
	var dome = MeshInstance3D.new(); dome.mesh = sm
	dome.scale = Vector3(1.45, 1.15, 1.45); dome.position = Vector3(0.0, 4.15, 0.0); dome.material_override = mat_st
	ch.add_child(dome)
	_add_collider_box(ch, Vector3(3.4, 4.0, 3.4), Vector3(0.0, 2.0, 0.0))

func _build_baori_stepwell(parent: Node3D, bm: BoxMesh, cm: CylinderMesh, mat_st: Material, mat_wl: Material, mat_dk: Material, pos: Vector3) -> void:
	var b = Node3D.new(); b.position = pos; parent.add_child(b)
	# Elevated stone enclosure & carved stepwell terrace
	var floor_p = MeshInstance3D.new(); floor_p.mesh = bm
	floor_p.scale = Vector3(17.0, 0.4, 17.0); floor_p.position = Vector3(0.0, 0.2, 0.0); floor_p.material_override = mat_st
	b.add_child(floor_p)
	var pit_dark = MeshInstance3D.new(); pit_dark.mesh = bm
	pit_dark.scale = Vector3(8.5, 0.1, 8.5); pit_dark.position = Vector3(0.0, 0.42, 0.0); pit_dark.material_override = mat_dk
	b.add_child(pit_dark)
	# Center altar pedestal inside Baori holding the Brass Key!
	var ped = MeshInstance3D.new(); ped.mesh = bm
	ped.scale = Vector3(1.8, 0.72, 1.8); ped.position = Vector3(0.0, 0.45, 0.0); ped.material_override = mat_st
	b.add_child(ped)
	# Surrounding corner chhatri pillars & broken stepwell parapet walls
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var cp = MeshInstance3D.new(); cp.mesh = cm
			cp.scale = Vector3(0.6, 3.6, 0.6); cp.position = Vector3(sx * 7.2, 1.8, sz * 7.2); cp.material_override = mat_st
			b.add_child(cp)
	var bw_n = MeshInstance3D.new(); bw_n.mesh = bm
	bw_n.scale = Vector3(16.0, 2.2, 0.9); bw_n.position = Vector3(0.0, 1.1, -8.0); bw_n.material_override = mat_wl
	b.add_child(bw_n)
	_add_collider_box(b, Vector3(16.0, 3.0, 0.9), Vector3(0.0, 1.5, -8.0))

func _build_parked_suv(mat_iron: Material) -> Node3D:
	var s_root = Node3D.new()
	var mat_car = _create_mat(Color(0.06, 0.12, 0.22), 0.30, 0.55)
	var mat_glass = _create_mat(Color(0.06, 0.10, 0.14), 0.12, 0.2, Color.BLACK, 0.0, 0.72)
	var mat_chrome = _create_mat(Color(0.62, 0.65, 0.70), 0.25, 0.85)
	var mat_tire = _create_mat(Color(0.04, 0.04, 0.05), 0.92)
	var mat_hl = _create_mat(Color(1.0, 0.96, 0.82), 0.1, 0.0, Color(1.0, 0.92, 0.72), 4.5)

	var body_low = CSGBox3D.new()
	body_low.size = Vector3(1.94, 0.72, 4.35); body_low.position = Vector3(0.0, 0.72, 0.0); body_low.material = mat_car
	s_root.add_child(body_low)
	var cabin = CSGBox3D.new()
	cabin.size = Vector3(1.78, 0.66, 2.75); cabin.position = Vector3(0.0, 1.36, 0.42); cabin.material = mat_car
	s_root.add_child(cabin)
	var ws = CSGBox3D.new()
	ws.size = Vector3(1.66, 0.56, 0.05); ws.position = Vector3(0.0, 1.34, -0.96); ws.rotation_degrees = Vector3(-24.0, 0.0, 0.0); ws.material = mat_glass
	s_root.add_child(ws)
	var spare = CSGCylinder3D.new()
	spare.radius = 0.34; spare.height = 0.22; spare.rotation_degrees = Vector3(90.0, 0.0, 0.0); spare.position = Vector3(0.0, 0.92, 2.25); spare.material = mat_tire
	s_root.add_child(spare)

	# Hinged Front Doors for SUV Exit Animation
	suv_door_l = Node3D.new(); suv_door_l.position = Vector3(-0.96, 0.40, -0.78); s_root.add_child(suv_door_l)
	var dl_mesh = CSGBox3D.new(); dl_mesh.size = Vector3(0.08, 0.95, 1.25); dl_mesh.position = Vector3(0.0, 0.48, 0.62); dl_mesh.material = mat_car
	suv_door_l.add_child(dl_mesh)

	suv_door_r = Node3D.new(); suv_door_r.position = Vector3(0.96, 0.40, -0.78); s_root.add_child(suv_door_r)
	var dr_mesh = CSGBox3D.new(); dr_mesh.size = Vector3(0.08, 0.95, 1.25); dr_mesh.position = Vector3(0.0, 0.48, 0.62); dr_mesh.material = mat_car
	suv_door_r.add_child(dr_mesh)

	# Arrival Headlights (On while driving up -> Off when parked!)
	for hx in [-0.70, 0.70]:
		var h_quad = MeshInstance3D.new()
		var bmh = BoxMesh.new(); bmh.size = Vector3(0.30, 0.16, 0.06)
		h_quad.mesh = bmh; h_quad.position = Vector3(hx, 0.78, -2.18); h_quad.material_override = mat_hl
		s_root.add_child(h_quad)
		suv_hl_meshes.append(h_quad)

		var spot = SpotLight3D.new()
		spot.light_color = Color(1.0, 0.96, 0.85)
		spot.light_energy = 8.0
		spot.spot_range = 42.0
		spot.spot_angle = 36.0
		spot.shadow_enabled = false
		spot.position = Vector3(hx, 0.78, -2.26)
		s_root.add_child(spot)
		suv_hl_spots.append(spot)

	for sx in [-0.82, 0.82]:
		var rail = CSGCylinder3D.new()
		rail.radius = 0.025; rail.height = 2.4; rail.rotation_degrees = Vector3(90.0, 0.0, 0.0); rail.position = Vector3(sx, 1.72, 0.45); rail.material = mat_chrome
		s_root.add_child(rail)
	for wx in [-0.96, 0.96]:
		for wz in [-1.35, 1.35]:
			var w = MeshInstance3D.new()
			var cyl = CylinderMesh.new(); cyl.top_radius = 0.37; cyl.bottom_radius = 0.37; cyl.height = 0.24
			w.mesh = cyl; w.rotation_degrees = Vector3(0.0, 0.0, 90.0); w.position = Vector3(wx, 0.37, wz); w.material_override = mat_tire
			s_root.add_child(w)
			var r = CSGCylinder3D.new()
			r.radius = 0.20; r.height = 0.26; r.position = Vector3(0.0, 0.0, 0.0); r.material = mat_iron
			w.add_child(r)
			suv_wheels.append(w)
	return s_root

# ==============================================================
# 4. PLAYER RIG, CUTSCENE CAMERA & 5 FRIENDS WITH BACKPACKS & FLASHLIGHTS
# ==============================================================
func _build_player_rig() -> void:
	player_body = CharacterBody3D.new()
	player_body.name = "PlayerBody"
	player_body.position = Vector3(0.0, 0.0, 22.8)
	add_child(player_body)

	var col = CollisionShape3D.new()
	var cap = CapsuleShape3D.new()
	cap.radius = 0.42; cap.height = 1.75
	col.shape = cap
	col.position = Vector3(0.0, 0.90, 0.0)
	player_body.add_child(col)

	cam_pivot = Node3D.new()
	cam_pivot.position = Vector3(0.0, 1.66, 0.0)
	player_body.add_child(cam_pivot)

	cam = Camera3D.new()
	cam.current = false
	cam.fov = 72.0
	cam_pivot.add_child(cam)
	_attach_dof_lens(cam)

	# Visible 3D Handheld Torch + Flashlight Beam (Off until pulled from bag!)
	p_torch_mesh = CSGCylinder3D.new()
	p_torch_mesh.radius = 0.032; p_torch_mesh.height = 0.24
	p_torch_mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	p_torch_mesh.position = Vector3(0.24, -0.20, -0.32)
	p_torch_mesh.material = _create_mat(Color(0.14, 0.14, 0.16), 0.4, 0.8)
	p_torch_mesh.visible = false
	cam_pivot.add_child(p_torch_mesh)

	flashlight = SpotLight3D.new()
	flashlight.light_color = Color(1.0, 0.94, 0.84)
	flashlight.light_energy = 5.4
	flashlight.spot_range = 40.0
	flashlight.spot_angle = 34.0
	flashlight.spot_attenuation = 1.15
	flashlight.shadow_enabled = false
	flashlight.visible = false
	flashlight.position = Vector3(0.24, -0.20, -0.44)
	cam_pivot.add_child(flashlight)

	# 3rd-Person Over-the-Shoulder Hero Body + Warm Handheld Lantern Pool!
	hero_vis_root = Node3D.new()
	hero_vis_root.visible = false
	player_body.add_child(hero_vis_root)
	var hero_warm = OmniLight3D.new()
	hero_warm.light_color = Color(1.0, 0.62, 0.25)
	hero_warm.light_energy = 1.45
	hero_warm.omni_range = 7.2
	hero_warm.shadow_enabled = false
	hero_warm.position = Vector3(0.32, 1.25, -0.48)
	hero_vis_root.add_child(hero_warm)
	var h_spr = MeshInstance3D.new()
	var h_qm = QuadMesh.new(); h_qm.size = Vector2(0.75, 0.75)
	h_spr.mesh = h_qm; h_spr.position = Vector3(0.28, 1.18, -0.46)
	var h_hm = StandardMaterial3D.new()
	h_hm.albedo_texture = _get_halo_tex(); h_hm.albedo_color = Color(1.0, 0.70, 0.30, 0.55)
	h_hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; h_hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	h_hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; h_hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	h_spr.material_override = h_hm
	hero_vis_root.add_child(h_spr)
	for cid in ["player", "sahil", "aashu", "daksh", "shivam"]:
		var hm = _build_person_model(cid)
		hm.rotation.y = PI
		hm.visible = (cid == "player")
		var har: Node3D = hm.get_node_or_null("ArmR_Pivot")
		if har: har.rotation.x = -1.35
		var htp: Node3D = hm.get_node_or_null("TorchPivot")
		if htp: htp.visible = true
		var hsp: SpotLight3D = hm.get_node_or_null("TorchPivot/SpotLight3D")
		if hsp: hsp.visible = false
		hero_vis_root.add_child(hm)
		hero_vis_models[cid] = hm

	# Dedicated Cutscene Camera
	cut_cam = Camera3D.new()
	cut_cam.current = true
	cut_cam.fov = 64.0
	cut_cam.position = Vector3(-3.4, 2.3, 24.5)
	add_child(cut_cam)
	_attach_dof_lens(cut_cam)

func _build_friends_in_courtyard() -> void:
	# Build visible Protagonist cutscene body + 4 Companions (hidden until exiting SUV!)
	cut_player = _build_person_model("player")
	cut_player.visible = false
	add_child(cut_player)
	all_cast_cutscene.append(cut_player)

	var specs = [
		{"who": "sahil",  "lane_x": -3.1, "lane_z": -2.2, "phase": 0.0},
		{"who": "aashu",  "lane_x":  1.7, "lane_z": -1.6, "phase": 1.6},
		{"who": "daksh",  "lane_x": -1.6, "lane_z": -0.6, "phase": 3.1},
		{"who": "shivam", "lane_x":  3.2, "lane_z": -2.5, "phase": 4.4}
	]
	for sp in specs:
		var m = _build_person_model(sp["who"])
		m.visible = false
		add_child(m)
		all_cast_cutscene.append(m)
		friends_data.append({
			"who": sp["who"],
			"node": m,
			"pos": Vector3.ZERO,
			"base_yaw": PI,
			"lane_x": sp["lane_x"],
			"lane_z": sp["lane_z"],
			"phase": sp["phase"],
			"torch_pivot": m.get_node_or_null("TorchPivot"),
			"spot": m.get_node_or_null("TorchPivot/SpotLight3D"),
			"head": m.get_node_or_null("Head"),
			"arm_l": m.get_node_or_null("ArmL_Pivot"),
			"arm_r": m.get_node_or_null("ArmR_Pivot"),
			"leg_l": m.get_node_or_null("LegL_Pivot"),
			"leg_r": m.get_node_or_null("LegR_Pivot"),
			"moving": false
		})

func _build_person_model(who: String) -> Node3D:
	var root = Node3D.new()
	var mat_skin = _create_mat(Color(0.84, 0.66, 0.52), 0.72)
	var mat_dark = _create_mat(Color(0.08, 0.08, 0.10), 0.85)
	var mat_shoe = _create_mat(Color(0.14, 0.14, 0.16), 0.75)
	var mat_torch = _create_mat(Color(0.14, 0.14, 0.16), 0.4, 0.8)
	var mat_lens = _create_mat(Color(1.0, 0.96, 0.86), 0.1, 0.0, Color(1.0, 0.94, 0.80), 4.0)
	var mat_bag = _create_mat(Color(0.16, 0.14, 0.12), 0.85)

	var mat_shirt: StandardMaterial3D
	var mat_pants: StandardMaterial3D
	var mat_hair = _create_mat(Color(0.09, 0.08, 0.07), 0.85)
	if who == "sahil":
		mat_shirt = StandardMaterial3D.new(); mat_shirt.albedo_color = Color(0.96, 0.96, 0.96)
		if tex_sahil_shirt:
			mat_shirt.albedo_texture = tex_sahil_shirt; mat_shirt.uv1_scale = Vector3(2.5, 2.5, 2.5)
		mat_pants = _create_mat(Color(0.40, 0.44, 0.48), 0.82)
	elif who == "aashu":
		mat_shirt = _create_mat(Color(0.46, 0.36, 0.24), 0.70)
		mat_pants = _create_mat(Color(0.18, 0.24, 0.35), 0.82)
	elif who == "daksh":
		mat_shirt = _create_mat(Color(0.10, 0.44, 0.38), 0.68)
		mat_pants = _create_mat(Color(0.12, 0.13, 0.16), 0.82)
	elif who == "shivam":
		mat_shirt = _create_mat(Color(0.56, 0.16, 0.18), 0.70)
		mat_pants = _create_mat(Color(0.20, 0.22, 0.26), 0.84)
	else:
		mat_shirt = _create_mat(Color(0.16, 0.42, 0.48), 0.70)
		mat_pants = _create_mat(Color(0.15, 0.16, 0.20), 0.82)

	var head = CSGBox3D.new()
	head.name = "Head"
	head.size = Vector3(0.26, 0.28, 0.26); head.position = Vector3(0.0, 1.54, 0.0); head.material = mat_skin
	root.add_child(head)
	for ex in [-0.058, 0.058]:
		var eye = CSGBox3D.new(); eye.size = Vector3(0.04, 0.03, 0.015); eye.position = Vector3(ex, 0.02, 0.132); eye.material = mat_dark
		head.add_child(eye)
	var hair = CSGBox3D.new(); hair.size = Vector3(0.29, 0.11, 0.29); hair.position = Vector3(0.0, 0.15, 0.0); hair.material = mat_hair
	head.add_child(hair)

	var torso = CSGBox3D.new(); torso.size = Vector3(0.42, 0.56, 0.24); torso.position = Vector3(0.0, 1.10, 0.0); torso.material = mat_shirt
	root.add_child(torso)

	# Backpack on everyone's back (for pulling out flashlights!)
	var bag = CSGBox3D.new(); bag.size = Vector3(0.32, 0.42, 0.18); bag.position = Vector3(0.0, 1.12, -0.20); bag.material = mat_bag
	root.add_child(bag)

	var arm_l_piv = Node3D.new(); arm_l_piv.name = "ArmL_Pivot"; arm_l_piv.position = Vector3(-0.27, 1.30, 0.0)
	root.add_child(arm_l_piv)
	var arm_l = CSGBox3D.new(); arm_l.size = Vector3(0.12, 0.46, 0.12); arm_l.position = Vector3(0.0, -0.22, 0.0); arm_l.material = mat_shirt
	arm_l_piv.add_child(arm_l)

	# Right arm starts hanging down (0.0), reaches back to bag, then raises to hold Torch!
	var arm_r_piv = Node3D.new(); arm_r_piv.name = "ArmR_Pivot"; arm_r_piv.position = Vector3(0.27, 1.30, 0.0)
	root.add_child(arm_r_piv)
	var arm_r = CSGBox3D.new(); arm_r.size = Vector3(0.12, 0.46, 0.12); arm_r.position = Vector3(0.0, -0.22, 0.0); arm_r.material = mat_shirt
	arm_r_piv.add_child(arm_r)

	var torch_piv = Node3D.new()
	torch_piv.name = "TorchPivot"
	torch_piv.position = Vector3(0.27, 1.18, 0.42)
	torch_piv.rotation.y = PI # SpotLight3D -Z faces +Z (character forward!)
	torch_piv.visible = false
	root.add_child(torch_piv)

	var torch_cyl = CSGCylinder3D.new()
	torch_cyl.radius = 0.032; torch_cyl.height = 0.22
	torch_cyl.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	torch_cyl.material = mat_torch
	torch_piv.add_child(torch_cyl)

	var torch_lens = CSGSphere3D.new()
	torch_lens.radius = 0.034; torch_lens.position = Vector3(0.0, 0.0, -0.11); torch_lens.material = mat_lens
	torch_piv.add_child(torch_lens)

	var spot = SpotLight3D.new()
	spot.name = "SpotLight3D"
	spot.light_color = Color(0.95, 0.96, 1.0)
	spot.light_energy = 4.4
	spot.spot_range = 34.0
	spot.spot_angle = 28.0
	spot.spot_attenuation = 1.2
	spot.shadow_enabled = false
	spot.visible = false
	spot.position = Vector3(0.0, 0.0, -0.14)
	torch_piv.add_child(spot)

	for si in [[-0.12, "LegL_Pivot"], [0.12, "LegR_Pivot"]]:
		var lp = Node3D.new(); lp.name = si[1]; lp.position = Vector3(si[0], 0.80, 0.0)
		root.add_child(lp)
		var leg = CSGBox3D.new(); leg.size = Vector3(0.15, 0.70, 0.16); leg.position = Vector3(0.0, -0.35, 0.0); leg.material = mat_pants
		lp.add_child(leg)
		var shoe = CSGBox3D.new(); shoe.size = Vector3(0.17, 0.10, 0.24); shoe.position = Vector3(0.0, -0.74, 0.04); shoe.material = mat_shoe
		lp.add_child(shoe)
	return root

# ==============================================================
# 5. REFERENCE-MATCHED HUD: PORTRAIT/HP + COMPASS + TOP-RIGHT MAP + HOTBAR
# ==============================================================
func _h_style(variant: String, radius: int = 8, border_w: int = 2) -> StyleBox:
	if CheckpointManager and CheckpointManager.has_method("make_horror_panel"):
		return CheckpointManager.make_horror_panel(variant, radius, border_w)
	var s = StyleBoxFlat.new()
	s.bg_color = Color(0.06, 0.04, 0.05, 0.90)
	s.border_color = Color(0.78, 0.58, 0.26, 0.92)
	s.border_width_left = border_w; s.border_width_top = border_w
	s.border_width_right = border_w; s.border_width_bottom = border_w
	s.corner_radius_top_left = radius; s.corner_radius_top_right = radius
	s.corner_radius_bottom_right = radius; s.corner_radius_bottom_left = radius
	return s

func _make_slot_icon_tex(kind: String) -> ImageTexture:
	var sz = 48
	var img = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	if kind == "flashlight":
		for y in range(14, 34):
			for x in range(10, 38):
				if absf(float(y - 24)) <= 4.0 and x >= 12 and x <= 30:
					img.set_pixel(x, y, Color(0.84, 0.68, 0.30))
				elif absf(float(y - 24)) <= 7.0 and x > 30 and x <= 36:
					img.set_pixel(x, y, Color(1.0, 0.88, 0.45))
	elif kind == "medkit":
		for y in range(12, 36):
			for x in range(10, 38):
				var is_cross = (absf(float(x - 24)) <= 2.5 and absf(float(y - 24)) <= 7.0) or (absf(float(y - 24)) <= 2.5 and absf(float(x - 24)) <= 7.0)
				img.set_pixel(x, y, Color(0.86, 0.14, 0.12) if is_cross else Color(0.90, 0.90, 0.88))
	elif kind == "potion":
		for y in range(10, 38):
			for x in range(16, 32):
				var neck = y < 18 and absf(float(x - 24)) <= 3.0
				var body = y >= 18 and Vector2(x - 24, (y - 28) * 0.9).length() <= 8.5
				if neck: img.set_pixel(x, y, Color(0.75, 0.82, 0.92))
				elif body: img.set_pixel(x, y, Color(0.28, 0.72, 0.95))
	elif kind == "key":
		for y in range(14, 34):
			for x in range(10, 38):
				var ring = Vector2(x - 16, y - 24).length() <= 6.5 and Vector2(x - 16, y - 24).length() >= 3.0
				var shaft = absf(float(y - 24)) <= 2.0 and x >= 22 and x <= 36
				var teeth = (x == 31 or x == 35) and y >= 24 and y <= 30
				if ring or shaft or teeth:
					img.set_pixel(x, y, Color(0.96, 0.78, 0.30))
	return ImageTexture.create_from_image(img)

func _make_friend_avatar_tex(border_col: Color, shirt_col: Color, has_glasses: bool) -> ImageTexture:
	var sz = 96
	var img = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var center = Vector2(48.0, 48.0)
	for y in range(sz):
		for x in range(sz):
			var d = Vector2(x, y).distance_to(center)
			if d <= 46.0 and d >= 41.5: img.set_pixel(x, y, border_col)
			elif d < 41.5:
				var col = Color(0.10, 0.08, 0.09, 1.0)
				if y > 62 and absf(x - 48.0) < (y - 44.0) * 1.15: col = shirt_col
				if Vector2((x - 48.0) / 14.0, (y - 42.0) / 17.0).length() <= 1.0:
					col = Color(0.84, 0.66, 0.52, 1.0)
					if y < 32 or (y < 38 and absf(x - 48.0) > 10.5): col = Color(0.10, 0.09, 0.08)
					if y >= 40 and y <= 43 and (absf(x - 42.0) < 2.2 or absf(x - 54.0) < 2.2): col = Color(0.08, 0.08, 0.10)
					if has_glasses and y >= 39 and y <= 45 and ((absf(x - 42.0) < 5.0 and absf(x - 42.0) > 3.2) or (absf(x - 54.0) < 5.0 and absf(x - 54.0) > 3.2)):
						col = Color(0.15, 0.15, 0.18)
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

func _make_seal_shape_tex(kind: String) -> ImageTexture:
	var sz = 48
	var img = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.06, 0.03, 0.03, 0.92))
	var c = Vector2(24.0, 24.0)
	var red_glow = Color(0.96, 0.16, 0.14)
	var red_dark = Color(0.55, 0.08, 0.08)
	var bone = Color(0.90, 0.78, 0.72)
	var gold = Color(0.98, 0.78, 0.28)
	for y in range(sz):
		for x in range(sz):
			var d = Vector2(x, y).distance_to(c)
			if d >= 20.5 and d <= 22.8:
				img.set_pixel(x, y, red_dark)
			elif kind == "key":
				var hole = Vector2(x - 24, y - 16).length() <= 6.5
				var body = absf(float(x - 24)) <= (3.2 + maxf(0.0, float(y - 20)) * 0.22) and y >= 20 and y <= 37
				if hole or body:
					img.set_pixel(x, y, Color(0.02, 0.01, 0.01))
				elif Vector2(x - 24, y - 16).length() <= 8.5 or (absf(float(x - 24)) <= (5.2 + maxf(0.0, float(y - 20)) * 0.22) and y >= 18 and y <= 39):
					img.set_pixel(x, y, gold)
			elif kind == "eye_triangle":
				if y >= 10 and y <= 36:
					var t_half = float(y - 10) * 0.65
					var dx = absf(float(x - 24))
					if dx <= t_half and (dx >= t_half - 2.6 or y >= 33):
						img.set_pixel(x, y, red_glow)
				var ey_d = Vector2((x - 24.0) / 8.5, (y - 25.0) / 4.2).length()
				if ey_d <= 1.0 and ey_d >= 0.72:
					img.set_pixel(x, y, red_glow)
				elif Vector2(x - 24, y - 25).length() <= 3.0:
					img.set_pixel(x, y, Color(1.0, 0.28, 0.22))
			elif kind == "skull":
				var cranium = Vector2((x - 24.0) / 11.5, (y - 20.0) / 10.5).length() <= 1.0
				var jaw = absf(float(x - 24)) <= 6.5 and y >= 26 and y <= 36
				if cranium or jaw:
					var eye_l = Vector2(x - 19, y - 22).length() <= 3.0
					var eye_r = Vector2(x - 29, y - 22).length() <= 3.0
					var nose = absf(float(x - 24)) <= 1.6 and y >= 26 and y <= 29
					var teeth = y >= 32 and y <= 35 and (x % 3 == 0)
					if eye_l or eye_r or nose or teeth:
						img.set_pixel(x, y, Color(0.18, 0.02, 0.02))
					else:
						img.set_pixel(x, y, bone)
			elif kind == "vortex":
				if d <= 16.5 and d >= 2.0:
					var ang = atan2(float(y - 24), float(x - 24)) + d * 0.36
					var arm = sin(ang * 3.0)
					if arm > 0.28:
						img.set_pixel(x, y, red_glow)
					elif arm > -0.1:
						img.set_pixel(x, y, red_dark)
			elif kind == "handprint":
				var palm = Vector2((x - 24.0) / 7.5, (y - 29.0) / 7.0).length() <= 1.0
				var f1 = absf(float(x - 15)) <= 1.5 and y >= 15 and y <= 27
				var f2 = absf(float(x - 20)) <= 1.5 and y >= 10 and y <= 24
				var f3 = absf(float(x - 25)) <= 1.5 and y >= 9 and y <= 24
				var f4 = absf(float(x - 30)) <= 1.5 and y >= 12 and y <= 25
				var thumb = Vector2((x - 33.5) / 3.8, (y - 28.0) / 2.2).length() <= 1.0
				if palm or f1 or f2 or f3 or f4 or thumb:
					img.set_pixel(x, y, red_glow)
	return ImageTexture.create_from_image(img)

func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.name = "BhangarhFortHUD"
	ui_layer.layer = 112
	add_child(ui_layer)

	var vig_tex = load("res://textures/vignette.png")
	if vig_tex:
		var vig = TextureRect.new()
		vig.set_anchors_preset(Control.PRESET_FULL_RECT)
		vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vig.texture = vig_tex
		vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		vig.stretch_mode = TextureRect.STRETCH_SCALE
		vig.modulate = Color(1.0, 1.0, 1.0, 0.50)
		ui_layer.add_child(vig)

	# 1. TOP-LEFT: Character Portrait + Active Role Badge + Crimson HP Bar + Stamina Bar
	var tl_panel = PanelContainer.new()
	tl_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	tl_panel.offset_left = 14; tl_panel.offset_top = 12
	tl_panel.offset_right = 282; tl_panel.offset_bottom = 86
	tl_panel.visible = false
	tl_panel.add_theme_stylebox_override("panel", _h_style("obsidian", 8, 2))
	ui_layer.add_child(tl_panel)
	hud_gameplay_nodes.append(tl_panel)

	skip_intro_btn = Button.new()
	skip_intro_btn.text = "⏭️ SKIP INTRO"
	skip_intro_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	skip_intro_btn.offset_left = 16; skip_intro_btn.offset_top = 14
	skip_intro_btn.offset_right = 158; skip_intro_btn.offset_bottom = 50
	skip_intro_btn.focus_mode = Control.FOCUS_NONE
	skip_intro_btn.add_theme_font_size_override("font_size", 12)
	skip_intro_btn.add_theme_stylebox_override("normal", _h_style("ember_btn", 8, 2))
	skip_intro_btn.add_theme_color_override("font_color", Color(1.0, 0.92, 0.82))
	skip_intro_btn.pressed.connect(_skip_to_gameplay)
	ui_layer.add_child(skip_intro_btn)

	view_toggle_btn = Button.new()
	view_toggle_btn.text = "👁️ [V] 3RD VIEW"
	view_toggle_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
	view_toggle_btn.offset_left = 14; view_toggle_btn.offset_top = 92
	view_toggle_btn.offset_right = 154; view_toggle_btn.offset_bottom = 124
	view_toggle_btn.visible = false
	view_toggle_btn.focus_mode = Control.FOCUS_NONE
	view_toggle_btn.add_theme_font_size_override("font_size", 11)
	view_toggle_btn.add_theme_stylebox_override("normal", _h_style("gold_plaque", 7, 2))
	view_toggle_btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62))
	view_toggle_btn.pressed.connect(_toggle_camera_view)
	ui_layer.add_child(view_toggle_btn)
	hud_gameplay_nodes.append(view_toggle_btn)

	# Centered Cinematic "BHANGARH" Establishing Overlay (shown during overhead swoop)
	intro_title_overlay = CenterContainer.new()
	intro_title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	intro_title_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	intro_title_overlay.visible = false
	ui_layer.add_child(intro_title_overlay)
	var it_vb = VBoxContainer.new(); it_vb.alignment = BoxContainer.ALIGNMENT_CENTER; it_vb.add_theme_constant_override("separation", 6)
	intro_title_overlay.add_child(it_vb)
	var it_h1 = Label.new(); it_h1.text = "B H A N G A R H"
	it_h1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	it_h1.add_theme_font_size_override("font_size", 54)
	it_h1.add_theme_color_override("font_color", Color(0.98, 0.96, 0.92))
	it_h1.add_theme_color_override("font_shadow_color", Color(0.02, 0.04, 0.14, 0.92))
	it_h1.add_theme_constant_override("shadow_offset_y", 4)
	it_vb.add_child(it_h1)
	var it_sub = Label.new(); it_sub.text = "राजस्थान  •  सूरज ढल चुका है — यहाँ रात में कोई नहीं रुकता"
	it_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	it_sub.add_theme_font_size_override("font_size", 16)
	it_sub.add_theme_color_override("font_color", Color(0.84, 0.88, 0.98))
	it_vb.add_child(it_sub)

	var tl_hb = HBoxContainer.new()
	tl_hb.add_theme_constant_override("separation", 10)
	tl_panel.add_child(tl_hb)

	var p_frame = PanelContainer.new()
	p_frame.custom_minimum_size = Vector2(54, 54)
	p_frame.add_theme_stylebox_override("panel", _h_style("gold_plaque", 6, 2))
	tl_hb.add_child(p_frame)
	hud_portrait_rect = TextureRect.new()
	hud_portrait_rect.texture = tex_avatar_player
	hud_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hud_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p_frame.add_child(hud_portrait_rect)

	var bars_vb = VBoxContainer.new()
	bars_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	bars_vb.add_theme_constant_override("separation", 5)
	tl_hb.add_child(bars_vb)

	hud_char_badge_lbl = Label.new()
	hud_char_badge_lbl.text = "🧭 PROTAGONIST"
	hud_char_badge_lbl.add_theme_font_size_override("font_size", 11)
	hud_char_badge_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
	bars_vb.add_child(hud_char_badge_lbl)

	var hp_bg = ColorRect.new(); hp_bg.custom_minimum_size = Vector2(180, 11); hp_bg.color = Color(0.14, 0.04, 0.04)
	bars_vb.add_child(hp_bg)
	hp_fill = ColorRect.new(); hp_fill.set_anchors_preset(Control.PRESET_FULL_RECT); hp_fill.color = Color(0.76, 0.14, 0.12)
	hp_bg.add_child(hp_fill)

	var st_bg = ColorRect.new(); st_bg.custom_minimum_size = Vector2(180, 8); st_bg.color = Color(0.12, 0.10, 0.08)
	bars_vb.add_child(st_bg)
	stam_fill = ColorRect.new(); stam_fill.set_anchors_preset(Control.PRESET_FULL_RECT); stam_fill.color = Color(0.86, 0.80, 0.66)
	st_bg.add_child(stam_fill)

	# 2. TOP-CENTER: Horizontal Compass Bar (W - N - E) + TEAM ASSIGNMENTS & CHARACTER SWITCHER
	compass_ctrl = BhangarhCompass.new()
	compass_ctrl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	compass_ctrl.offset_left = -210; compass_ctrl.offset_top = 12
	compass_ctrl.offset_right = 210; compass_ctrl.offset_bottom = 42
	compass_ctrl.visible = false
	compass_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(compass_ctrl)
	hud_gameplay_nodes.append(compass_ctrl)

	team_switcher_panel = PanelContainer.new()
	team_switcher_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	team_switcher_panel.offset_left = -335; team_switcher_panel.offset_top = 46
	team_switcher_panel.offset_right = 335; team_switcher_panel.offset_bottom = 136
	team_switcher_panel.visible = false
	team_switcher_panel.add_theme_stylebox_override("panel", _h_style("obsidian", 10, 2))
	ui_layer.add_child(team_switcher_panel)

	var ts_vb = VBoxContainer.new()
	ts_vb.add_theme_constant_override("separation", 4)
	team_switcher_panel.add_child(ts_vb)

	var ts_hdr = HBoxContainer.new()
	ts_hdr.add_theme_constant_override("separation", 8)
	ts_vb.add_child(ts_hdr)

	var ts_title = Label.new()
	ts_title.text = "⚔️ SEAL PATTERN ASSIGNMENTS — TAP CHARACTER (OR [TAB]) TO SWITCH"
	ts_title.add_theme_font_size_override("font_size", 10)
	ts_title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.38))
	ts_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ts_hdr.add_child(ts_title)

	team_progress_lbl = Label.new()
	team_progress_lbl.text = "0 / 5 FOUND"
	team_progress_lbl.add_theme_font_size_override("font_size", 10)
	team_progress_lbl.add_theme_color_override("font_color", Color(0.95, 0.62, 0.48))
	ts_hdr.add_child(team_progress_lbl)

	var seal_btn = Button.new()
	seal_btn.text = "👁️ SEAL"
	seal_btn.custom_minimum_size = Vector2(72, 22)
	seal_btn.focus_mode = Control.FOCUS_NONE
	seal_btn.add_theme_font_size_override("font_size", 10)
	seal_btn.add_theme_stylebox_override("normal", _h_style("ember_btn", 6, 1))
	seal_btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.78))
	seal_btn.pressed.connect(_toggle_seal_modal)
	ts_hdr.add_child(seal_btn)

	var ts_row = HBoxContainer.new()
	ts_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ts_row.add_theme_constant_override("separation", 6)
	ts_vb.add_child(ts_row)

	var switcher_defs = [
		{"id": "player", "name": "YOU",    "role": "KEY",    "shape": "key",          "av": tex_avatar_player},
		{"id": "sahil",  "name": "SAHIL",  "role": "EYE",    "shape": "eye_triangle", "av": tex_avatar_sahil},
		{"id": "aashu",  "name": "AASHU",  "role": "SKULL",  "shape": "skull",        "av": tex_avatar_aashu},
		{"id": "daksh",  "name": "DAKSH",  "role": "VORTEX", "shape": "vortex",       "av": tex_avatar_daksh},
		{"id": "shivam", "name": "SHIVAM", "role": "HAND",   "shape": "handprint",    "av": tex_avatar_shivam}
	]
	for sd in switcher_defs:
		var cid: String = sd["id"]
		var card = PanelContainer.new()
		card.custom_minimum_size = Vector2(124, 52)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.add_theme_stylebox_override("panel", _h_style("gold_plaque" if cid == "player" else "obsidian", 7, 2))
		card.gui_input.connect(func(ev: InputEvent):
			if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed):
				_switch_character(cid)
		)
		ts_row.add_child(card)
		team_card_panels[cid] = card

		var chb = HBoxContainer.new()
		chb.add_theme_constant_override("separation", 5)
		chb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(chb)

		var cav = TextureRect.new()
		cav.custom_minimum_size = Vector2(28, 28)
		cav.texture = sd["av"]
		cav.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cav.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cav.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chb.add_child(cav)

		var cvb = VBoxContainer.new()
		cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cvb.alignment = BoxContainer.ALIGNMENT_CENTER
		cvb.add_theme_constant_override("separation", 0)
		cvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chb.add_child(cvb)

		var c_nm = Label.new()
		c_nm.text = sd["name"]
		c_nm.add_theme_font_size_override("font_size", 11)
		c_nm.add_theme_color_override("font_color", Color(1.0, 0.92, 0.72))
		c_nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_child(c_nm)

		var c_st = Label.new()
		c_st.text = sd["role"]
		c_st.add_theme_font_size_override("font_size", 10)
		c_st.add_theme_color_override("font_color", Color(0.95, 0.56, 0.42))
		c_st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_child(c_st)
		team_card_status_lbls[cid] = c_st

		var sic = TextureRect.new()
		sic.custom_minimum_size = Vector2(28, 28)
		sic.texture = _make_seal_shape_tex(sd["shape"])
		sic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chb.add_child(sic)

	# 3. TOP-RIGHT: Circular Tactical Minimap + Objective Quest Box cleanly below Checkpoint HUD!
	minimap_ctrl = BhangarhMinimap.new()
	minimap_ctrl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap_ctrl.offset_left = -182; minimap_ctrl.offset_top = 60
	minimap_ctrl.offset_right = -16; minimap_ctrl.offset_bottom = 226
	minimap_ctrl.visible = false
	minimap_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(minimap_ctrl)
	hud_gameplay_nodes.append(minimap_ctrl)

	var q_panel = PanelContainer.new()
	q_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	q_panel.offset_left = -275; q_panel.offset_top = 232
	q_panel.offset_right = -16; q_panel.offset_bottom = 304
	q_panel.visible = false
	q_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q_panel.add_theme_stylebox_override("panel", _h_style("obsidian", 8, 2))
	ui_layer.add_child(q_panel)
	hud_gameplay_nodes.append(q_panel)

	var q_vb = VBoxContainer.new()
	q_vb.add_theme_constant_override("separation", 3)
	q_panel.add_child(q_vb)
	quest_title_lbl = Label.new()
	quest_title_lbl.text = "◆ Explore Bhangarh Fort"
	quest_title_lbl.add_theme_font_size_override("font_size", 14)
	quest_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.36))
	q_vb.add_child(quest_title_lbl)
	quest_desc_lbl = Label.new()
	quest_desc_lbl.text = current_objective
	quest_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_desc_lbl.add_theme_font_size_override("font_size", 12)
	quest_desc_lbl.add_theme_color_override("font_color", Color(0.92, 0.88, 0.80))
	q_vb.add_child(quest_desc_lbl)

	# 4. BOTTOM-LEFT: 4-Slot Hotbar [1 Torch, 2 Medkit, 3 Flask, 4 Key]
	var hb_bar = HBoxContainer.new()
	hb_bar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hb_bar.offset_left = 18; hb_bar.offset_top = -78
	hb_bar.offset_right = 278; hb_bar.offset_bottom = -16
	hb_bar.visible = false
	hb_bar.add_theme_constant_override("separation", 8)
	ui_layer.add_child(hb_bar)
	hud_gameplay_nodes.append(hb_bar)

	var slot_defs = [
		{"num": "1", "tex": _make_slot_icon_tex("flashlight"), "show": true},
		{"num": "2", "tex": _make_slot_icon_tex("medkit"), "show": false},
		{"num": "3", "tex": _make_slot_icon_tex("potion"), "show": false},
		{"num": "4", "tex": _make_slot_icon_tex("key"), "show": false}
	]
	for idx in range(4):
		var slot = PanelContainer.new()
		slot.custom_minimum_size = Vector2(56, 56)
		slot.add_theme_stylebox_override("panel", _h_style("gold_plaque" if idx == 0 else "obsidian", 6, 2))
		var s_idx = idx + 1
		slot.gui_input.connect(func(ev: InputEvent):
			if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
				_select_hotbar_slot(s_idx)
		)
		hb_bar.add_child(slot)
		hotbar_slots.append(slot)

		var ic = TextureRect.new()
		ic.texture = slot_defs[idx]["tex"]
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.visible = slot_defs[idx]["show"]
		slot.add_child(ic)
		hotbar_icons.append(ic)

		var nl = Label.new()
		nl.text = slot_defs[idx]["num"]
		nl.add_theme_font_size_override("font_size", 11)
		nl.add_theme_color_override("font_color", Color(0.92, 0.84, 0.65))
		slot.add_child(nl)

	# 5. INTERACT PROMPT & TOAST & SUBTITLES
	interact_prompt = PanelContainer.new()
	interact_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	interact_prompt.offset_left = -210; interact_prompt.offset_top = -170
	interact_prompt.offset_right = 210; interact_prompt.offset_bottom = -126
	interact_prompt.visible = false
	interact_prompt.add_theme_stylebox_override("panel", _h_style("gold_plaque", 10, 2))
	interact_prompt.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			_trigger_nearest_interact()
	)
	ui_layer.add_child(interact_prompt)
	interact_lbl = Label.new()
	interact_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interact_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	interact_lbl.add_theme_font_size_override("font_size", 15)
	interact_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56))
	interact_prompt.add_child(interact_lbl)

	toast_panel = PanelContainer.new()
	toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_panel.offset_left = -290; toast_panel.offset_top = 142
	toast_panel.offset_right = 290; toast_panel.offset_bottom = 186
	toast_panel.visible = false
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.add_theme_stylebox_override("panel", _h_style("obsidian", 8, 2))
	ui_layer.add_child(toast_panel)
	toast_lbl = Label.new()
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_lbl.add_theme_font_size_override("font_size", 14)
	toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.58))
	toast_panel.add_child(toast_lbl)

	subtitle_panel = PanelContainer.new()
	subtitle_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	subtitle_panel.offset_left = 200; subtitle_panel.offset_top = -146
	subtitle_panel.offset_right = -200; subtitle_panel.offset_bottom = -16
	subtitle_panel.visible = false
	subtitle_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	subtitle_panel.add_theme_stylebox_override("panel", _h_style("parchment_tex", 10, 2))
	subtitle_panel.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed):
			_advance_dialogue()
	)
	ui_layer.add_child(subtitle_panel)
	var sub_hb = HBoxContainer.new(); sub_hb.add_theme_constant_override("separation", 12)
	subtitle_panel.add_child(sub_hb)
	avatar_rect = TextureRect.new(); avatar_rect.custom_minimum_size = Vector2(76, 76)
	avatar_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; avatar_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sub_hb.add_child(avatar_rect)
	var svb = VBoxContainer.new(); svb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_hb.add_child(svb)
	speaker_lbl = Label.new(); speaker_lbl.add_theme_font_size_override("font_size", 15)
	svb.add_child(speaker_lbl)
	dialogue_lbl = Label.new(); dialogue_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_lbl.add_theme_font_size_override("font_size", 17)
	dialogue_lbl.add_theme_color_override("font_color", Color(0.96, 0.92, 0.84))
	svb.add_child(dialogue_lbl)
	advance_tip_lbl = Label.new(); advance_tip_lbl.text = "▶ [TAP / CLICK / SPACE TO CONTINUE]"
	advance_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	advance_tip_lbl.add_theme_font_size_override("font_size", 12)
	advance_tip_lbl.add_theme_color_override("font_color", Color(0.98, 0.78, 0.40))
	svb.add_child(advance_tip_lbl)

	# Seal Pattern Reference Popup Modal (Opened via Top-Center "👁️ SEAL" button)
	gate_pattern_modal = PanelContainer.new()
	gate_pattern_modal.set_anchors_preset(Control.PRESET_CENTER)
	gate_pattern_modal.offset_left = -210; gate_pattern_modal.offset_top = -235
	gate_pattern_modal.offset_right = 210; gate_pattern_modal.offset_bottom = 235
	gate_pattern_modal.visible = false
	gate_pattern_modal.add_theme_stylebox_override("panel", _h_style("obsidian", 12, 3))
	ui_layer.add_child(gate_pattern_modal)
	var gp_vb = VBoxContainer.new(); gp_vb.add_theme_constant_override("separation", 8)
	gate_pattern_modal.add_child(gp_vb)
	var gp_t = Label.new(); gp_t.text = "🔱 MAIN GATE OCCULT SEAL"
	gp_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; gp_t.add_theme_font_size_override("font_size", 15)
	gp_t.add_theme_color_override("font_color", Color(1.0, 0.84, 0.38)); gp_vb.add_child(gp_t)
	var gp_img = TextureRect.new(); gp_img.custom_minimum_size = Vector2(360, 340)
	gp_img.texture = load("res://textures/bhangarh_gate_seal.jpg")
	gp_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; gp_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gp_vb.add_child(gp_img)
	var gp_desc = Label.new(); gp_desc.text = "🔺 Eye (Sahil) • 💀 Skull (Aashu) • 🌀 Vortex (Daksh) • 🖐️ Hand (Shivam) • 🔑 Key (You)"
	gp_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; gp_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gp_desc.add_theme_font_size_override("font_size", 11); gp_desc.add_theme_color_override("font_color", Color(0.95, 0.88, 0.78))
	gp_vb.add_child(gp_desc)
	var gp_cls = Button.new(); gp_cls.text = "✖ CLOSE"; gp_cls.custom_minimum_size = Vector2(140, 34)
	gp_cls.focus_mode = Control.FOCUS_NONE
	gp_cls.add_theme_stylebox_override("normal", _h_style("ember_btn", 8, 2))
	gp_cls.pressed.connect(_toggle_seal_modal); gp_vb.add_child(gp_cls)

	# 6. CHAPTER COMPLETE CARD (Arrived Together at Main Fort Gate)
	end_card = PanelContainer.new()
	end_card.set_anchors_preset(Control.PRESET_CENTER)
	end_card.offset_left = -355; end_card.offset_top = -175
	end_card.offset_right = 355; end_card.offset_bottom = 175
	end_card.visible = false
	end_card.add_theme_stylebox_override("panel", _h_style("parchment_tex", 14, 3))
	ui_layer.add_child(end_card)
	var ec_vb = VBoxContainer.new(); ec_vb.alignment = BoxContainer.ALIGNMENT_CENTER; ec_vb.add_theme_constant_override("separation", 14)
	end_card.add_child(ec_vb)
	var ec_t = Label.new(); ec_t.text = "🏰 भानगढ़ किले के मुख्य द्वार तक पहुँच गए!"
	ec_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; ec_t.add_theme_font_size_override("font_size", 20)
	ec_t.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36)); ec_vb.add_child(ec_t)
	var ec_d = Label.new()
	ec_d.text = "गाड़ी से उतरकर, अपनी-अपनी फ्लैशलाइट जलाकर पाँचों दोस्त\nघोर अंधेरे में भानगढ़ के मुख्य द्वार तक आ चुके हैं!\nअब आगे इसके अंदर क्या होगा — बताओ अगला सीन!"
	ec_d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; ec_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ec_d.add_theme_font_size_override("font_size", 15); ec_d.add_theme_color_override("font_color", Color(0.96, 0.90, 0.82))
	ec_vb.add_child(ec_d)
	var ec_btns = HBoxContainer.new(); ec_btns.alignment = BoxContainer.ALIGNMENT_CENTER; ec_btns.add_theme_constant_override("separation", 12)
	ec_vb.add_child(ec_btns)
	var roam = Button.new(); roam.text = "🔍 EXPLORE RUINS"; roam.custom_minimum_size = Vector2(180, 44)
	roam.add_theme_stylebox_override("normal", _h_style("gold_plaque", 10, 2)); roam.add_theme_color_override("font_color", Color(0.98, 0.88, 0.62))
	roam.pressed.connect(func():
		end_card.visible = false
		current_phase = FortPhase.FREE_ROAM
		stage_complete = false
		current_objective = "Free Roam: Search East Baori Stepwell for Key & unlock Gate."
		objective_target = Vector3(34.0, 0.0, -54.0)
		quest_desc_lbl.text = current_objective
		if CheckpointManager: CheckpointManager.set_controls_suppressed(false)
	); ec_btns.add_child(roam)
	var rep = Button.new(); rep.text = "🔄 REPLAY"; rep.custom_minimum_size = Vector2(145, 44)
	rep.add_theme_stylebox_override("normal", _h_style("gold_plaque", 10, 2)); rep.add_theme_color_override("font_color", Color(0.98, 0.88, 0.62))
	rep.pressed.connect(func(): get_tree().reload_current_scene()); ec_btns.add_child(rep)
	var men = Button.new(); men.text = "🏛️ CHECKPOINTS"; men.custom_minimum_size = Vector2(175, 44)
	men.add_theme_stylebox_override("normal", _h_style("ember_btn", 10, 2)); men.add_theme_color_override("font_color", Color(1.0, 0.94, 0.86))
	men.pressed.connect(func():
		if CheckpointManager: CheckpointManager.open_menu()
	); ec_btns.add_child(men)

# ==============================================================
# 6. ARRIVAL CUTSCENE, GROUP DISCUSSION, GAMEPLAY & PHYSICS
# ==============================================================
func _start_arrival_cutscene() -> void:
	current_phase = FortPhase.CUTSCENE_ARRIVE
	stage_complete = false
	flashlight_on = false
	if flashlight: flashlight.visible = false
	if p_torch_mesh: p_torch_mesh.visible = false
	if cut_cam: cut_cam.current = true
	if cam: cam.current = false
	for n in hud_gameplay_nodes:
		if n: n.visible = false
	if skip_intro_btn: skip_intro_btn.visible = true

	# Place SUV back down dark Approach Road, headlights piercing pitch blackness
	if suv_root:
		suv_root.position = Vector3(2.9, 0.06, 56.0)
		suv_root.rotation_degrees = Vector3(0.0, 0.0, 0.0)
	if suv_door_l: suv_door_l.rotation_degrees = Vector3.ZERO
	if suv_door_r: suv_door_r.rotation_degrees = Vector3.ZERO
	for sp in suv_hl_spots: sp.visible = true
	for hm in suv_hl_meshes: hm.visible = true
	if cut_player: cut_player.visible = false
	for f in friends_data:
		var fn: Node3D = f["node"]
		fn.visible = false
		if f.get("torch_pivot"): f["torch_pivot"].visible = false
		if f.get("spot"): f["spot"].visible = false

	if cut_cam:
		bhangarh_overhead_active = true
		cut_cam.position = Vector3(0.0, 12.8, 22.0)
		cut_cam.look_at(Vector3(0.0, 4.2, -165.0), Vector3.UP)
	if intro_title_overlay:
		intro_title_overlay.visible = true
		intro_title_overlay.modulate.a = 0.0
		var tw_t = create_tween()
		tw_t.tween_property(intro_title_overlay, "modulate:a", 1.0, 0.8)

	await get_tree().create_timer(2.4).timeout
	if current_phase != FortPhase.CUTSCENE_ARRIVE: return

	if intro_title_overlay:
		var tw_out = create_tween()
		tw_out.tween_property(intro_title_overlay, "modulate:a", 0.0, 0.65)
	if cut_cam:
		var tw_swoop = create_tween()
		tw_swoop.tween_property(cut_cam, "position", Vector3(-4.2, 2.25, 24.5), 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await get_tree().create_timer(1.35).timeout
	if current_phase != FortPhase.CUTSCENE_ARRIVE: return
	if intro_title_overlay: intro_title_overlay.visible = false
	bhangarh_overhead_active = false

	suv_rolling = true
	if audio_engine and audio_engine.stream: audio_engine.play()

	var tw_car = create_tween()
	tw_car.set_parallel(true)
	tw_car.tween_property(suv_root, "position", Vector3(2.9, 0.06, 31.6), 3.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_car.tween_property(suv_root, "rotation_degrees:y", -14.0, 1.3).set_delay(1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(3.2).timeout
	if current_phase != FortPhase.CUTSCENE_ARRIVE: return

	# Brake to stop & switch off headlights -> Pitch dark!
	suv_rolling = false
	if audio_engine: audio_engine.stop()
	for sp in suv_hl_spots: sp.visible = false
	for hm in suv_hl_meshes: hm.visible = false
	if audio_click and audio_click.stream: audio_click.play()

	await get_tree().create_timer(0.45).timeout
	if current_phase != FortPhase.CUTSCENE_ARRIVE: return

	# Open SUV doors & step all 5 friends out with backpacks (flashlights still in bags)
	if audio_door_open and audio_door_open.stream: audio_door_open.play()
	var tw_doors = create_tween(); tw_doors.set_parallel(true)
	if suv_door_l: tw_doors.tween_property(suv_door_l, "rotation_degrees:y", -64.0, 0.52)
	if suv_door_r: tw_doors.tween_property(suv_door_r, "rotation_degrees:y", 64.0, 0.52)

	if cut_cam:
		cut_cam.position = Vector3(-4.8, 2.15, 22.0)
		cut_cam.look_at(Vector3(0.5, 1.25, 29.0), Vector3.UP)

	var walk_targets: Array[Dictionary] = []
	if cut_player:
		cut_player.position = Vector3(1.1, 0.0, 30.6)
		cut_player.rotation.y = PI
		cut_player.visible = true
		walk_targets.append({"node": cut_player, "dest": Vector3(0.0, 0.0, 22.8)})

	for f in friends_data:
		var fn: Node3D = f["node"]
		var lx: float = f.get("lane_x", 0.0)
		var lz: float = f.get("lane_z", -1.5)
		fn.position = Vector3(clampf(1.6 + lx * 0.48, -3.5, 4.2), 0.0, 30.9 + absf(lx) * 0.35)
		fn.rotation.y = PI
		fn.visible = true
		f["pos"] = fn.position
		walk_targets.append({"node": fn, "dest": Vector3(lx, 0.0, 22.8 + lz)})

	await get_tree().create_timer(0.55).timeout
	if current_phase != FortPhase.CUTSCENE_ARRIVE: return

	# Close doors & all 5 walk together into dark outer courtyard
	if audio_door_close and audio_door_close.stream: audio_door_close.play()
	var tw_close = create_tween(); tw_close.set_parallel(true)
	if suv_door_l: tw_close.tween_property(suv_door_l, "rotation_degrees:y", 0.0, 0.45)
	if suv_door_r: tw_close.tween_property(suv_door_r, "rotation_degrees:y", 0.0, 0.45)

	friends_walking = true
	var tw_walk = create_tween(); tw_walk.set_parallel(true)
	for wt in walk_targets:
		tw_walk.tween_property(wt["node"], "position", wt["dest"], 2.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if cut_cam:
		tw_walk.tween_property(cut_cam, "position", Vector3(0.0, 2.05, 16.5), 2.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	await get_tree().create_timer(2.4).timeout
	if current_phase != FortPhase.CUTSCENE_ARRIVE: return

	friends_walking = false
	for cn in all_cast_cutscene:
		_reset_cast_pose(cn)
	for f in friends_data:
		f["pos"] = f["node"].position
	if cut_cam:
		cut_cam.look_at(Vector3(0.0, 1.32, 22.2), Vector3.UP)

	_run_dialogue_sequence()

func _reset_cast_pose(person: Node3D) -> void:
	if not person: return
	for nm in ["ArmL_Pivot", "ArmR_Pivot", "LegL_Pivot", "LegR_Pivot"]:
		var pv: Node3D = person.get_node_or_null(nm)
		if pv: pv.rotation.x = 0.0

func _run_dialogue_sequence() -> void:
	current_phase = FortPhase.GROUP_DISCUSS
	active_dialogues = [
		{"spk": "😎 दक्ष (DAKSH)", "av": tex_avatar_daksh, "col": Color(0.28, 0.95, 0.72), "v": "bf_c1_dark", "txt": "\"भाई यहाँ तो पूरा घोर अंधेरा है!\""},
		{"spk": "🔥 शिवम (SHIVAM)", "av": tex_avatar_shivam, "col": Color(1.0, 0.62, 0.28), "v": "bf_c2_lights", "txt": "\"हाँ, तो तुझे क्या लगा था यहाँ पर हमारे स्वागत में लाइट्स लगी होंगी?\""},
		{"spk": "👓 आशुतोष (AASHUTOSH)", "av": tex_avatar_aashu, "col": Color(0.45, 0.82, 1.0), "v": "bf_c3_haunted", "txt": "\"भाई साहब, ऐसे ही थोड़ी इस जगह को इंडिया की मोस्ट हॉन्टेड प्लेस बोलते हैं!\""},
		{"spk": "🎒 साहिल (SAHIL)", "av": tex_avatar_sahil, "col": Color(1.0, 0.82, 0.42), "v": "bf_c4_whatnow", "txt": "\"चलो, अब करना क्या है?\""},
		{"spk": "🧭 तुम (PROTAGONIST)", "av": tex_avatar_player, "col": Color(0.98, 0.88, 0.56), "v": "bf_c5_getflash", "txt": "\"सबसे पहले तो सब अपनी-अपनी बैग से फ्लैशलाइट निकालो!\""},
		{"spk": "😎 दक्ष (DAKSH)", "av": tex_avatar_daksh, "col": Color(0.28, 0.95, 0.72), "v": "bf_c6_takingout", "txt": "\"अरे हाँ भाई, अभी निकालते हैं!\""}
	]
	dialogue_idx = 0
	dialogue_done_cb = Callable(self, "_animate_draw_flashlights")
	_show_current_dialogue()

func _show_current_dialogue() -> void:
	if not subtitle_panel or dialogue_idx >= active_dialogues.size(): return
	var d = active_dialogues[dialogue_idx]
	subtitle_panel.visible = true
	speaker_lbl.text = d["spk"]
	speaker_lbl.add_theme_color_override("font_color", d["col"])
	dialogue_lbl.text = d["txt"]
	avatar_rect.texture = d["av"]
	if advance_tip_lbl: advance_tip_lbl.visible = true
	_play_voice(d["v"])
	can_advance_dialogue = false
	var my_idx = dialogue_idx
	await get_tree().create_timer(0.35).timeout
	if current_phase == FortPhase.GROUP_DISCUSS and dialogue_idx == my_idx:
		can_advance_dialogue = true

func _advance_dialogue() -> void:
	if not subtitle_panel or not subtitle_panel.visible or not can_advance_dialogue: return
	if active_dialogues.is_empty(): return
	can_advance_dialogue = false
	dialogue_idx += 1
	if dialogue_idx < active_dialogues.size():
		_show_current_dialogue()
	else:
		subtitle_panel.visible = false
		active_dialogues.clear()
		if dialogue_done_cb.is_valid():
			dialogue_done_cb.call()

func _animate_draw_flashlights() -> void:
	if current_phase != FortPhase.GROUP_DISCUSS: return
	current_phase = FortPhase.DRAW_FLASHLIGHTS

	# Reach behind to backpacks
	var tw_reach = create_tween(); tw_reach.set_parallel(true)
	for cn in all_cast_cutscene:
		var ar: Node3D = cn.get_node_or_null("ArmR_Pivot")
		if ar: tw_reach.tween_property(ar, "rotation:x", 0.72, 0.42)
	await get_tree().create_timer(0.48).timeout
	if current_phase != FortPhase.DRAW_FLASHLIGHTS: return

	# Pull out torches & raise arms forward
	var tw_pull = create_tween(); tw_pull.set_parallel(true)
	for cn in all_cast_cutscene:
		var tp: Node3D = cn.get_node_or_null("TorchPivot")
		if tp: tp.visible = true
		var ar: Node3D = cn.get_node_or_null("ArmR_Pivot")
		if ar: tw_pull.tween_property(ar, "rotation:x", -1.35, 0.45)

	# Swing camera behind group so user sees all 5 beams light up the fort!
	if cut_cam:
		var tw_cam = create_tween()
		tw_cam.tween_property(cut_cam, "position", Vector3(0.0, 2.35, 26.8), 0.75).set_trans(Tween.TRANS_SINE)

	await get_tree().create_timer(0.55).timeout
	if current_phase != FortPhase.DRAW_FLASHLIGHTS: return
	if cut_cam:
		cut_cam.look_at(Vector3(0.0, 1.35, 8.0), Vector3.UP)

	# Turn ON all 5 flashlights one by one with click SFX
	for cn in all_cast_cutscene:
		if current_phase != FortPhase.DRAW_FLASHLIGHTS: return
		var sp: SpotLight3D = cn.get_node_or_null("TorchPivot/SpotLight3D")
		if sp: sp.visible = true
		if audio_click and audio_click.stream: audio_click.play()
		await get_tree().create_timer(0.16).timeout
	if current_phase != FortPhase.DRAW_FLASHLIGHTS: return

	await get_tree().create_timer(0.35).timeout
	if current_phase != FortPhase.DRAW_FLASHLIGHTS: return

	# Final line before gameplay: Sahil rallies everyone forward
	current_phase = FortPhase.GROUP_DISCUSS
	active_dialogues = [
		{"spk": "🎒 साहिल (SAHIL)", "av": tex_avatar_sahil, "col": Color(1.0, 0.82, 0.42), "v": "bf_c7_forward", "txt": "\"चलो भाई लोग, अब हिम्मत जुटाते हैं और आगे बढ़ते हैं!\""}
	]
	dialogue_idx = 0
	dialogue_done_cb = Callable(self, "_enter_walk_to_gate")
	_show_current_dialogue()

func _skip_to_gameplay() -> void:
	_enter_walk_to_gate()

func _enter_walk_to_gate() -> void:
	if current_phase in [FortPhase.WALK_TO_GATE, FortPhase.FREE_ROAM, FortPhase.GATE_ARRIVED]:
		return
	current_phase = FortPhase.WALK_TO_GATE
	suv_rolling = false
	friends_walking = false
	can_advance_dialogue = false
	active_dialogues.clear()
	if audio_engine: audio_engine.stop()

	# Park SUV cleanly
	if suv_root:
		suv_root.position = Vector3(2.9, 0.06, 31.6)
		suv_root.rotation_degrees = Vector3(0.0, -14.0, 0.0)
	if suv_door_l: suv_door_l.rotation_degrees = Vector3.ZERO
	if suv_door_r: suv_door_r.rotation_degrees = Vector3.ZERO
	for sp in suv_hl_spots: sp.visible = false
	for hm in suv_hl_meshes: hm.visible = false

	if subtitle_panel: subtitle_panel.visible = false
	if skip_intro_btn: skip_intro_btn.visible = false
	if intro_title_overlay: intro_title_overlay.visible = false
	bhangarh_overhead_active = false
	if cut_player: cut_player.visible = false
	if cut_cam: cut_cam.current = false
	if cam: cam.current = true

	# Activate playable Protagonist with flashlight ON
	player_body.position = Vector3(0.0, 0.0, 22.8)
	player_yaw = 0.0
	cam_pitch = 0.04
	flashlight_on = true
	if flashlight: flashlight.visible = true
	_apply_camera_view_mode()

	# Position all 4 companions alongside player with torches ON
	for f in friends_data:
		var fn: Node3D = f["node"]
		var lx: float = f.get("lane_x", 0.0)
		var lz: float = f.get("lane_z", -1.5)
		fn.position = Vector3(lx, 0.0, 22.8 + lz)
		fn.rotation.y = PI
		fn.visible = true
		f["pos"] = fn.position
		_reset_cast_pose(fn)
		if f.get("arm_r"): f["arm_r"].rotation.x = -1.35
		if f.get("torch_pivot"): f["torch_pivot"].visible = true
		if f.get("spot"): f["spot"].visible = true

	for n in hud_gameplay_nodes:
		if n: n.visible = true
	if quest_desc_lbl: quest_desc_lbl.text = current_objective
	if CheckpointManager: CheckpointManager.set_controls_suppressed(false)
	_show_toast("🔦 सबकी टॉर्च चालू है! दोस्तों के साथ सीधे मुख्य द्वार (N) तक चलो!", 4.2)

func _toggle_seal_modal() -> void:
	if gate_pattern_modal:
		gate_pattern_modal.visible = not gate_pattern_modal.visible

func _toggle_camera_view() -> void:
	if current_phase in [FortPhase.CUTSCENE_ARRIVE, FortPhase.GROUP_DISCUSS, FortPhase.DRAW_FLASHLIGHTS, FortPhase.GATE_INSPECT]:
		return
	third_person_view = not third_person_view
	_apply_camera_view_mode()
	if audio_click and audio_click.stream: audio_click.play()

func _apply_camera_view_mode() -> void:
	if not cam or not cam_pivot: return
	var force_fp = (current_phase == FortPhase.GATE_INSPECT)
	var use_3rd = third_person_view and not force_fp
	if use_3rd:
		cam.position = Vector3(0.55, 0.72, 3.65)
		if hero_vis_root:
			hero_vis_root.visible = true
			var show_id = active_char_id if (current_phase == FortPhase.TEAM_HUNT and hero_vis_models.has(active_char_id)) else "player"
			for cid in hero_vis_models.keys():
				var hm: Node3D = hero_vis_models[cid]
				hm.visible = (cid == show_id)
				var htp: Node3D = hm.get_node_or_null("TorchPivot")
				if htp: htp.visible = flashlight_on
		if p_torch_mesh: p_torch_mesh.visible = false
	else:
		cam.position = Vector3.ZERO
		if hero_vis_root: hero_vis_root.visible = false
		if p_torch_mesh: p_torch_mesh.visible = flashlight_on
	if view_toggle_btn:
		view_toggle_btn.text = "👁️ [V] 3RD VIEW" if third_person_view else "👁️ [V] 1ST VIEW"

func _start_gate_seal_scene() -> void:
	if current_phase in [FortPhase.GATE_INSPECT, FortPhase.TEAM_HUNT, FortPhase.GATE_ARRIVED]:
		return
	current_phase = FortPhase.GATE_INSPECT
	if interact_prompt: interact_prompt.visible = false
	if CheckpointManager: CheckpointManager.set_controls_suppressed(true)

	# Force Protagonist flashlight ON in crisp 1st-person close-up on the Gate Seal!
	flashlight_on = true
	if flashlight: flashlight.visible = true
	_apply_camera_view_mode()
	if cut_player: cut_player.visible = false

	var tw_focus = create_tween()
	tw_focus.set_parallel(true)
	tw_focus.tween_property(player_body, "position", Vector3(0.0, 0.0, -158.0), 0.85).set_trans(Tween.TRANS_SINE)
	tw_focus.tween_property(self, "player_yaw", 0.0, 0.85).set_trans(Tween.TRANS_SINE)
	tw_focus.tween_property(self, "cam_pitch", 0.11, 0.85).set_trans(Tween.TRANS_SINE)

	var gate_spots = [
		Vector3(-2.6, 0.0, -157.6),
		Vector3( 2.6, 0.0, -157.6),
		Vector3(-1.45, 0.0, -156.6),
		Vector3( 1.45, 0.0, -156.7)
	]
	for i in range(friends_data.size()):
		var f = friends_data[i]
		var fn: Node3D = f["node"]
		fn.visible = true
		var dst: Vector3 = gate_spots[i]
		tw_focus.tween_property(fn, "position", dst, 0.85).set_trans(Tween.TRANS_SINE)
		fn.rotation.y = PI
		f["pos"] = dst
		_reset_cast_pose(fn)
		if f.get("arm_r"): f["arm_r"].rotation.x = -1.30
		if f.get("torch_pivot"): f["torch_pivot"].visible = true
		if f.get("spot"): f["spot"].visible = true

	if gate_seal_mat:
		tw_focus.tween_property(gate_seal_mat, "emission_energy_multiplier", 1.18, 1.05).set_trans(Tween.TRANS_SINE)
	if audio_boom and audio_boom.stream:
		audio_boom.pitch_scale = 0.92; audio_boom.play()

	await get_tree().create_timer(1.35).timeout
	if current_phase != FortPhase.GATE_INSPECT: return

	current_phase = FortPhase.GROUP_DISCUSS
	active_dialogues = [
		{"spk": "🎒 साहिल (SAHIL)", "av": tex_avatar_sahil, "col": Color(1.0, 0.82, 0.42), "v": "bf_g1_sahil_pattern", "txt": "\"अरे भाई लोग, वो गेट पर देखो! उस पैटर्न में 4 शेप्स और बीच में एक चाबी का छेद है — हमें इन चारों शेप्स और चाबी को ढूँढना होगा!\""},
		{"spk": "🧭 तुम (PROTAGONIST)", "av": tex_avatar_player, "col": Color(0.98, 0.88, 0.56), "v": "bf_g2_protag_split", "txt": "\"पर हमारे पास इतना वक़्त नहीं है यार! एक साथ ढूँढेंगे तो देर हो जाएगी — हमें अलग-अलग बंटकर इन्हें ढूँढना होगा!\""},
		{"spk": "🧭 तुम (PROTAGONIST)", "av": tex_avatar_player, "col": Color(0.98, 0.88, 0.56), "v": "bf_g3_assign", "txt": "\"मैं किले की चाबी ढूँढूँगा! साहिल: त्रिकोण आँख (Eye), आशुतोष: खोपड़ी (Skull), दक्ष: लाल भँवर (Vortex) और शिवम: खूनी पंजा (Hand) ढूँढेगा!\""},
		{"spk": "🔥 शिवम (SHIVAM)", "av": tex_avatar_shivam, "col": Color(1.0, 0.62, 0.28), "v": "bf_g4_shivam_ready", "txt": "\"डन भाई! ऊपर दिए कैरेक्टर स्विचर से तुम हम पांचों में से किसी पर भी स्विच करके सबका मिशन खेल सकते हो!\""}
	]
	dialogue_idx = 0
	dialogue_done_cb = Callable(self, "_enter_team_hunt")
	_show_current_dialogue()

func _init_char_states() -> void:
	var f_nodes: Dictionary = {}
	for f in friends_data:
		f_nodes[f["who"]] = f["node"]

	char_states = {
		"player": {
			"id": "player", "name": "YOU (Protagonist)", "short": "YOU",
			"role": "KEY", "badge": "🧭 YOU • FIND KEY",
			"task_title": "🔑 YOU — FIND FORT KEY",
			"task_desc": "Protagonist: Find the ancient Fort Key to unlock the central Gate Keyhole.",
			"pos": Vector3(0.0, 0.0, -155.5), "yaw": PI, "pitch": 0.04,
			"target": Vector3(0.0, 0.0, -164.5), "hp": 100.0, "stamina": 100.0,
			"found": false, "avatar": tex_avatar_player, "node": cut_player
		},
		"sahil": {
			"id": "sahil", "name": "SAHIL", "short": "SAHIL",
			"role": "EYE", "badge": "🔺 SAHIL • EYE TRIANGLE",
			"task_title": "🔺 SAHIL — EYE TRIANGLE",
			"task_desc": "Sahil: Search the Western Temple Ruins for the All-Seeing Eye Triangle.",
			"pos": Vector3(-21.0, 0.0, -40.0), "yaw": PI * 0.45, "pitch": 0.04,
			"target": Vector3(-36.0, 0.0, -74.0), "hp": 100.0, "stamina": 100.0,
			"found": false, "avatar": tex_avatar_sahil, "node": f_nodes.get("sahil", null)
		},
		"aashu": {
			"id": "aashu", "name": "AASHUTOSH", "short": "AASHU",
			"role": "SKULL", "badge": "💀 AASHUTOSH • SKULL",
			"task_title": "💀 AASHU — SKULL SHAPE",
			"task_desc": "Aashutosh: Search North-West Nachan Ki Haveli for the Skull symbol.",
			"pos": Vector3(-21.0, 0.0, -98.0), "yaw": PI * 0.50, "pitch": 0.04,
			"target": Vector3(-36.0, 0.0, -120.0), "hp": 100.0, "stamina": 100.0,
			"found": false, "avatar": tex_avatar_aashu, "node": f_nodes.get("aashu", null)
		},
		"daksh": {
			"id": "daksh", "name": "DAKSH", "short": "DAKSH",
			"role": "VORTEX", "badge": "🌀 DAKSH • RED VORTEX",
			"task_title": "🌀 DAKSH — RED VORTEX",
			"task_desc": "Daksh: Search East Baori Stepwell ruins for the Blood-Red Vortex symbol.",
			"pos": Vector3(21.0, 0.0, -40.0), "yaw": -PI * 0.48, "pitch": 0.04,
			"target": Vector3(34.0, 0.0, -58.0), "hp": 100.0, "stamina": 100.0,
			"found": false, "avatar": tex_avatar_daksh, "node": f_nodes.get("daksh", null)
		},
		"shivam": {
			"id": "shivam", "name": "SHIVAM", "short": "SHIVAM",
			"role": "HAND", "badge": "🖐️ SHIVAM • BLOODY HAND",
			"task_title": "🖐️ SHIVAM — BLOODY HAND",
			"task_desc": "Shivam: Search East Haunted Haveli for the Bloody Handprint symbol.",
			"pos": Vector3(21.0, 0.0, -98.0), "yaw": -PI * 0.52, "pitch": 0.04,
			"target": Vector3(36.0, 0.0, -122.0), "hp": 100.0, "stamina": 100.0,
			"found": false, "avatar": tex_avatar_shivam, "node": f_nodes.get("shivam", null)
		}
	}

func _enter_team_hunt() -> void:
	if current_phase == FortPhase.TEAM_HUNT: return
	current_phase = FortPhase.TEAM_HUNT
	_init_char_states()

	# Disable old placeholder single-player key auto-pickup until story tasks are added
	if pickup_key_node: pickup_key_node.visible = false
	for it in interactables:
		if it["id"] == "key":
			it["active"] = false

	# Position all 4 split-up friends at their assigned Bhangarh sectors with lit flashlights
	for cid in ["sahil", "aashu", "daksh", "shivam"]:
		var st: Dictionary = char_states[cid]
		var nd: Node3D = st.get("node", null)
		if nd:
			nd.position = st["pos"]
			nd.rotation.y = st["yaw"] + PI
			nd.visible = true
			_reset_cast_pose(nd)
			var ar: Node3D = nd.get_node_or_null("ArmR_Pivot")
			if ar: ar.rotation.x = -1.35
			var tp: Node3D = nd.get_node_or_null("TorchPivot")
			if tp: tp.visible = true
			var sp: SpotLight3D = nd.get_node_or_null("TorchPivot/SpotLight3D")
			if sp: sp.visible = true

	if cut_player:
		var pst: Dictionary = char_states["player"]
		cut_player.position = pst["pos"]
		cut_player.rotation.y = pst["yaw"] + PI
		_reset_cast_pose(cut_player)
		var par: Node3D = cut_player.get_node_or_null("ArmR_Pivot")
		if par: par.rotation.x = -1.35
		var ptp: Node3D = cut_player.get_node_or_null("TorchPivot")
		if ptp: ptp.visible = true
		var psp: SpotLight3D = cut_player.get_node_or_null("TorchPivot/SpotLight3D")
		if psp: psp.visible = true

	active_char_id = ""
	_switch_character("player")
	if team_switcher_panel: team_switcher_panel.visible = true
	if CheckpointManager: CheckpointManager.set_controls_suppressed(false)
	_show_toast("⚔️ टीम बंट चुकी है! ऊपर किसी भी दोस्त पर टैप करके कैरेक्टर स्विच करें!", 4.8)

func _cycle_character() -> void:
	if current_phase != FortPhase.TEAM_HUNT: return
	var order = ["player", "sahil", "aashu", "daksh", "shivam"]
	var idx = order.find(active_char_id)
	_switch_character(order[(idx + 1) % order.size()])

func _switch_character(new_id: String) -> void:
	if not char_states.has(new_id) or active_char_id == new_id:
		return

	# Save previous active character's position & turn their 3D model visible in the world
	if active_char_id != "" and char_states.has(active_char_id):
		var old_st: Dictionary = char_states[active_char_id]
		old_st["pos"] = player_body.position
		old_st["yaw"] = player_yaw
		old_st["pitch"] = cam_pitch
		old_st["hp"] = hp
		old_st["stamina"] = stamina
		var old_nd: Node3D = old_st.get("node", null)
		if old_nd:
			old_nd.position = old_st["pos"]
			old_nd.rotation.y = old_st["yaw"] + PI
			old_nd.visible = true

	active_char_id = new_id
	var st: Dictionary = char_states[new_id]
	var new_nd: Node3D = st.get("node", null)
	if new_nd:
		new_nd.visible = false

	player_body.position = st["pos"]
	player_yaw = st["yaw"]
	cam_pitch = st["pitch"]
	hp = st["hp"]
	stamina = st["stamina"]
	flashlight_on = true
	if flashlight: flashlight.visible = true
	_apply_camera_view_mode()

	current_objective = st["task_desc"]
	objective_target = st["target"]
	if audio_click and audio_click.stream: audio_click.play()
	_refresh_team_hud()
	_show_toast("🔄 Playing as %s — Task: %s" % [st["name"], st["role"]], 2.6)

func _refresh_team_hud() -> void:
	if not char_states.has(active_char_id): return
	var st: Dictionary = char_states[active_char_id]
	if hud_portrait_rect and st.get("avatar"):
		hud_portrait_rect.texture = st["avatar"]
	if hud_char_badge_lbl:
		hud_char_badge_lbl.text = st["badge"]
	if quest_title_lbl:
		quest_title_lbl.text = st["task_title"]
	if quest_desc_lbl:
		quest_desc_lbl.text = st["task_desc"]

	var found_cnt = 0
	for cid in team_card_panels.keys():
		var cst: Dictionary = char_states.get(cid, {})
		var is_cur = (cid == active_char_id)
		var is_done = cst.get("found", false)
		if is_done: found_cnt += 1
		var panel: PanelContainer = team_card_panels[cid]
		panel.add_theme_stylebox_override("panel", _h_style("gold_plaque" if is_cur else "obsidian", 7, 2))
		var slbl: Label = team_card_status_lbls.get(cid, null)
		if slbl:
			slbl.text = ("✅ DONE" if is_done else cst.get("role", ""))
			slbl.add_theme_color_override("font_color", Color(0.35, 0.96, 0.45) if is_done else (Color(1.0, 0.88, 0.42) if is_cur else Color(0.95, 0.56, 0.42)))
	if team_progress_lbl:
		team_progress_lbl.text = "%d / 5 FOUND" % found_cnt

func _show_bubble(spk: String, av: Texture2D, col: Color, v_key: String, txt: String) -> void:
	if not subtitle_panel: return
	subtitle_panel.visible = true
	speaker_lbl.text = spk; speaker_lbl.add_theme_color_override("font_color", col)
	dialogue_lbl.text = txt; avatar_rect.texture = av
	if advance_tip_lbl: advance_tip_lbl.visible = false
	_play_voice(v_key)
	await get_tree().create_timer(6.0).timeout
	if dialogue_lbl.text == txt and active_dialogues.is_empty():
		subtitle_panel.visible = false

func _show_toast(msg: String, dur: float = 3.5) -> void:
	if not toast_panel: return
	toast_lbl.text = msg; toast_panel.visible = true; toast_timer = dur

func _select_hotbar_slot(slot_num: int) -> void:
	active_slot = slot_num
	for i in range(hotbar_slots.size()):
		hotbar_slots[i].add_theme_stylebox_override("panel", _h_style("gold_plaque" if (i + 1) == slot_num else "obsidian", 6, 2))
	if slot_num == 1:
		flashlight_on = not flashlight_on
		if flashlight: flashlight.visible = flashlight_on
		_apply_camera_view_mode()
		if audio_click and audio_click.stream: audio_click.play()
		_show_toast("🔦 टॉर्च " + ("चालू" if flashlight_on else "बंद"), 1.6)
	elif slot_num == 2 and has_medkit:
		hp = minf(100.0, hp + 30.0)
		_show_toast("🩹 फर्स्ट-एड इस्तेमाल किया — HP पूरा!", 2.2)
	elif slot_num == 3 and has_potion:
		stamina = 100.0
		_show_toast("🧪 पवित्र जल पीया — Stamina फुल!", 2.2)

func _trigger_nearest_interact() -> void:
	if stage_complete: return
	var best: Dictionary = {}
	var best_d: float = 999.0
	for it in interactables:
		if not it["active"]: continue
		var d = Vector2(player_body.position.x - it["pos"].x, player_body.position.z - it["pos"].z).length()
		if d <= it["radius"] and d < best_d:
			best_d = d; best = it
	if best.is_empty(): return

	if best["id"] == "key":
		best["active"] = false
		has_fort_key = true
		if pickup_key_node: pickup_key_node.visible = false
		hotbar_icons[3].visible = true
		if audio_click and audio_click.stream: audio_click.play()
		current_objective = "Unlock & enter the Main Arched Fort Gate (North)."
		objective_target = Vector3(0.0, 0.0, -165.0)
		quest_desc_lbl.text = current_objective
		_show_toast("🗝️ प्राचीन बावड़ी से किले की चाबी मिल गई! अब उत्तर (N) मुख्य द्वार की तरफ जाएँ!", 4.5)
	elif best["id"] == "well_inspect":
		best["active"] = false
		_show_toast("🕳️ कुआँ बिल्कुल सूखा और गहरा है — असली चाबी उत्तर-पूर्व (East) बड़ी बावड़ी में हो सकती है!", 4.2)
	elif best["id"] == "gopinath":
		best["active"] = false
		_show_toast("🛕 गोपीनाथ मंदिर के टूटे खंडहरों में ठंडी हवा और अजीब खरोंच के निशान हैं...", 4.2)
	elif best["id"] == "medkit":
		best["active"] = false; has_medkit = true
		if pickup_med_node: pickup_med_node.visible = false
		hotbar_icons[1].visible = true
		if audio_click and audio_click.stream: audio_click.play()
		_show_toast("🩹 फर्स्ट-एड बॉक्स स्लॉट [2] में जोड़ा गया!", 2.8)
	elif best["id"] == "potion":
		best["active"] = false; has_potion = true
		if pickup_pot_node: pickup_pot_node.visible = false
		hotbar_icons[2].visible = true
		if audio_click and audio_click.stream: audio_click.play()
		_show_toast("🧪 पवित्र जल स्लॉट [3] में जोड़ा गया!", 2.8)
	elif best["id"] == "bell":
		if audio_boom and audio_boom.stream:
			audio_boom.pitch_scale = 1.45; audio_boom.play()
		if bell_pivot:
			var tw = create_tween()
			tw.tween_property(bell_pivot, "rotation_degrees:z", 18.0, 0.16)
			tw.tween_property(bell_pivot, "rotation_degrees:z", -14.0, 0.24)
			tw.tween_property(bell_pivot, "rotation_degrees:z", 0.0, 0.35)
		_show_toast("🔔 मंदिर की प्राचीन घंटी की गूँज पूरे किले में गूँज उठी!", 3.2)
	elif best["id"] == "gate":
		if current_phase == FortPhase.TEAM_HUNT:
			_show_toast("🔒 मुख्य द्वार सील है! पहले चारों शेप्स (👁️💀🌀🖐️) और चाबी (🔑) ढूँढकर लाओ!", 4.2)
			return
		if not has_fort_key:
			_show_toast("🔒 द्वार बंद है! पहले पूर्व (East) में बावड़ी Stepwell के पास से चाबी ढूँढें!", 4.2)
			return
		best["active"] = false
		gate_unlocked = true
		if gate_blocker: gate_blocker.queue_free()
		if audio_door and audio_door.stream: audio_door.play()
		var tw = create_tween(); tw.set_parallel(true)
		tw.tween_property(gate_l_pivot, "rotation_degrees:y", -82.0, 1.35)
		tw.tween_property(gate_r_pivot, "rotation_degrees:y", 82.0, 1.35)
		current_objective = "Ascend the stone stairs inside the Fort Gate!"
		objective_target = Vector3(0.0, 0.0, -177.0)
		quest_desc_lbl.text = current_objective
		_show_bubble("😎 दक्ष (DAKSH)", tex_avatar_daksh, Color(0.28, 0.95, 0.72), "bf_gate_daksh", "\"मुख्य द्वार खुल गया! चलो सब लोग टॉर्च ऑन रखो—कृपाल पक्का इसी किले के अंदर गुप्त कक्ष में फंसा होगा!\"")

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if current_phase in [FortPhase.GROUP_DISCUSS, FortPhase.GATE_INSPECT] and (event.keycode == KEY_SPACE or event.keycode == KEY_ENTER):
			_advance_dialogue()
			return
		if current_phase == FortPhase.TEAM_HUNT and event.keycode == KEY_TAB:
			_cycle_character()
			return
		if current_phase in [FortPhase.WALK_TO_GATE, FortPhase.TEAM_HUNT, FortPhase.FREE_ROAM]:
			if event.keycode == KEY_F: _select_hotbar_slot(1)
			elif event.keycode == KEY_V: _toggle_camera_view()
			elif event.keycode == KEY_1: _select_hotbar_slot(1)
			elif event.keycode == KEY_2: _select_hotbar_slot(2)
			elif event.keycode == KEY_3: _select_hotbar_slot(3)
			elif event.keycode == KEY_4: _select_hotbar_slot(4)
			elif event.keycode == KEY_E: _trigger_nearest_interact()

	if not (current_phase in [FortPhase.WALK_TO_GATE, FortPhase.TEAM_HUNT, FortPhase.FREE_ROAM]):
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and event.position.y > 70 and event.position.y < 600:
			is_dragging_look = true
		elif not event.pressed:
			is_dragging_look = false
	elif event is InputEventMouseMotion and is_dragging_look:
		player_yaw -= event.relative.x * 0.0042
		cam_pitch = clampf(cam_pitch - event.relative.y * 0.0035, -0.55, 0.65)
	elif event is InputEventScreenTouch:
		if event.pressed and drag_touch_id == -1 and event.position.x > 290 and event.position.x < 960 and event.position.y > 80:
			drag_touch_id = event.index
		elif not event.pressed and event.index == drag_touch_id:
			drag_touch_id = -1
	elif event is InputEventScreenDrag and event.index == drag_touch_id:
		player_yaw -= event.relative.x * 0.0052
		cam_pitch = clampf(cam_pitch - event.relative.y * 0.0042, -0.55, 0.65)

func _animate_limbs(person: Node3D, t: float, swing_right_arm: bool) -> void:
	if not person: return
	var sw = sin(t * 7.8) * 0.52
	var ll: Node3D = person.get_node_or_null("LegL_Pivot")
	var lr: Node3D = person.get_node_or_null("LegR_Pivot")
	var al: Node3D = person.get_node_or_null("ArmL_Pivot")
	var ar: Node3D = person.get_node_or_null("ArmR_Pivot")
	if ll: ll.rotation.x = sw
	if lr: lr.rotation.x = -sw
	if al: al.rotation.x = -sw * 0.65
	if ar and swing_right_arm: ar.rotation.x = sw * 0.65

func _physics_process(delta: float) -> void:
	if stage_complete: return
	anim_time += delta

	# Flicker path torcheres + drift glowing fireflies & ground mist!
	for fl in flickering_lights:
		var l_node: OmniLight3D = fl["light"]
		var base_e: float = fl["base"]
		var ph_l: float = fl["phase"]
		l_node.light_energy = base_e + sin(anim_time * 9.5 + ph_l) * 0.22 + cos(anim_time * 15.2 + ph_l) * 0.12
	for ff in fireflies:
		var fn_m: Node3D = ff["node"]
		var b_p: Vector3 = ff["base"]
		var ph_f: float = ff["ph"]
		var sp_f: float = ff["spd"]
		fn_m.position = b_p + Vector3(sin(anim_time * sp_f + ph_f) * 1.1, sin(anim_time * sp_f * 1.4 + ph_f) * 0.45, cos(anim_time * sp_f * 0.8 + ph_f) * 1.1)

	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0 and toast_panel: toast_panel.visible = false

	# Cutscene Phase 1: Overhead establishing sweep + SUV rolling in / friends exiting
	if current_phase == FortPhase.CUTSCENE_ARRIVE:
		if bhangarh_overhead_active and cut_cam:
			cut_cam.look_at(Vector3(0.0, 4.2, -165.0), Vector3.UP)
		if suv_rolling:
			for w in suv_wheels:
				w.rotate_object_local(Vector3.UP, -delta * 9.5)
			if cut_cam and suv_root:
				cut_cam.look_at(suv_root.position + Vector3(0.0, 1.0, 0.0), Vector3.UP)
		if friends_walking:
			for idx in range(all_cast_cutscene.size()):
				_animate_limbs(all_cast_cutscene[idx], anim_time + float(idx) * 0.7, true)
		return

	# Cutscene Phase 2, 3 & Gate Seal Inspect
	if current_phase in [FortPhase.GROUP_DISCUSS, FortPhase.DRAW_FLASHLIGHTS, FortPhase.GATE_INSPECT]:
		if current_phase == FortPhase.GATE_INSPECT and cam_pivot:
			cam_pivot.rotation.y = player_yaw
			cam_pivot.rotation.x = cam_pitch
		for f in friends_data:
			var ph: float = f.get("phase", 0.0)
			var hd: Node3D = f.get("head", null)
			if hd: hd.rotation.y = sin(anim_time * 1.1 + ph) * 0.25
		return

	# Playable Walk-to-Gate, Team Hunt & Free-Roam Companion AI + Sweeping Torch Beams
	if current_phase == FortPhase.TEAM_HUNT:
		var idx_c = 0
		for cid in char_states.keys():
			if cid == active_char_id: continue
			var cst: Dictionary = char_states[cid]
			var nd: Node3D = cst.get("node", null)
			if nd:
				var sweep_t = sin(anim_time * 0.85 + float(idx_c) * 1.5) * 0.38
				nd.rotation.y = cst.get("yaw", PI) + PI + sweep_t
				var tp_c: Node3D = nd.get_node_or_null("TorchPivot")
				if tp_c: tp_c.rotation.x = sin(anim_time * 1.4 + float(idx_c)) * 0.10 - 0.05
			idx_c += 1
	else:
		for f in friends_data:
			var fn: Node3D = f["node"]
			var ph: float = f.get("phase", 0.0)
			var sweep = sin(anim_time * 0.85 + ph) * 0.42
			if current_phase == FortPhase.WALK_TO_GATE:
				var lx: float = f.get("lane_x", 0.0)
				var lz: float = f.get("lane_z", -1.5)
				var dest = Vector3(clampf(lx + player_body.position.x * 0.45, -4.6, 4.6), 0.0, maxf(-159.5, player_body.position.z + lz))
				var diff = Vector3(dest.x - fn.position.x, 0.0, dest.z - fn.position.z)
				var dist = diff.length()
				if dist > 0.14:
					var fspd = minf(WALK_SPEED * 1.15, dist / maxf(delta, 0.001))
					fn.position += diff.normalized() * fspd * delta
					fn.rotation.y = lerp_angle(fn.rotation.y, atan2(diff.x, diff.z), delta * 6.0)
					_animate_limbs(fn, anim_time + ph, false)
				else:
					fn.rotation.y = lerp_angle(fn.rotation.y, PI + sweep * 0.55, delta * 3.5)
					var ll: Node3D = f.get("leg_l", null)
					var lr: Node3D = f.get("leg_r", null)
					var al: Node3D = f.get("arm_l", null)
					if ll: ll.rotation.x = lerpf(ll.rotation.x, 0.0, delta * 8.0)
					if lr: lr.rotation.x = lerpf(lr.rotation.x, 0.0, delta * 8.0)
					if al: al.rotation.x = lerpf(al.rotation.x, 0.0, delta * 8.0)
			else:
				fn.rotation.y = f.get("base_yaw", PI) + sweep
			f["pos"] = fn.position
			var tp: Node3D = f.get("torch_pivot", null)
			if tp:
				tp.rotation.x = sin(anim_time * 1.4 + ph) * 0.12 - 0.05
			var hd: Node3D = f.get("head", null)
			if hd:
				hd.rotation.y = sweep * 0.35

	if pickup_key_node and pickup_key_node.visible:
		pickup_key_node.rotation.y += delta * 2.2
	if pickup_pot_node and pickup_pot_node.visible:
		pickup_pot_node.rotation.y += delta * 1.4

	if Input.is_action_just_pressed("flashlight"):
		_select_hotbar_slot(1)
	if Input.is_action_just_pressed("interact"):
		_trigger_nearest_interact()

	var move_dir = Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_action_pressed("move_forward") or Input.is_action_pressed("ui_up"):
		move_dir.y += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Input.is_action_pressed("move_backward") or Input.is_action_pressed("ui_down"):
		move_dir.y -= 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or Input.is_action_pressed("move_left") or Input.is_action_pressed("ui_left"):
		move_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or Input.is_action_pressed("move_right") or Input.is_action_pressed("ui_right"):
		move_dir.x += 1.0

	var is_sprinting = (Input.is_key_pressed(KEY_SHIFT) or Input.is_action_pressed("sprint")) and move_dir.length() > 0.1 and stamina > 4.0
	if is_sprinting:
		stamina = maxf(0.0, stamina - delta * 22.0)
	else:
		stamina = minf(100.0, stamina + delta * 15.0)
	if stam_fill: stam_fill.anchor_right = stamina / 100.0
	if hp_fill: hp_fill.anchor_right = hp / 100.0

	var fwd = Vector3(-sin(player_yaw), 0.0, -cos(player_yaw))
	var rgt = Vector3(cos(player_yaw), 0.0, -sin(player_yaw))
	var wish = (fwd * move_dir.y + rgt * move_dir.x)
	if wish.length() > 0.01:
		wish = wish.normalized()
	var spd = SPRINT_SPEED if is_sprinting else WALK_SPEED

	player_body.velocity.x = wish.x * spd
	player_body.velocity.z = wish.z * spd
	if not player_body.is_on_floor():
		player_body.velocity.y -= GRAVITY * delta
	else:
		player_body.velocity.y = 0.0
	player_body.move_and_slide()

	cam_pivot.rotation.y = player_yaw
	cam_pivot.rotation.x = cam_pitch
	if hero_vis_root and hero_vis_root.visible:
		hero_vis_root.rotation.y = player_yaw
		var cur_h_id = active_char_id if (current_phase == FortPhase.TEAM_HUNT and hero_vis_models.has(active_char_id)) else "player"
		var cur_hm: Node3D = hero_vis_models.get(cur_h_id, null)
		if cur_hm:
			if wish.length() > 0.1:
				_animate_limbs(cur_hm, anim_time, false)
			else:
				for nm in ["LegL_Pivot", "LegR_Pivot", "ArmL_Pivot"]:
					var pv: Node3D = cur_hm.get_node_or_null(nm)
					if pv: pv.rotation.x = lerpf(pv.rotation.x, 0.0, delta * 8.0)

	if wish.length() > 0.1:
		var bob_amp = 0.025 if third_person_view else 0.045
		cam_pivot.position.y = 1.66 + sin(anim_time * (12.0 if is_sprinting else 8.0)) * bob_amp
		footstep_timer -= delta
		if footstep_timer <= 0.0:
			footstep_timer = 0.36 if is_sprinting else 0.52
			if audio_footstep and audio_footstep.stream: audio_footstep.play()
	else:
		cam_pivot.position.y = lerpf(cam_pivot.position.y, 1.66, delta * 8.0)

	# Update Compass & Top-Right Circular Minimap!
	if compass_ctrl:
		compass_ctrl.yaw_rad = player_yaw
		compass_ctrl.player_pos = player_body.position
		compass_ctrl.target_pos = objective_target
		compass_ctrl.queue_redraw()
	if minimap_ctrl:
		minimap_ctrl.player_pos = player_body.position
		minimap_ctrl.player_yaw = player_yaw
		minimap_ctrl.target_pos = objective_target
		minimap_ctrl.gate_open = gate_unlocked
		var fpts: Array[Vector3] = []
		if current_phase == FortPhase.TEAM_HUNT:
			for cid in char_states.keys():
				if cid != active_char_id:
					fpts.append(char_states[cid]["pos"])
		else:
			for f in friends_data:
				fpts.append(f["pos"])
		minimap_ctrl.friends = fpts
		minimap_ctrl.queue_redraw()

	# Keep active character snapshot updated during Team Hunt
	if current_phase == FortPhase.TEAM_HUNT and char_states.has(active_char_id):
		char_states[active_char_id]["pos"] = player_body.position
		char_states[active_char_id]["yaw"] = player_yaw
		char_states[active_char_id]["pitch"] = cam_pitch

	# Nearest Interactable Prompt
	var near_prompt = ""
	var near_d = 999.0
	for it in interactables:
		if not it["active"]: continue
		var d = Vector2(player_body.position.x - it["pos"].x, player_body.position.z - it["pos"].z).length()
		if d <= it["radius"] and d < near_d:
			near_d = d; near_prompt = it["prompt"]
	if near_prompt != "":
		interact_lbl.text = near_prompt
		interact_prompt.visible = true
	else:
		interact_prompt.visible = false

	# Reached Main Fort Gate -> Shine flashlight on Gate Occult Seal & trigger Team Split!
	if current_phase == FortPhase.WALK_TO_GATE and player_body.position.z <= -154.5:
		_start_gate_seal_scene()
	elif gate_unlocked and player_body.position.z <= -173.5:
		current_phase = FortPhase.GATE_ARRIVED
		stage_complete = true
		if CheckpointManager: CheckpointManager.set_controls_suppressed(true)
		if end_card: end_card.visible = true
