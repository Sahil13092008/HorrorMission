extends CanvasLayer

# ==============================================================
# CHECKPOINT_MANAGER.GD
# Global Autoload Singleton — Ultra User-Friendly Checkpoints & Skip
# - Keyboard: [TAB], [C], [F1]
# - Always-visible HUD Bar at Top-Center/Top-Right
# - One-click "NEXT SCENE ⏩" quick jump
# - Full Chapter Select with progress indicator & descriptions
# - Forces MOUSE_MODE_VISIBLE so cursor is ALWAYS visible when open!
# ==============================================================

var is_menu_open: bool = false
var prev_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE
var force_show_controls: bool = false
var suppress_mobile_controls: bool = false
var control_mode: String = "adventure" # "adventure" or "vehicle"

var hud_container: HBoxContainer
var toggle_btn: Button
var quick_next_btn: Button
var controls_toggle_btn: Button
var modal_overlay: ColorRect
var modal_panel: PanelContainer
var cards_vbox: VBoxContainer

var mobile_controls_root: Control
var dpad_node: Control
var actions_node: Control
var veh_steer_node: Control
var veh_drive_node: Control

# Persistent Top-Center Money Counter HUD
var money_amount: int = 0
var money_visible: bool = false
var money_badge: PanelContainer
var money_label: Label

# Shared Full-Game Haunted Bhangarh Horror UI Textures
var tex_ui_backdrop: Texture2D
var tex_ui_parchment: Texture2D
var tex_ui_shrine: Texture2D

const CHAPTERS = [
	{
		"num": "1",
		"icon": "🏫",
		"id": "classroom",
		"title": "Classroom (क्लासरूम)",
		"sub": "कृपाल की बेंच खाली, रहस्यमयी नोट, और दोस्तों की चर्चा",
		"scene": "res://scenes/classroom.tscn"
	},
	{
		"num": "2",
		"icon": "🚲",
		"id": "cycle_ride",
		"title": "Cycle Ride (साइकिल राइड)",
		"sub": "साइकिल उठाकर तूफानी शाम में कृपाल के घर की तरफ भागना",
		"scene": "res://scenes/cycle_ride.tscn"
	},
	{
		"num": "3",
		"icon": "🏠",
		"id": "street_to_kripal",
		"title": "Kripal's House (कृपाल का घर)",
		"sub": "कृपाल के घर के बाहर रोती हुई आंटी से बातचीत व पुलिस प्लान",
		"scene": "res://scenes/street_to_kripal.tscn"
	},
	{
		"num": "4",
		"icon": "🚔",
		"id": "police_station",
		"title": "Police Station (पानसेमल पुलिस स्टेशन)",
		"sub": "थानेदार आर.के. शर्मा के सामने बैठना व आधिकारिक FIR दर्ज होना",
		"scene": "res://scenes/police_station.tscn"
	},
	{
		"num": "5",
		"icon": "📞",
		"id": "phone_call_convo",
		"title": "2 Days Later (२ दिन बाद — 3-Way Phone Call)",
		"sub": "तीनों दोस्त अपने-अपने कमरों से फ़ोन कॉन्फ्रेंस पर — गैजेट्स पैकिंग",
		"scene": "res://scenes/phone_call_convo.tscn"
	},
	{
		"num": "6",
		"icon": "🚲",
		"id": "cycle_to_school",
		"title": "Cycle to Boys School (साइकिल से बॉयज़ स्कूल)",
		"sub": "गैजेट्स बैग में टांगकर साइकिल से बॉयज़ स्कूल पहुँचना व प्लान बनाना",
		"scene": "res://scenes/cycle_to_school.tscn"
	},
	{
		"num": "7",
		"icon": "🏰",
		"id": "bhangarh_ruins",
		"title": "Bhangarh Ruins (भानगढ़ खंडहर — Chapter 2)",
		"sub": "मध्यरात्रि में भानगढ़ के खंडहरों में कृपाल की खोज का मिशन",
		"scene": "res://scenes/bhangarh_ruins.tscn"
	},
	{
		"num": "8",
		"icon": "🚌",
		"id": "bus_stand",
		"title": "Pansemal Bus Stand & ₹3,000 Puzzle",
		"sub": "स्कूल में साइकिल पार्क कर बैग उठाना, भानगढ़ बस ढूंढना और ₹3,000 पज़ल",
		"scene": "res://scenes/bus_stand.tscn"
	},
	{
		"num": "9",
		"icon": "🚍",
		"id": "bus_journey",
		"title": "Bus Journey, Daksh-Shivam & Battery Rescue",
		"sub": "जंगल में बस खराब — दक्ष और शिवम की SUV से वायर पज़ल बैटरी निकाल बस ठीक करना",
		"scene": "res://scenes/bus_journey.tscn"
	},
	{
		"num": "10",
		"icon": "🚗",
		"id": "bhangarh_drive",
		"title": "SUV Drive to Bhangarh (5 Hours Later)",
		"sub": "पाँचों दोस्तों का SUV में बैठना, प्रोटेगोनिस्ट का गाड़ी चलाना और '5 Hours Later'",
		"scene": "res://scenes/bhangarh_drive.tscn"
	},
	{
		"num": "11",
		"icon": "🏰",
		"id": "bhangarh_fort",
		"title": "Bhangarh Fort Courtyard & Bazaar",
		"sub": "चाँदनी रात में भानगढ़ मंदिर, गोल कुआँ, मुख्य द्वार, पहाड़ी महल व टॉप-राइट मिनीमैप",
		"scene": "res://scenes/bhangarh_fort.tscn"
	}
]

func _ready() -> void:
	layer = 125 # Topmost UI layer
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	var is_mobile = OS.has_feature("mobile") or OS.has_feature("android") or DisplayServer.is_touchscreen_available()
	force_show_controls = is_mobile
	
	# Force landscape orientation and fullscreen on mobile devices
	if is_mobile:
		DisplayServer.screen_set_orientation(DisplayServer.SCREEN_LANDSCAPE)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	
	# Register standard gameplay actions
	for action in ["move_forward", "move_backward", "move_left", "move_right", "interact", "flashlight", "sprint", "exit_car"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	
	tex_ui_backdrop = load("res://textures/ui_bhangarh_backdrop.jpg")
	tex_ui_parchment = load("res://textures/ui_parchment_frame.jpg")
	tex_ui_shrine = load("res://textures/ui_stone_shrine_panel.jpg")

	build_hud()
	build_modal()
	build_mobile_controls()
	get_viewport().size_changed.connect(_update_mobile_controls_layout)
	_ensure_controls_visibility()

# ==============================================================
# SHARED HAUNTED BHANGARH HORROR UI THEME HELPERS
# Used across CheckpointManager + every scene & mini-game
# ==============================================================
func make_horror_panel(variant: String = "obsidian", radius: int = 10, border_w: int = 2) -> StyleBox:
	if variant == "parchment_tex" and tex_ui_parchment:
		var st = StyleBoxTexture.new()
		st.texture = tex_ui_parchment
		st.texture_margin_left = 72.0
		st.texture_margin_top = 56.0
		st.texture_margin_right = 72.0
		st.texture_margin_bottom = 56.0
		st.content_margin_left = 26.0
		st.content_margin_right = 26.0
		st.content_margin_top = 20.0
		st.content_margin_bottom = 20.0
		st.modulate_color = Color(0.95, 0.90, 0.86, 0.98)
		return st
	elif variant == "shrine_tex" and tex_ui_shrine:
		var st = StyleBoxTexture.new()
		st.texture = tex_ui_shrine
		st.texture_margin_left = 74.0
		st.texture_margin_top = 138.0
		st.texture_margin_right = 74.0
		st.texture_margin_bottom = 66.0
		st.content_margin_left = 34.0
		st.content_margin_right = 34.0
		st.content_margin_top = 110.0
		st.content_margin_bottom = 36.0
		st.modulate_color = Color(0.98, 0.94, 0.92, 0.99)
		return st

	var s = StyleBoxFlat.new()
	match variant:
		"crimson_glow":
			s.bg_color = Color(0.18, 0.035, 0.035, 0.95)
			s.border_color = Color(0.98, 0.28, 0.14, 0.98)
			s.shadow_size = 14
			s.shadow_color = Color(0.92, 0.18, 0.06, 0.45)
		"ember_btn":
			s.bg_color = Color(0.45, 0.08, 0.06, 0.98)
			s.border_color = Color(1.0, 0.36, 0.18, 1.0)
			s.shadow_size = 14
			s.shadow_color = Color(0.95, 0.22, 0.06, 0.52)
		"gold_plaque":
			s.bg_color = Color(0.12, 0.075, 0.045, 0.96)
			s.border_color = Color(0.94, 0.72, 0.26, 0.98)
			s.shadow_size = 12
			s.shadow_color = Color(0.65, 0.35, 0.08, 0.35)
		"emerald_glow":
			s.bg_color = Color(0.05, 0.17, 0.08, 0.96)
			s.border_color = Color(0.26, 0.88, 0.44, 0.95)
			s.shadow_size = 10
			s.shadow_color = Color(0.10, 0.65, 0.25, 0.35)
		"parchment_flat":
			s.bg_color = Color(0.23, 0.16, 0.10, 0.94)
			s.border_color = Color(0.72, 0.52, 0.25, 0.90)
			s.shadow_size = 6
			s.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
		"stone_slot":
			s.bg_color = Color(0.05, 0.03, 0.035, 0.98)
			s.border_color = Color(0.88, 0.26, 0.14, 0.92)
			s.shadow_size = 8
			s.shadow_color = Color(0.80, 0.14, 0.05, 0.35)
		_: # "obsidian"
			s.bg_color = Color(0.07, 0.04, 0.04, 0.94)
			s.border_color = Color(0.78, 0.56, 0.24, 0.95)
			s.shadow_size = 10
			s.shadow_color = Color(0.0, 0.0, 0.0, 0.72)

	s.border_width_left = border_w
	s.border_width_top = border_w
	s.border_width_right = border_w
	s.border_width_bottom = border_w
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_right = radius
	s.corner_radius_bottom_left = radius
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s

func _process(_delta: float) -> void:
	# Keep mouse cursor visible whenever menu is open
	if is_menu_open:
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		_ensure_controls_visibility()

func set_control_mode(mode: String) -> void:
	control_mode = mode
	_ensure_controls_visibility()

func set_controls_suppressed(suppressed: bool) -> void:
	suppress_mobile_controls = suppressed
	_ensure_controls_visibility()

func _update_mobile_controls_layout() -> void:
	if not mobile_controls_root:
		return
	var vp = get_viewport()
	var vp_size: Vector2 = vp.get_visible_rect().size if vp else Vector2(1280, 720)
	if vp_size.x < 100 or vp_size.y < 100:
		vp_size = Vector2(1280, 720)
	mobile_controls_root.position = Vector2.ZERO
	mobile_controls_root.size = vp_size
	
	if dpad_node:
		dpad_node.position = Vector2(25, vp_size.y - 280)
		dpad_node.size = Vector2(260, 260)
	if actions_node:
		actions_node.position = Vector2(vp_size.x - 340, vp_size.y - 270)
		actions_node.size = Vector2(320, 250)
	if veh_steer_node:
		veh_steer_node.position = Vector2(25, vp_size.y - 240)
		veh_steer_node.size = Vector2(290, 225)
	if veh_drive_node:
		veh_drive_node.position = Vector2(vp_size.x - 380, vp_size.y - 240)
		veh_drive_node.size = Vector2(360, 230)

func _ensure_controls_visibility() -> void:
	if not mobile_controls_root:
		return
	if is_menu_open or suppress_mobile_controls:
		mobile_controls_root.visible = false
		return
		
	var cur = get_tree().current_scene
	var cur_path = cur.scene_file_path if cur else ""
	
	# Hide controls during phone call conference, prologue, or custom scenes
	if cur_path in ["res://scenes/phone_call_convo.tscn", "res://scenes/cycle_ride.tscn", "res://scenes/cycle_to_school.tscn", "res://scenes/opening_prologue.tscn"] or "prologue" in cur_path.to_lower():
		mobile_controls_root.visible = false
	else:
		var is_mobile = OS.has_feature("mobile") or OS.has_feature("android") or DisplayServer.is_touchscreen_available()
		mobile_controls_root.visible = is_mobile or force_show_controls
		
	_update_mobile_controls_layout()

	var is_veh = (control_mode == "vehicle")
	if dpad_node:
		dpad_node.visible = not is_veh
	if actions_node:
		actions_node.visible = not is_veh
	if veh_steer_node:
		veh_steer_node.visible = is_veh
	if veh_drive_node:
		veh_drive_node.visible = is_veh

func _input(event: InputEvent) -> void:
	if is_menu_open:
		# Always ensure mouse cursor is visible while checkpoint modal is active
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_TAB or event.keycode == KEY_C or event.keycode == KEY_ESCAPE:
				close_menu()
				get_viewport().set_input_as_handled()
				return
	else:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_TAB or event.keycode == KEY_C or event.keycode == KEY_F1:
				open_menu()
				get_viewport().set_input_as_handled()
				return

func build_hud() -> void:
	var hud_root = Control.new()
	hud_root.name = "HUD_Root"
	hud_root.anchors_preset = Control.PRESET_FULL_RECT
	hud_root.anchor_right = 1.0
	hud_root.anchor_bottom = 1.0
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud_root)
	
	# Top Right HUD Action Bar
	hud_container = HBoxContainer.new()
	hud_container.anchors_preset = Control.PRESET_TOP_RIGHT
	hud_container.anchor_left = 1.0
	hud_container.anchor_right = 1.0
	hud_container.offset_left = -530
	hud_container.offset_top = 10
	hud_container.offset_right = -10
	hud_container.offset_bottom = 54
	hud_container.add_theme_constant_override("separation", 10)
	hud_root.add_child(hud_container)
	
	# 0. Mobile Controls Show/Hide toggle button
	controls_toggle_btn = Button.new()
	controls_toggle_btn.text = "🖐️ TOUCH: ON"
	controls_toggle_btn.tooltip_text = "टच कंट्रोल्स चालू / बंद करें (Toggle On-Screen Touch Controls)"
	controls_toggle_btn.custom_minimum_size = Vector2(126, 40)
	controls_toggle_btn.focus_mode = Control.FOCUS_NONE
	controls_toggle_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	controls_toggle_btn.add_theme_stylebox_override("normal", make_horror_panel("gold_plaque", 8, 2))
	controls_toggle_btn.add_theme_stylebox_override("hover", make_horror_panel("crimson_glow", 8, 2))
	controls_toggle_btn.add_theme_color_override("font_color", Color(0.96, 0.86, 0.62))
	controls_toggle_btn.add_theme_font_size_override("font_size", 12)
	controls_toggle_btn.pressed.connect(func():
		force_show_controls = not force_show_controls
		controls_toggle_btn.text = "🖐️ TOUCH: ON" if force_show_controls else "🖐️ TOUCH: OFF"
		_ensure_controls_visibility()
	)
	hud_container.add_child(controls_toggle_btn)
	
	# 1. Quick Next Scene button
	quick_next_btn = Button.new()
	quick_next_btn.text = "⏭️ NEXT SCENE"
	quick_next_btn.tooltip_text = "सीधे अगले सीन पर स्किप करें (Fast Skip to Next Chapter)"
	quick_next_btn.custom_minimum_size = Vector2(130, 40)
	quick_next_btn.focus_mode = Control.FOCUS_NONE
	quick_next_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	quick_next_btn.add_theme_stylebox_override("normal", make_horror_panel("obsidian", 8, 2))
	quick_next_btn.add_theme_stylebox_override("hover", make_horror_panel("ember_btn", 8, 2))
	quick_next_btn.add_theme_color_override("font_color", Color(0.98, 0.88, 0.66))
	quick_next_btn.add_theme_font_size_override("font_size", 12)
	quick_next_btn.pressed.connect(jump_to_next_scene)
	hud_container.add_child(quick_next_btn)
	
	# 2. Checkpoints Menu button
	toggle_btn = Button.new()
	toggle_btn.text = "🏛️ CHECKPOINT [TAB]"
	toggle_btn.tooltip_text = "सारे चैप्टर्स की लिस्ट खोलें (Open All Story Checkpoints)"
	toggle_btn.custom_minimum_size = Vector2(198, 40)
	toggle_btn.focus_mode = Control.FOCUS_NONE
	toggle_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	toggle_btn.add_theme_stylebox_override("normal", make_horror_panel("gold_plaque", 8, 2))
	toggle_btn.add_theme_stylebox_override("hover", make_horror_panel("ember_btn", 8, 2))
	toggle_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	toggle_btn.add_theme_font_size_override("font_size", 12)
	toggle_btn.pressed.connect(toggle_menu)
	hud_container.add_child(toggle_btn)
	
	# 3. Top-Center Money Count Badge (shown after solving the Bus Stand ₹3,000 puzzle)
	money_badge = PanelContainer.new()
	money_badge.name = "MoneyCenterHUD"
	money_badge.anchors_preset = Control.PRESET_CENTER_TOP
	money_badge.anchor_left = 0.5
	money_badge.anchor_right = 0.5
	money_badge.offset_left = -95
	money_badge.offset_top = 10
	money_badge.offset_right = 95
	money_badge.offset_bottom = 52
	money_badge.visible = money_visible
	money_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	money_badge.add_theme_stylebox_override("panel", make_horror_panel("crimson_glow", 10, 2))
	hud_root.add_child(money_badge)
	
	money_label = Label.new()
	money_label.text = "💰 ₹ %d" % money_amount
	money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	money_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	money_label.add_theme_font_size_override("font_size", 18)
	money_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	money_label.add_theme_color_override("font_outline_color", Color(0.08, 0.02, 0.02, 1))
	money_label.add_theme_constant_override("outline_size", 4)
	money_badge.add_child(money_label)

func set_money(amount: int, show_badge: bool = true) -> void:
	var increased = (amount > money_amount) or (show_badge and not money_visible)
	money_amount = amount
	money_visible = show_badge
	if money_label:
		money_label.text = "💰 ₹ %s" % _format_indian_currency(money_amount)
	if money_badge:
		money_badge.visible = money_visible
		if money_visible and increased:
			money_badge.pivot_offset = Vector2(95, 22)
			money_badge.scale = Vector2(0.75, 0.75)
			var tw = create_tween()
			tw.tween_property(money_badge, "scale", Vector2(1.16, 1.16), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(money_badge, "scale", Vector2(1.0, 1.0), 0.16)

func hide_money() -> void:
	money_visible = false
	if money_badge:
		money_badge.visible = false

func _format_indian_currency(val: int) -> String:
	var s = str(val)
	if s.length() <= 3:
		return s
	var last3 = s.substr(s.length() - 3, 3)
	var rest = s.substr(0, s.length() - 3)
	return rest + "," + last3

func build_modal() -> void:
	modal_overlay = ColorRect.new()
	modal_overlay.name = "ModalOverlay"
	modal_overlay.anchors_preset = Control.PRESET_FULL_RECT
	modal_overlay.anchor_right = 1.0
	modal_overlay.anchor_bottom = 1.0
	modal_overlay.color = Color(0.03, 0.015, 0.02, 0.88)
	modal_overlay.visible = false
	modal_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_overlay.mouse_default_cursor_shape = Control.CURSOR_ARROW
	add_child(modal_overlay)

	if tex_ui_backdrop:
		var m_bg = TextureRect.new()
		m_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		m_bg.anchor_right = 1.0
		m_bg.anchor_bottom = 1.0
		m_bg.texture = tex_ui_backdrop
		m_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		m_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		m_bg.modulate = Color(0.62, 0.54, 0.54, 0.90)
		m_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		modal_overlay.add_child(m_bg)
	
	# Modal Center Card (Ornate Parchment & Iron-Bronze Frame)
	modal_panel = PanelContainer.new()
	modal_panel.anchors_preset = Control.PRESET_CENTER
	modal_panel.anchor_left = 0.5
	modal_panel.anchor_top = 0.5
	modal_panel.anchor_right = 0.5
	modal_panel.anchor_bottom = 0.5
	modal_panel.offset_left = -370
	modal_panel.offset_top = -290
	modal_panel.offset_right = 370
	modal_panel.offset_bottom = 290
	modal_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_panel.add_theme_stylebox_override("panel", make_horror_panel("parchment_tex", 14, 3))
	modal_overlay.add_child(modal_panel)
	
	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 12)
	modal_panel.add_child(margin)
	
	var main_vbox = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 10)
	margin.add_child(main_vbox)
	
	# Header
	var title = Label.new()
	title.text = "🔱 STORY CHECKPOINTS & FAST-TRAVEL"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	title.add_theme_color_override("font_outline_color", Color(0.08, 0.02, 0.02, 1.0))
	title.add_theme_constant_override("outline_size", 4)
	title.add_theme_font_size_override("font_size", 21)
	main_vbox.add_child(title)
	
	var sub_title = Label.new()
	sub_title.text = "किसी भी सीन को तुरंत टेस्ट करने या नए अपडेट देखने के लिए चुनें:"
	sub_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_title.add_theme_color_override("font_color", Color(0.92, 0.84, 0.72))
	sub_title.add_theme_font_size_override("font_size", 13)
	main_vbox.add_child(sub_title)
	
	main_vbox.add_child(HSeparator.new())
	
	# Scrollable List of Checkpoint Cards
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 340)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(scroll)
	
	cards_vbox = VBoxContainer.new()
	cards_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(cards_vbox)
	
	populate_cards()
	
	main_vbox.add_child(HSeparator.new())
	
	# Bottom Controls: Restart Scene & Close
	var bottom_hbox = HBoxContainer.new()
	bottom_hbox.add_theme_constant_override("separation", 12)
	main_vbox.add_child(bottom_hbox)
	
	var reload_btn = Button.new()
	reload_btn.text = "🔄 RESTART CURRENT SCENE"
	reload_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reload_btn.custom_minimum_size = Vector2(0, 40)
	reload_btn.focus_mode = Control.FOCUS_NONE
	reload_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	reload_btn.add_theme_stylebox_override("normal", make_horror_panel("gold_plaque", 8, 2))
	reload_btn.add_theme_color_override("font_color", Color(0.98, 0.88, 0.62))
	reload_btn.pressed.connect(func():
		close_menu()
		get_tree().reload_current_scene()
	)
	bottom_hbox.add_child(reload_btn)
	
	var close_btn = Button.new()
	close_btn.text = "✖ RESUME GAME [ESC]"
	close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_btn.custom_minimum_size = Vector2(0, 40)
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_btn.add_theme_stylebox_override("normal", make_horror_panel("ember_btn", 8, 2))
	close_btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.88))
	close_btn.pressed.connect(close_menu)
	bottom_hbox.add_child(close_btn)

func populate_cards() -> void:
	for child in cards_vbox.get_children():
		child.queue_free()
		
	var current_scene_path: String = ""
	var cur = get_tree().current_scene
	if cur:
		current_scene_path = cur.scene_file_path
		
	for ch in CHAPTERS:
		var is_current = (ch["scene"] == current_scene_path)
		
		var card = PanelContainer.new()
		card.add_theme_stylebox_override("panel", make_horror_panel("crimson_glow" if is_current else "obsidian", 8, 2))
		
		var card_margin = MarginContainer.new()
		card_margin.add_theme_constant_override("margin_left", 8)
		card_margin.add_theme_constant_override("margin_top", 4)
		card_margin.add_theme_constant_override("margin_right", 8)
		card_margin.add_theme_constant_override("margin_bottom", 4)
		card.add_child(card_margin)
		
		var hbox = HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 14)
		card_margin.add_child(hbox)
		
		# Icon & Number
		var num_lbl = Label.new()
		num_lbl.text = "%s %s." % [ch["icon"], ch["num"]]
		num_lbl.add_theme_font_size_override("font_size", 20)
		num_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
		num_lbl.custom_minimum_size = Vector2(48, 0)
		hbox.add_child(num_lbl)
		
		# Text Details
		var text_vbox = VBoxContainer.new()
		text_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_vbox.add_theme_constant_override("separation", 2)
		hbox.add_child(text_vbox)
		
		var title_lbl = Label.new()
		title_lbl.text = ch["title"] + (" [CURRENT]" if is_current else "")
		title_lbl.add_theme_color_override("font_color", Color(1.0, 0.55, 0.35) if is_current else Color(0.98, 0.88, 0.58))
		title_lbl.add_theme_font_size_override("font_size", 14)
		text_vbox.add_child(title_lbl)
		
		var desc_lbl = Label.new()
		desc_lbl.text = ch["sub"]
		desc_lbl.add_theme_color_override("font_color", Color(0.86, 0.78, 0.68, 0.90))
		desc_lbl.add_theme_font_size_override("font_size", 11)
		text_vbox.add_child(desc_lbl)
		
		# Jump Button
		var jump_btn = Button.new()
		jump_btn.text = "PLAY ➔" if not is_current else "RELOAD 🔄"
		jump_btn.custom_minimum_size = Vector2(106, 34)
		jump_btn.focus_mode = Control.FOCUS_NONE
		jump_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		jump_btn.add_theme_stylebox_override("normal", make_horror_panel("ember_btn" if is_current else "gold_plaque", 6, 2))
		jump_btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.82))
		
		var scene_to_load = ch["scene"]
		jump_btn.pressed.connect(func(): jump_to_scene(scene_to_load))
		hbox.add_child(jump_btn)
		
		cards_vbox.add_child(card)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB or event.keycode == KEY_C or event.keycode == KEY_F1:
			toggle_menu()
		elif event.keycode == KEY_ESCAPE and is_menu_open:
			close_menu()

func toggle_menu() -> void:
	if is_menu_open:
		close_menu()
	else:
		open_menu()

func open_menu() -> void:
	is_menu_open = true
	prev_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().paused = true
	
	if mobile_controls_root:
		mobile_controls_root.visible = false
	
	populate_cards()
	
	modal_overlay.visible = true
	modal_panel.modulate.a = 1.0

func close_menu() -> void:
	is_menu_open = false
	modal_overlay.visible = false
	get_tree().paused = false
	
	var is_mobile = OS.has_feature("mobile") or OS.has_feature("android") or DisplayServer.is_touchscreen_available()
	if mobile_controls_root:
		mobile_controls_root.visible = is_mobile
	
	# Only restore captured if not going into a UI cutscene
	var cur = get_tree().current_scene
	var current_path = cur.scene_file_path if cur else ""
	if current_path == "res://scenes/phone_call_convo.tscn":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif prev_mouse_mode == Input.MOUSE_MODE_CAPTURED and not is_mobile:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func jump_to_scene(scene_path: String) -> void:
	get_tree().paused = false
	is_menu_open = false
	suppress_mobile_controls = false
	modal_overlay.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	if not ResourceLoader.exists(scene_path):
		print("ERROR: Scene file not found: ", scene_path)
		return
		
	print("Checkpoint jump to: ", scene_path)
	_ensure_controls_visibility()
	
	# Try loading freshly bypassing cache
	var ps = ResourceLoader.load(scene_path, "PackedScene", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene
	if ps:
		var packed_err = get_tree().change_scene_to_packed(ps)
		if packed_err == OK:
			_ensure_controls_visibility()
			return
			
	var err = get_tree().change_scene_to_file(scene_path)
	if err != OK:
		print("change_scene_to_file returned error %d" % err)
	_ensure_controls_visibility()

func jump_to_next_scene() -> void:
	get_tree().paused = false
	var cur = get_tree().current_scene
	var current_path = cur.scene_file_path if cur else ""
	
	var next_index: int = 0
	for i in range(CHAPTERS.size()):
		if CHAPTERS[i]["scene"] == current_path:
			next_index = (i + 1) % CHAPTERS.size()
			break
			
	var target = CHAPTERS[next_index]["scene"]
	print("Quick skipping to next scene: ", target)
	jump_to_scene(target)

func build_mobile_controls() -> void:
	mobile_controls_root = Control.new()
	mobile_controls_root.name = "MobileControls"
	mobile_controls_root.anchor_left = 0.0
	mobile_controls_root.anchor_top = 0.0
	mobile_controls_root.anchor_right = 0.0
	mobile_controls_root.anchor_bottom = 0.0
	mobile_controls_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mobile_controls_root)

	# Helper to create styled multi-touch button
	var make_touch_btn = func(text: String, size: Vector2, pos: Vector2, color_bg: Color, color_border: Color, font_size: int, on_press: Callable, on_release: Callable) -> Button:
		var btn = Button.new()
		btn.text = text
		btn.custom_minimum_size = size
		btn.size = size
		btn.position = pos
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_filter = Control.MOUSE_FILTER_STOP
		var style = StyleBoxFlat.new()
		style.bg_color = color_bg
		style.border_width_left = 3
		style.border_width_top = 3
		style.border_width_right = 3
		style.border_width_bottom = 3
		style.border_color = color_border
		style.corner_radius_top_left = 16
		style.corner_radius_top_right = 16
		style.corner_radius_bottom_right = 16
		style.corner_radius_bottom_left = 16
		style.shadow_size = 6
		style.shadow_color = Color(0, 0, 0, 0.6)
		btn.add_theme_stylebox_override("normal", style)
		
		var pressed_style = style.duplicate()
		pressed_style.bg_color = Color(min(1.0, color_bg.r * 1.8 + 0.1), min(1.0, color_bg.g * 1.8 + 0.1), min(1.0, color_bg.b * 1.8 + 0.1), 0.95)
		pressed_style.border_color = Color(1, 1, 1, 0.98)
		btn.add_theme_stylebox_override("pressed", pressed_style)
		btn.add_theme_color_override("font_color", Color(1, 1, 1, 0.98))
		btn.add_theme_font_size_override("font_size", font_size)

		var state = {"is_down": false, "touch_id": -1}
		var do_press = func():
			if not state["is_down"]:
				state["is_down"] = true
				btn.add_theme_stylebox_override("normal", pressed_style)
				on_press.call()
		var do_release = func():
			if state["is_down"]:
				state["is_down"] = false
				state["touch_id"] = -1
				btn.add_theme_stylebox_override("normal", style)
				on_release.call()

		btn.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventScreenTouch:
				if ev.pressed:
					state["touch_id"] = ev.index
					do_press.call()
				else:
					if ev.index == state["touch_id"] or state["touch_id"] == -1:
						do_release.call()
			elif ev is InputEventScreenDrag:
				if ev.index == state["touch_id"]:
					var rect = Rect2(Vector2(-70, -70), btn.size + Vector2(140, 140))
					if not rect.has_point(ev.position) and state["is_down"]:
						do_release.call()
					elif rect.has_point(ev.position) and not state["is_down"]:
						do_press.call()
			elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
				if state["touch_id"] == -1:
					if ev.pressed:
						do_press.call()
					else:
						do_release.call()
		)
		btn.button_down.connect(func(): do_press.call())
		btn.button_up.connect(func(): do_release.call())
		return btn

	# Helper to dispatch key event
	var send_key = func(keycode: Key, pressed: bool):
		var ev = InputEventKey.new()
		ev.keycode = keycode
		ev.pressed = pressed
		Input.parse_input_event(ev)

	# Helper to dispatch action event
	var send_action = func(action: String, pressed: bool):
		var ev = InputEventAction.new()
		ev.action = action
		ev.pressed = pressed
		Input.parse_input_event(ev)

	# --- Bottom-Left: Movement D-Pad (Medium 76x76 Buttons) ---
	var dpad = Control.new()
	dpad.name = "DPad"
	dpad.anchor_left = 0.0
	dpad.anchor_top = 0.0
	dpad.anchor_right = 0.0
	dpad.anchor_bottom = 0.0
	dpad.size = Vector2(260, 260)
	dpad.position = Vector2(25, 440)
	dpad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mobile_controls_root.add_child(dpad)
	dpad_node = dpad

	var bg_col = Color(0.08, 0.045, 0.045, 0.80)
	var border_col = Color(0.84, 0.60, 0.25, 0.88)

	# FWD Button
	var btn_up = make_touch_btn.call(
		"▲\nFWD", Vector2(76, 76), Vector2(85, 0), bg_col, border_col, 16,
		func():
			Input.action_press("move_forward")
			Input.action_press("ui_up")
			send_key.call(KEY_W, true)
			send_key.call(KEY_UP, true),
		func():
			Input.action_release("move_forward")
			Input.action_release("ui_up")
			send_key.call(KEY_W, false)
			send_key.call(KEY_UP, false)
	)
	dpad.add_child(btn_up)

	# BACK Button
	var btn_down = make_touch_btn.call(
		"▼\nBACK", Vector2(76, 76), Vector2(85, 170), bg_col, border_col, 16,
		func():
			Input.action_press("move_backward")
			Input.action_press("ui_down")
			send_key.call(KEY_S, true)
			send_key.call(KEY_DOWN, true),
		func():
			Input.action_release("move_backward")
			Input.action_release("ui_down")
			send_key.call(KEY_S, false)
			send_key.call(KEY_DOWN, false)
	)
	dpad.add_child(btn_down)

	# LEFT Button
	var btn_left = make_touch_btn.call(
		"◀\nLEFT", Vector2(76, 76), Vector2(0, 85), bg_col, border_col, 16,
		func():
			Input.action_press("move_left")
			Input.action_press("ui_left")
			send_key.call(KEY_A, true)
			send_key.call(KEY_LEFT, true),
		func():
			Input.action_release("move_left")
			Input.action_release("ui_left")
			send_key.call(KEY_A, false)
			send_key.call(KEY_LEFT, false)
	)
	dpad.add_child(btn_left)

	# RIGHT Button
	var btn_right = make_touch_btn.call(
		"▶\nRIGHT", Vector2(76, 76), Vector2(170, 85), bg_col, border_col, 16,
		func():
			Input.action_press("move_right")
			Input.action_press("ui_right")
			send_key.call(KEY_D, true)
			send_key.call(KEY_RIGHT, true),
		func():
			Input.action_release("move_right")
			Input.action_release("ui_right")
			send_key.call(KEY_D, false)
			send_key.call(KEY_RIGHT, false)
	)
	dpad.add_child(btn_right)

	# Center Badge
	var center_lbl = Label.new()
	center_lbl.text = "🕹️\nMOVE"
	center_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	center_lbl.position = Vector2(85, 85)
	center_lbl.size = Vector2(76, 76)
	center_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_lbl.add_theme_font_size_override("font_size", 12)
	center_lbl.add_theme_color_override("font_color", Color(0.95, 0.78, 0.42, 0.82))
	dpad.add_child(center_lbl)

	# --- Bottom-Right: Action, Flashlight, Sprint & Camera View Buttons ---
	var actions = Control.new()
	actions.name = "Actions"
	actions.anchor_left = 0.0
	actions.anchor_top = 0.0
	actions.anchor_right = 0.0
	actions.anchor_bottom = 0.0
	actions.size = Vector2(320, 250)
	actions.position = Vector2(940, 450)
	actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mobile_controls_root.add_child(actions)
	actions_node = actions

	# [E] Interact Action Button (Medium 110x92 — Crimson Ember)
	var btn_action = make_touch_btn.call(
		"⚡ [E]\nACTION", Vector2(110, 92), Vector2(180, 130),
		Color(0.38, 0.07, 0.06, 0.88), Color(1.0, 0.34, 0.18, 0.96), 17,
		func():
			Input.action_press("interact")
			send_action.call("interact", true)
			send_key.call(KEY_E, true),
		func():
			Input.action_release("interact")
			send_action.call("interact", false)
			send_key.call(KEY_E, false)
	)
	actions.add_child(btn_action)

	# [F] Flashlight Button (Medium 92x80 — Burnished Gold)
	var btn_light = make_touch_btn.call(
		"🔦 [F]\nLIGHT", Vector2(92, 80), Vector2(65, 142),
		Color(0.24, 0.16, 0.06, 0.88), Color(0.96, 0.76, 0.28, 0.95), 15,
		func():
			Input.action_press("flashlight")
			send_action.call("flashlight", true)
			send_key.call(KEY_F, true),
		func():
			Input.action_release("flashlight")
			send_action.call("flashlight", false)
			send_key.call(KEY_F, false)
	)
	actions.add_child(btn_light)

	# [RUN] Sprint Button (Medium 110x68 — Dark Bronze)
	var btn_sprint = make_touch_btn.call(
		"🏃 SPRINT\n[RUN]", Vector2(110, 68), Vector2(180, 48),
		Color(0.16, 0.09, 0.06, 0.88), Color(0.88, 0.56, 0.22, 0.95), 15,
		func():
			Input.action_press("sprint")
			send_key.call(KEY_SHIFT, true),
		func():
			Input.action_release("sprint")
			send_key.call(KEY_SHIFT, false)
	)
	actions.add_child(btn_sprint)

	# [V] Camera View Toggle Button (Medium 92x64 — Obsidian Iron)
	var btn_cam = make_touch_btn.call(
		"👁️ [V]\nVIEW", Vector2(92, 64), Vector2(65, 64),
		Color(0.10, 0.06, 0.06, 0.88), Color(0.78, 0.58, 0.30, 0.95), 14,
		func():
			send_key.call(KEY_V, true),
		func():
			send_key.call(KEY_V, false)
	)
	actions.add_child(btn_cam)

	# ==============================================================
	# --- Vehicle Controls (for Car Driving: Left Steer, Right Gas/Brake/Exit) ---
	# ==============================================================
	# Left Cluster: Steering
	var veh_steer = Control.new()
	veh_steer.name = "VehSteer"
	veh_steer.anchor_left = 0.0
	veh_steer.anchor_top = 0.0
	veh_steer.anchor_right = 0.0
	veh_steer.anchor_bottom = 0.0
	veh_steer.size = Vector2(290, 225)
	veh_steer.position = Vector2(25, 480)
	veh_steer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mobile_controls_root.add_child(veh_steer)
	veh_steer_node = veh_steer

	var steer_bg = Color(0.10, 0.055, 0.05, 0.88)
	var steer_border = Color(0.86, 0.62, 0.25, 0.95)

	# Steer Left
	var btn_steer_l = make_touch_btn.call(
		"◀◀\nSTEER L", Vector2(115, 96), Vector2(0, 60), steer_bg, steer_border, 16,
		func():
			Input.action_press("move_left")
			Input.action_press("ui_left")
			send_key.call(KEY_A, true)
			send_key.call(KEY_LEFT, true),
		func():
			Input.action_release("move_left")
			Input.action_release("ui_left")
			send_key.call(KEY_A, false)
			send_key.call(KEY_LEFT, false)
	)
	veh_steer.add_child(btn_steer_l)

	# Steer Right
	var btn_steer_r = make_touch_btn.call(
		"▶▶\nSTEER R", Vector2(115, 96), Vector2(130, 60), steer_bg, steer_border, 16,
		func():
			Input.action_press("move_right")
			Input.action_press("ui_right")
			send_key.call(KEY_D, true)
			send_key.call(KEY_RIGHT, true),
		func():
			Input.action_release("move_right")
			Input.action_release("ui_right")
			send_key.call(KEY_D, false)
			send_key.call(KEY_RIGHT, false)
	)
	veh_steer.add_child(btn_steer_r)

	var steer_tip = Label.new()
	steer_tip.text = "🏎️ CAR STEERING (मोड़ें)"
	steer_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	steer_tip.position = Vector2(0, 16)
	steer_tip.size = Vector2(245, 30)
	steer_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	steer_tip.add_theme_font_size_override("font_size", 13)
	steer_tip.add_theme_color_override("font_color", Color(0.96, 0.80, 0.42, 0.92))
	veh_steer.add_child(steer_tip)

	# Right Cluster: Gas, Brake, Exit Car
	var veh_drive = Control.new()
	veh_drive.name = "VehDrive"
	veh_drive.anchor_left = 0.0
	veh_drive.anchor_top = 0.0
	veh_drive.anchor_right = 0.0
	veh_drive.anchor_bottom = 0.0
	veh_drive.size = Vector2(360, 230)
	veh_drive.position = Vector2(900, 480)
	veh_drive.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mobile_controls_root.add_child(veh_drive)
	veh_drive_node = veh_drive

	# Gas / Accel (Forward — Burnished Gold-Bronze)
	var btn_gas = make_touch_btn.call(
		"🏎️ GAS\n[ACCEL]", Vector2(130, 96), Vector2(210, 110),
		Color(0.24, 0.16, 0.06, 0.92), Color(0.96, 0.74, 0.28, 0.96), 16,
		func():
			Input.action_press("move_forward")
			Input.action_press("ui_up")
			send_key.call(KEY_W, true)
			send_key.call(KEY_UP, true),
		func():
			Input.action_release("move_forward")
			Input.action_release("ui_up")
			send_key.call(KEY_W, false)
			send_key.call(KEY_UP, false)
	)
	veh_drive.add_child(btn_gas)

	# Brake / Reverse (Crimson Ember)
	var btn_brake = make_touch_btn.call(
		"🛑 BRAKE\n[REV]", Vector2(115, 84), Vector2(75, 122),
		Color(0.42, 0.08, 0.06, 0.92), Color(1.0, 0.34, 0.18, 0.96), 14,
		func():
			Input.action_press("move_backward")
			Input.action_press("ui_down")
			send_key.call(KEY_S, true)
			send_key.call(KEY_DOWN, true),
		func():
			Input.action_release("move_backward")
			Input.action_release("ui_down")
			send_key.call(KEY_S, false)
			send_key.call(KEY_DOWN, false)
	)
	veh_drive.add_child(btn_brake)

	# Exit Car button
	var btn_exit_car = make_touch_btn.call(
		"🚪 EXIT CAR\n[उतरें]", Vector2(130, 56), Vector2(210, 36),
		Color(0.32, 0.08, 0.07, 0.95), Color(0.96, 0.56, 0.26, 0.98), 14,
		func():
			Input.action_press("exit_car")
			send_action.call("exit_car", true)
			send_key.call(KEY_BACKSPACE, true),
		func():
			Input.action_release("exit_car")
			send_action.call("exit_car", false)
			send_key.call(KEY_BACKSPACE, false)
	)
	veh_drive.add_child(btn_exit_car)

	# Camera View Toggle in Car
	var btn_veh_view = make_touch_btn.call(
		"👁️ [V]\nCAM", Vector2(95, 56), Vector2(95, 48),
		Color(0.10, 0.06, 0.06, 0.88), Color(0.78, 0.58, 0.30, 0.95), 13,
		func():
			send_key.call(KEY_V, true),
		func():
			send_key.call(KEY_V, false)
	)
	veh_drive.add_child(btn_veh_view)
