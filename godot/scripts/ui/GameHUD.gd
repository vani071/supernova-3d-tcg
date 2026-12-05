extends Control
class_name GameHUD
## Full Supernova Tactical HUD: Cosmic Loader, Setup & Deck Preview Modal, Top Bar, Hand Dock, Inspector, Toasts & Victory Overlay.

var arena: CosmicArena3D = null

# Top Bar references
var _plr_lp_lbl: Label
var _ai_lp_lbl: Label
var _plr_counts_lbl: Label
var _ai_counts_lbl: Label
var _cycle_lbl: Label
var _phase_lbl: Label
var _cam_btn: Button

# Prompt Banner
var _prompt_panel: PanelContainer
var _prompt_lbl: Label

# Right Inspector & Controls
var _insp_art: TextureRect
var _insp_level_lbl: Label
var _insp_type_lbl: Label
var _insp_name_lbl: Label
var _insp_atk_lbl: Label
var _insp_def_lbl: Label
var _insp_day_lbl: Label
var _insp_night_lbl: Label
var _insp_hand_lbl: Label

var _btn_activate_effect: Button
var _btn_switch_stance: Button
var _btn_summon_partner: Button
var _btn_redo_summon: Button
var _btn_battle: Button
var _btn_end_turn: Button
var _log_box: RichTextLabel

# Bottom Hand Dock
var _hand_hbox: HBoxContainer
var _hand_title_lbl: Label

# Overlays
var _toast_vbox: VBoxContainer
var _setup_overlay: ColorRect
var _deck_preview_vbox: VBoxContainer
var _deck_preview_summary: Label
var _setup_deck_key: String = "A"
var _setup_partner_id: String = "SN-31"
var _setup_cycle: String = "DAY"
var _deck_btn_a: Button
var _deck_btn_b: Button
var _partner_btns: Dictionary = {}
var _cycle_btn_day: Button
var _cycle_btn_night: Button

var _victory_overlay: ColorRect
var _victory_title: Label
var _victory_reason: Label

var _loader_overlay: ColorRect
var _loader_bar: ProgressBar


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_build_hud_layout()
	_build_setup_modal()
	_build_victory_overlay()
	_build_loader_overlay()

	GameEngine.state_changed.connect(_refresh_ui)
	GameEngine.log_added.connect(_on_log_added)
	GameEngine.effect_toast.connect(_show_toast)
	GameEngine.match_ended.connect(_on_match_ended)

	_refresh_deck_preview()
	_play_loader_sequence()


func bind_arena(p_arena: CosmicArena3D) -> void:
	arena = p_arena
	arena.card_3d_clicked.connect(_on_3d_card_clicked)
	if _cam_btn != null:
		_cam_btn.text = "🎥 " + arena.get_camera_preset_label()


func _make_panel_style(bg: Color, border: Color, radius: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(10)
	return sb


func _build_hud_layout() -> void:
	# 1. TOP STATUS BAR
	var top_bar := PanelContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_bottom = 58.0
	top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.07, 0.14, 0.92), Color(0.28, 0.36, 0.58, 0.7), 0))
	add_child(top_bar)

	var top_hbox := HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 18)
	top_bar.add_child(top_hbox)

	var plr_box := VBoxContainer.new()
	_plr_lp_lbl = Label.new()
	_plr_lp_lbl.text = "YOU: 7000 LP"
	_plr_lp_lbl.add_theme_font_size_override("font_size", 18)
	_plr_lp_lbl.add_theme_color_override("font_color", Color(0.32, 0.92, 0.62))
	_plr_counts_lbl = Label.new()
	_plr_counts_lbl.text = "Deck: 40 · UW: 0"
	_plr_counts_lbl.add_theme_font_size_override("font_size", 12)
	_plr_counts_lbl.add_theme_color_override("font_color", Color(0.75, 0.82, 0.94))
	plr_box.add_child(_plr_lp_lbl)
	plr_box.add_child(_plr_counts_lbl)
	top_hbox.add_child(plr_box)

	var spacer_l := Control.new()
	spacer_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hbox.add_child(spacer_l)

	var center_box := VBoxContainer.new()
	center_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_cycle_lbl = Label.new()
	_cycle_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cycle_lbl.text = "☀️ DAY (1/2) · TURN 1"
	_cycle_lbl.add_theme_font_size_override("font_size", 18)
	_cycle_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	_phase_lbl = Label.new()
	_phase_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_phase_lbl.text = "MAIN PHASE 1 · YOUR TURN"
	_phase_lbl.add_theme_font_size_override("font_size", 12)
	_phase_lbl.add_theme_color_override("font_color", Color(0.78, 0.86, 1.0))
	center_box.add_child(_cycle_lbl)
	center_box.add_child(_phase_lbl)
	top_hbox.add_child(center_box)

	var spacer_r := Control.new()
	spacer_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hbox.add_child(spacer_r)

	var ai_box := VBoxContainer.new()
	_ai_lp_lbl = Label.new()
	_ai_lp_lbl.text = "RIVAL: 7000 LP"
	_ai_lp_lbl.add_theme_font_size_override("font_size", 18)
	_ai_lp_lbl.add_theme_color_override("font_color", Color(0.99, 0.46, 0.54))
	_ai_counts_lbl = Label.new()
	_ai_counts_lbl.text = "Deck: 40 · UW: 0"
	_ai_counts_lbl.add_theme_font_size_override("font_size", 12)
	_ai_counts_lbl.add_theme_color_override("font_color", Color(0.82, 0.76, 0.90))
	ai_box.add_child(_ai_lp_lbl)
	ai_box.add_child(_ai_counts_lbl)
	top_hbox.add_child(ai_box)

	_cam_btn = Button.new()
	_cam_btn.text = "🎥 Commander View"
	_cam_btn.pressed.connect(func():
		if arena != null:
			_cam_btn.text = "🎥 " + arena.cycle_camera_preset()
	)
	top_hbox.add_child(_cam_btn)

	var new_btn := Button.new()
	new_btn.text = "⚙ Setup"
	new_btn.pressed.connect(func():
		_setup_overlay.visible = true
		_refresh_deck_preview()
	)
	top_hbox.add_child(new_btn)

	# 2. INTERACTIVE PROMPT BANNER (Sacrifice / Attack target hint)
	_prompt_panel = PanelContainer.new()
	_prompt_panel.anchor_left = 0.22
	_prompt_panel.anchor_right = 0.68
	_prompt_panel.anchor_top = 0.0
	_prompt_panel.anchor_bottom = 0.0
	_prompt_panel.offset_top = 66.0
	_prompt_panel.offset_bottom = 108.0
	_prompt_panel.visible = false
	_prompt_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.24, 0.16, 0.04, 0.94), Color(1.0, 0.80, 0.25, 0.95), 8))
	add_child(_prompt_panel)

	var p_hbox := HBoxContainer.new()
	_prompt_panel.add_child(p_hbox)
	_prompt_lbl = Label.new()
	_prompt_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prompt_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.78))
	p_hbox.add_child(_prompt_lbl)
	var cancel_btn := Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.pressed.connect(func(): GameEngine.cancel_pending_actions())
	p_hbox.add_child(cancel_btn)

	# 3. RIGHT INSPECTOR & TACTICAL CONTROL SIDEBAR
	var right_panel := PanelContainer.new()
	right_panel.anchor_left = 1.0
	right_panel.anchor_right = 1.0
	right_panel.anchor_top = 0.0
	right_panel.anchor_bottom = 1.0
	right_panel.offset_left = -335.0
	right_panel.offset_top = 64.0
	right_panel.offset_right = -8.0
	right_panel.offset_bottom = -8.0
	right_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.07, 0.14, 0.90), Color(0.30, 0.38, 0.62, 0.75), 10))
	add_child(right_panel)

	var r_vbox := VBoxContainer.new()
	r_vbox.add_theme_constant_override("separation", 6)
	right_panel.add_child(r_vbox)

	var insp_header := HBoxContainer.new()
	_insp_level_lbl = Label.new()
	_insp_level_lbl.text = "LEVEL 3 ★★★"
	_insp_level_lbl.add_theme_color_override("font_color", Color(0.99, 0.82, 0.30))
	_insp_level_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_type_lbl = Label.new()
	_insp_type_lbl.text = "ATTACK"
	_insp_type_lbl.add_theme_color_override("font_color", Color(0.75, 0.85, 1.0))
	insp_header.add_child(_insp_level_lbl)
	insp_header.add_child(_insp_type_lbl)
	r_vbox.add_child(insp_header)

	_insp_name_lbl = Label.new()
	_insp_name_lbl.text = "Select a Card to Inspect"
	_insp_name_lbl.add_theme_font_size_override("font_size", 16)
	_insp_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r_vbox.add_child(_insp_name_lbl)

	var art_row := HBoxContainer.new()
	art_row.add_theme_constant_override("separation", 10)
	r_vbox.add_child(art_row)

	_insp_art = TextureRect.new()
	_insp_art.custom_minimum_size = Vector2(96, 132)
	_insp_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_insp_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art_row.add_child(_insp_art)

	var stats_col := VBoxContainer.new()
	stats_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_col.alignment = BoxContainer.ALIGNMENT_CENTER
	_insp_atk_lbl = Label.new()
	_insp_atk_lbl.text = "⚔ ATK: —"
	_insp_atk_lbl.add_theme_font_size_override("font_size", 15)
	_insp_def_lbl = Label.new()
	_insp_def_lbl.text = "🛡 DEF: —"
	_insp_def_lbl.add_theme_font_size_override("font_size", 15)
	stats_col.add_child(_insp_atk_lbl)
	stats_col.add_child(_insp_def_lbl)
	art_row.add_child(stats_col)

	var effect_scroll := ScrollContainer.new()
	effect_scroll.custom_minimum_size = Vector2(0, 135)
	r_vbox.add_child(effect_scroll)
	var eff_v := VBoxContainer.new()
	eff_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	effect_scroll.add_child(eff_v)

	_insp_hand_lbl = Label.new()
	_insp_hand_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_hand_lbl.add_theme_font_size_override("font_size", 12)
	_insp_hand_lbl.add_theme_color_override("font_color", Color(0.86, 0.72, 1.0))
	eff_v.add_child(_insp_hand_lbl)

	_insp_day_lbl = Label.new()
	_insp_day_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_day_lbl.add_theme_font_size_override("font_size", 12)
	_insp_day_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.56))
	eff_v.add_child(_insp_day_lbl)

	_insp_night_lbl = Label.new()
	_insp_night_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_night_lbl.add_theme_font_size_override("font_size", 12)
	_insp_night_lbl.add_theme_color_override("font_color", Color(0.68, 0.82, 1.0))
	eff_v.add_child(_insp_night_lbl)

	# Action Buttons Grid
	var act_grid := GridContainer.new()
	act_grid.columns = 2
	act_grid.add_theme_constant_override("h_separation", 6)
	act_grid.add_theme_constant_override("v_separation", 6)
	r_vbox.add_child(act_grid)

	_btn_activate_effect = Button.new()
	_btn_activate_effect.text = "⚡ Activate Effect"
	_btn_activate_effect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_activate_effect.pressed.connect(_on_activate_effect_pressed)
	act_grid.add_child(_btn_activate_effect)

	_btn_switch_stance = Button.new()
	_btn_switch_stance.text = "🔄 Switch Stance"
	_btn_switch_stance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_switch_stance.pressed.connect(_on_switch_stance_pressed)
	act_grid.add_child(_btn_switch_stance)

	_btn_summon_partner = Button.new()
	_btn_summon_partner.text = "★ Summon Partner"
	_btn_summon_partner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_summon_partner.pressed.connect(func():
		var p_card: Dictionary = GameEngine.players["PLAYER"]["partner"]
		var pos := "HORIZONTAL" if p_card.get("type") == "Defense" else "VERTICAL"
		GameEngine.request_player_summon("PARTNER", -1, pos)
	)
	act_grid.add_child(_btn_summon_partner)

	_btn_redo_summon = Button.new()
	_btn_redo_summon.text = "↩ Redo Summon"
	_btn_redo_summon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_redo_summon.pressed.connect(func(): GameEngine.undo_last_summon())
	act_grid.add_child(_btn_redo_summon)

	_btn_battle = Button.new()
	_btn_battle.text = "⚔ Battle Phase"
	_btn_battle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_battle.pressed.connect(func(): GameEngine.enter_battle_phase())
	act_grid.add_child(_btn_battle)

	_btn_end_turn = Button.new()
	_btn_end_turn.text = "⏭ End Turn"
	_btn_end_turn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_end_turn.pressed.connect(func(): GameEngine.end_player_turn())
	act_grid.add_child(_btn_end_turn)

	var log_title := Label.new()
	log_title.text = "BATTLE LOG"
	log_title.add_theme_font_size_override("font_size", 11)
	log_title.add_theme_color_override("font_color", Color(0.62, 0.70, 0.86))
	r_vbox.add_child(log_title)

	_log_box = RichTextLabel.new()
	_log_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_box.scroll_following = true
	_log_box.bbcode_enabled = false
	_log_box.add_theme_font_size_override("normal_font_size", 11)
	r_vbox.add_child(_log_box)

	# 4. BOTTOM HAND DOCK
	var hand_panel := PanelContainer.new()
	hand_panel.anchor_left = 0.0
	hand_panel.anchor_right = 1.0
	hand_panel.anchor_top = 1.0
	hand_panel.anchor_bottom = 1.0
	hand_panel.offset_left = 8.0
	hand_panel.offset_right = -345.0
	hand_panel.offset_top = -152.0
	hand_panel.offset_bottom = -8.0
	hand_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.07, 0.14, 0.90), Color(0.28, 0.36, 0.58, 0.72), 10))
	add_child(hand_panel)

	var h_vbox := VBoxContainer.new()
	hand_panel.add_child(h_vbox)
	_hand_title_lbl = Label.new()
	_hand_title_lbl.text = "YOUR HAND (0)"
	_hand_title_lbl.add_theme_font_size_override("font_size", 12)
	_hand_title_lbl.add_theme_color_override("font_color", Color(0.75, 0.84, 0.98))
	h_vbox.add_child(_hand_title_lbl)

	var hand_scroll := ScrollContainer.new()
	hand_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hand_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h_vbox.add_child(hand_scroll)

	_hand_hbox = HBoxContainer.new()
	_hand_hbox.add_theme_constant_override("separation", 8)
	hand_scroll.add_child(_hand_hbox)

	# 5. FLOATING EFFECT TOAST STACK (Top-Left)
	_toast_vbox = VBoxContainer.new()
	_toast_vbox.anchor_left = 0.0
	_toast_vbox.anchor_top = 0.0
	_toast_vbox.offset_left = 14.0
	_toast_vbox.offset_top = 68.0
	_toast_vbox.custom_minimum_size = Vector2(280, 0)
	_toast_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_toast_vbox)


func _build_setup_modal() -> void:
	_setup_overlay = ColorRect.new()
	_setup_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_setup_overlay.color = Color(0.02, 0.03, 0.08, 0.88)
	add_child(_setup_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_setup_overlay.add_child(center)

	var modal := PanelContainer.new()
	modal.custom_minimum_size = Vector2(880, 560)
	modal.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.16, 0.98), Color(0.95, 0.74, 0.28, 0.85), 14))
	center.add_child(modal)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	modal.add_child(root_v)

	var title := Label.new()
	title.text = "✦ SUPERNOVA — 3D CELESTIAL TCG (GODOT 4 · GDD v1.1)"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	root_v.add_child(title)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 16)
	root_v.add_child(cols)

	# Left Column: Deck, Partner, Cycle Selection
	var left_v := VBoxContainer.new()
	left_v.custom_minimum_size = Vector2(360, 0)
	left_v.add_theme_constant_override("separation", 10)
	cols.add_child(left_v)

	var d_lbl := Label.new()
	d_lbl.text = "1. CHOOSE YOUR STARTER DECK"
	d_lbl.add_theme_color_override("font_color", Color(0.76, 0.86, 1.0))
	left_v.add_child(d_lbl)

	_deck_btn_a = Button.new()
	_deck_btn_a.text = "☀ Deck A: Solar Recursion (17 ATK / 11 DEF / 12 SUP)"
	_deck_btn_a.pressed.connect(func():
		_setup_deck_key = "A"
		_setup_partner_id = "SN-31"
		_refresh_deck_preview()
	)
	left_v.add_child(_deck_btn_a)

	_deck_btn_b = Button.new()
	_deck_btn_b.text = "🌙 Deck B: Lunar Eclipse Control (11 ATK / 17 DEF / 12 SUP)"
	_deck_btn_b.pressed.connect(func():
		_setup_deck_key = "B"
		_setup_partner_id = "SN-32"
		_refresh_deck_preview()
	)
	left_v.add_child(_deck_btn_b)

	var p_lbl := Label.new()
	p_lbl.text = "2. CHOOSE MYTHIC PARTNER (LV3)"
	p_lbl.add_theme_color_override("font_color", Color(0.76, 0.86, 1.0))
	left_v.add_child(p_lbl)

	for pid in CardDatabase.get_partner_ids():
		var proto := CardDatabase.get_card_proto(pid)
		var pb := Button.new()
		pb.text = "★ %s (%s · %d/%d)" % [str(proto.get("name", pid)), str(proto.get("type", "")), int(proto.get("atk", 0)), int(proto.get("def", 0))]
		pb.pressed.connect(func():
			_setup_partner_id = pid
			_refresh_deck_preview()
		)
		left_v.add_child(pb)
		_partner_btns[pid] = pb

	var c_lbl := Label.new()
	c_lbl.text = "3. STARTING CELESTIAL CYCLE"
	c_lbl.add_theme_color_override("font_color", Color(0.76, 0.86, 1.0))
	left_v.add_child(c_lbl)

	var c_hbox := HBoxContainer.new()
	_cycle_btn_day = Button.new()
	_cycle_btn_day.text = "☀ DAY (+200 ATK)"
	_cycle_btn_day.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cycle_btn_day.pressed.connect(func():
		_setup_cycle = "DAY"
		_refresh_deck_preview()
	)
	_cycle_btn_night = Button.new()
	_cycle_btn_night.text = "🌙 NIGHT (+200 DEF)"
	_cycle_btn_night.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cycle_btn_night.pressed.connect(func():
		_setup_cycle = "NIGHT"
		_refresh_deck_preview()
	)
	c_hbox.add_child(_cycle_btn_day)
	c_hbox.add_child(_cycle_btn_night)
	left_v.add_child(c_hbox)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_v.add_child(spacer)

	var start_btn := Button.new()
	start_btn.text = "⚔ LAUNCH 3D CELESTIAL DUEL"
	start_btn.custom_minimum_size = Vector2(0, 48)
	start_btn.pressed.connect(func():
		_setup_overlay.visible = false
		GameEngine.start_new_match(_setup_deck_key, _setup_partner_id, _setup_cycle, "FIRST")
	)
	left_v.add_child(start_btn)

	# Right Column: Live Interactive Deck Preview Window
	var prev_panel := PanelContainer.new()
	prev_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prev_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prev_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.03, 0.05, 0.10, 0.95), Color(0.32, 0.44, 0.70, 0.65), 10))
	cols.add_child(prev_panel)

	var pv_root := VBoxContainer.new()
	prev_panel.add_child(pv_root)
	_deck_preview_summary = Label.new()
	_deck_preview_summary.add_theme_font_size_override("font_size", 14)
	_deck_preview_summary.add_theme_color_override("font_color", Color(0.99, 0.85, 0.36))
	pv_root.add_child(_deck_preview_summary)

	var pv_scroll := ScrollContainer.new()
	pv_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv_root.add_child(pv_scroll)

	_deck_preview_vbox = VBoxContainer.new()
	_deck_preview_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deck_preview_vbox.add_theme_constant_override("separation", 4)
	pv_scroll.add_child(_deck_preview_vbox)


func _refresh_deck_preview() -> void:
	_deck_btn_a.modulate = Color(1.0, 0.92, 0.55) if _setup_deck_key == "A" else Color(0.75, 0.80, 0.90)
	_deck_btn_b.modulate = Color(0.72, 0.88, 1.0) if _setup_deck_key == "B" else Color(0.75, 0.80, 0.90)
	for pid in _partner_btns.keys():
		_partner_btns[pid].modulate = Color(1.0, 0.90, 0.45) if pid == _setup_partner_id else Color(0.78, 0.82, 0.90)
	_cycle_btn_day.modulate = Color(1.0, 0.90, 0.45) if _setup_cycle == "DAY" else Color(0.72, 0.78, 0.88)
	_cycle_btn_night.modulate = Color(0.72, 0.84, 1.0) if _setup_cycle == "NIGHT" else Color(0.72, 0.78, 0.88)

	for child in _deck_preview_vbox.get_children():
		child.queue_free()

	var deck_def: Dictionary = CardDatabase.starter_decks.get(_setup_deck_key, {})
	var cards: Array = deck_def.get("cards", [])
	_deck_preview_summary.text = "DECK PREVIEW — %s (%d Cards + Partner)" % [str(deck_def.get("name", "")), cards.size()]

	var counts: Dictionary = {}
	var order: Array = []
	for cid in cards:
		var s := str(cid)
		if not counts.has(s):
			counts[s] = 0
			order.append(s)
		counts[s] = int(counts[s]) + 1

	for cid in order:
		var proto := CardDatabase.get_card_proto(cid)
		var lvl := int(proto.get("level", 0))
		var lvl_str := "LEVEL 0" if lvl == 0 else "LV %d %s" % [lvl, "★".repeat(lvl)]
		var row := Label.new()
		row.text = "%dx  [%s · %s]  %s  (⚔%d / 🛡%d)" % [
			int(counts[cid]), lvl_str, str(proto.get("type", "")),
			str(proto.get("name", cid)), int(proto.get("atk", 0)), int(proto.get("def", 0))
		]
		row.add_theme_font_size_override("font_size", 12)
		row.add_theme_color_override("font_color", Color(0.88, 0.92, 0.98))
		_deck_preview_vbox.add_child(row)


func _build_victory_overlay() -> void:
	_victory_overlay = ColorRect.new()
	_victory_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victory_overlay.color = Color(0.02, 0.03, 0.08, 0.84)
	_victory_overlay.visible = false
	add_child(_victory_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_victory_overlay.add_child(center)

	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(460, 220)
	box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.07, 0.09, 0.18, 0.98), Color(1.0, 0.82, 0.30, 0.95), 14))
	center.add_child(box)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 14)
	box.add_child(v)

	_victory_title = Label.new()
	_victory_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_title.add_theme_font_size_override("font_size", 28)
	v.add_child(_victory_title)

	_victory_reason = Label.new()
	_victory_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_victory_reason)

	var again := Button.new()
	again.text = "Play Again"
	again.custom_minimum_size = Vector2(180, 42)
	again.pressed.connect(func():
		_victory_overlay.visible = false
		_setup_overlay.visible = true
	)
	v.add_child(again)


func _build_loader_overlay() -> void:
	_loader_overlay = ColorRect.new()
	_loader_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loader_overlay.color = Color(0.02, 0.025, 0.065, 1.0)
	add_child(_loader_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loader_overlay.add_child(center)

	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(420, 120)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	center.add_child(v)

	var lbl := Label.new()
	lbl.text = "✦ SUPERNOVA 3D TCG · IGNITING COSMIC ARENA..."
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	v.add_child(lbl)

	_loader_bar = ProgressBar.new()
	_loader_bar.min_value = 0.0
	_loader_bar.max_value = 100.0
	_loader_bar.value = 0.0
	_loader_bar.custom_minimum_size = Vector2(360, 22)
	v.add_child(_loader_bar)


func _play_loader_sequence() -> void:
	var tw := create_tween()
	tw.tween_property(_loader_bar, "value", 100.0, 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_loader_overlay, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func(): _loader_overlay.visible = false)


func _refresh_ui() -> void:
	var plr: Dictionary = GameEngine.players["PLAYER"]
	var ai: Dictionary = GameEngine.players["AI"]
	var cycle := GameEngine.get_global_cycle()

	_plr_lp_lbl.text = "YOU: %d LP" % int(plr["lp"])
	_ai_lp_lbl.text = "RIVAL: %d LP" % int(ai["lp"])
	_plr_counts_lbl.text = "Deck: %d · UW: %d · Hand: %d" % [plr["deck"].size(), plr["underworld"].size(), plr["hand"].size()]
	_ai_counts_lbl.text = "Deck: %d · UW: %d · Hand: %d" % [ai["deck"].size(), ai["underworld"].size(), ai["hand"].size()]
	_cycle_lbl.text = "%s %s (%d/2) · TURN %d" % ["☀️" if cycle == "DAY" else "🌙", cycle, GameEngine.get_cycle_step(), GameEngine.turn]
	_cycle_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35) if cycle == "DAY" else Color(0.66, 0.78, 1.0))
	_phase_lbl.text = "%s · %s" % [GameEngine.phase, "YOUR TURN" if GameEngine.active_player == "PLAYER" else "AI RIVAL THINKING..."]

	# Prompt Banner
	if not GameEngine.pending_summon.is_empty():
		var req := int(GameEngine.pending_summon["required"])
		var ch := GameEngine.pending_summon["chosen"].size()
		_prompt_lbl.text = "Select %d sacrifice card(s) on your board (%d/%d chosen) for %s." % [req, ch, req, str(GameEngine.pending_summon["card"]["name"])]
		_prompt_panel.visible = true
	elif GameEngine.pending_attack_slot != -1:
		_prompt_lbl.text = "⚔ Select an enemy card on the 3D board to attack (or click again to cancel)."
		_prompt_panel.visible = true
	else:
		_prompt_panel.visible = false

	# Action Buttons
	var is_plr_main := GameEngine.active_player == "PLAYER" and (GameEngine.phase == "MAIN1" or GameEngine.phase == "MAIN2") and not GameEngine.game_over
	_btn_battle.disabled = not (GameEngine.active_player == "PLAYER" and GameEngine.phase == "MAIN1" and GameEngine.turn > 1 and not GameEngine.game_over)
	_btn_end_turn.disabled = not (GameEngine.active_player == "PLAYER" and not GameEngine.game_over)
	_btn_redo_summon.disabled = not GameEngine.can_undo_summon()

	var partner_ok := is_plr_main and bool(plr["partnerInZone"]) and not plr["partner"].is_empty() and bool(GameEngine.can_summon_card("PLAYER", plr["partner"])["ok"])
	_btn_summon_partner.disabled = not partner_ok

	var sel := GameEngine.selected_card_ref
	var sel_card := _resolve_selected_card(sel)
	if not sel_card.is_empty():
		_inspect_card(sel_card)
	var sel_is_plr_field := sel.get("zone") == "FIELD" and sel.get("owner") == "PLAYER" and not sel_card.is_empty()
	_btn_activate_effect.disabled = not (is_plr_main and sel_is_plr_field and GameEngine.has_ready_field_effect(sel_card))
	_btn_switch_stance.disabled = not (is_plr_main and sel_is_plr_field and int(sel_card["turnSummoned"]) < GameEngine.turn and not bool(sel_card["switchedPosThisTurn"]))

	# Rebuild Bottom Hand Cards (Level-only badge, clean stats, Summon ATK/DEF + Hand Trigger)
	_hand_title_lbl.text = "YOUR HAND (%d)" % plr["hand"].size()
	for child in _hand_hbox.get_children():
		child.queue_free()

	for idx in range(plr["hand"].size()):
		var card: Dictionary = plr["hand"][idx]
		var chk := GameEngine.can_summon_card("PLAYER", card)
		var stats := GameEngine.get_effective_stats(card)
		var atk_delta := int(stats["atk"]) - int(card["baseAtk"])
		var def_delta := int(stats["def"]) - int(card["baseDef"])
		var lvl := int(card["level"])
		var lvl_text := "LEVEL 0" if lvl == 0 else "LV %d %s" % [lvl, "★".repeat(lvl)]

		var card_panel := PanelContainer.new()
		card_panel.custom_minimum_size = Vector2(174, 108)
		var border_col := Color(0.98, 0.78, 0.25, 0.9) if bool(chk["ok"]) and is_plr_main else Color(0.30, 0.36, 0.52, 0.75)
		card_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.11, 0.20, 0.95), border_col, 8))

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 3)
		card_panel.add_child(cv)

		var top_r := HBoxContainer.new()
		var l_lbl := Label.new()
		l_lbl.text = lvl_text
		l_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l_lbl.add_theme_font_size_override("font_size", 11)
		l_lbl.add_theme_color_override("font_color", Color(0.99, 0.83, 0.30))
		var t_lbl := Label.new()
		t_lbl.text = str(card["type"])
		t_lbl.add_theme_font_size_override("font_size", 10)
		t_lbl.add_theme_color_override("font_color", Color(0.75, 0.85, 1.0))
		top_r.add_child(l_lbl)
		top_r.add_child(t_lbl)
		cv.add_child(top_r)

		var n_btn := Button.new()
		n_btn.text = str(card["name"])
		n_btn.flat = true
		n_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		n_btn.clip_text = true
		n_btn.add_theme_font_size_override("font_size", 12)
		n_btn.pressed.connect(func():
			GameEngine.selected_card_ref = {"zone": "HAND", "owner": "PLAYER", "index": idx}
			_inspect_card(card)
		)
		cv.add_child(n_btn)

		var st_r := HBoxContainer.new()
		var a_lbl := Label.new()
		a_lbl.text = "⚔%d" % int(stats["atk"])
		a_lbl.add_theme_font_size_override("font_size", 11)
		a_lbl.add_theme_color_override("font_color", Color(0.29, 0.87, 0.50) if atk_delta > 0 else (Color(0.98, 0.44, 0.52) if atk_delta < 0 else Color(0.90, 0.92, 0.96)))
		var d_lbl := Label.new()
		d_lbl.text = "  🛡%d" % int(stats["def"])
		d_lbl.add_theme_font_size_override("font_size", 11)
		d_lbl.add_theme_color_override("font_color", Color(0.29, 0.87, 0.50) if def_delta > 0 else (Color(0.98, 0.44, 0.52) if def_delta < 0 else Color(0.90, 0.92, 0.96)))
		st_r.add_child(a_lbl)
		st_r.add_child(d_lbl)
		cv.add_child(st_r)

		var btns := HBoxContainer.new()
		btns.add_theme_constant_override("separation", 4)
		var atk_b := Button.new()
		atk_b.text = "⚔ ATK"
		atk_b.disabled = not (is_plr_main and bool(chk["ok"]))
		atk_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		atk_b.add_theme_font_size_override("font_size", 10)
		atk_b.pressed.connect(func(): GameEngine.request_player_summon("HAND", idx, "VERTICAL"))
		btns.add_child(atk_b)

		var def_b := Button.new()
		def_b.text = "🛡 DEF"
		def_b.disabled = not (is_plr_main and bool(chk["ok"]))
		def_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		def_b.add_theme_font_size_override("font_size", 10)
		def_b.pressed.connect(func(): GameEngine.request_player_summon("HAND", idx, "HORIZONTAL"))
		btns.add_child(def_b)

		if bool(card.get("hasHandTrigger", false)):
			var ht_b := Button.new()
			ht_b.text = "⚡"
			ht_b.tooltip_text = "Activate Hand-Trigger Support Effect"
			ht_b.disabled = not is_plr_main
			ht_b.add_theme_font_size_override("font_size", 10)
			ht_b.pressed.connect(func(): GameEngine.activate_hand_trigger("PLAYER", idx))
			btns.add_child(ht_b)

		cv.add_child(btns)
		_hand_hbox.add_child(card_panel)


func _resolve_selected_card(ref: Dictionary) -> Dictionary:
	if ref.is_empty():
		return {}
	var owner_key := str(ref.get("owner", "PLAYER"))
	var p: Dictionary = GameEngine.players.get(owner_key, {})
	if p.is_empty():
		return {}
	var zone := str(ref.get("zone", ""))
	var idx := int(ref.get("index", -1))
	if zone == "FIELD" and idx >= 0 and idx < 5 and p["field"][idx] != null:
		return p["field"][idx]
	if zone == "HAND" and idx >= 0 and idx < p["hand"].size():
		return p["hand"][idx]
	if zone == "PARTNER":
		return p.get("partner", {})
	return {}


func _inspect_card(card: Dictionary) -> void:
	if card.is_empty():
		return
	var lvl := int(card.get("level", 0))
	_insp_level_lbl.text = "LEVEL 0" if lvl == 0 else "LEVEL %d %s" % [lvl, "★".repeat(lvl)]
	_insp_type_lbl.text = str(card.get("type", "")).to_upper()
	_insp_name_lbl.text = str(card.get("name", ""))
	_insp_art.texture = CardDatabase.get_texture(str(card.get("artPath", "")))

	var stats := GameEngine.get_effective_stats(card)
	var atk_delta := int(stats["atk"]) - int(card.get("baseAtk", 0))
	var def_delta := int(stats["def"]) - int(card.get("baseDef", 0))

	_insp_atk_lbl.text = "⚔ ATK: %d%s" % [int(stats["atk"]), " (%+d)" % atk_delta if atk_delta != 0 else ""]
	_insp_atk_lbl.add_theme_color_override("font_color", Color(0.29, 0.87, 0.50) if atk_delta > 0 else (Color(0.98, 0.44, 0.52) if atk_delta < 0 else Color(1.0, 0.96, 0.88)))
	_insp_def_lbl.text = "🛡 DEF: %d%s" % [int(stats["def"]), " (%+d)" % def_delta if def_delta != 0 else ""]
	_insp_def_lbl.add_theme_color_override("font_color", Color(0.29, 0.87, 0.50) if def_delta > 0 else (Color(0.98, 0.44, 0.52) if def_delta < 0 else Color(0.86, 0.92, 1.0)))

	var ht := str(card.get("handText", ""))
	_insp_hand_lbl.visible = not ht.is_empty()
	_insp_hand_lbl.text = "⚡ HAND: %s" % ht if not ht.is_empty() else ""
	_insp_day_lbl.text = "☀️ DAY: %s" % str(card.get("dayText", ""))
	_insp_night_lbl.text = "🌙 NIGHT: %s" % str(card.get("nightText", ""))


func _on_3d_card_clicked(card_data: Dictionary, zone_type: String, owner_key: String, slot_index: int) -> void:
	_inspect_card(card_data)

	# 1. Choosing sacrifices for pending summon
	if not GameEngine.pending_summon.is_empty():
		if owner_key == "PLAYER" and zone_type == "FIELD":
			GameEngine.toggle_pending_sacrifice_slot(slot_index)
		return

	# 2. Battle Phase attack interactions
	if GameEngine.active_player == "PLAYER" and GameEngine.phase == "BATTLE" and not GameEngine.game_over:
		if owner_key == "PLAYER" and zone_type == "FIELD":
			if GameEngine.can_card_attack(card_data):
				var has_ai_cards := false
				for foe in GameEngine.players["AI"]["field"]:
					if foe != null:
						has_ai_cards = true
						break
				if not has_ai_cards:
					GameEngine.pending_attack_slot = -1
					GameEngine.execute_attack("PLAYER", slot_index, -1)
				else:
					GameEngine.pending_attack_slot = slot_index
					GameEngine.selected_card_ref = {"zone": "FIELD", "owner": "PLAYER", "index": slot_index}
					GameEngine.state_changed.emit()
			else:
				_show_toast("Cannot Attack", "Switch to Attack stance or already attacked this turn.", "warn")
			return
		elif owner_key == "AI" and zone_type == "FIELD" and GameEngine.pending_attack_slot != -1:
			var atk_slot := GameEngine.pending_attack_slot
			GameEngine.pending_attack_slot = -1
			GameEngine.execute_attack("PLAYER", atk_slot, slot_index)
			return

	# 3. Default: Select & inspect card
	GameEngine.selected_card_ref = {"zone": zone_type, "owner": owner_key, "index": slot_index}
	GameEngine.state_changed.emit()


func _on_activate_effect_pressed() -> void:
	var sel := GameEngine.selected_card_ref
	if sel.get("zone") == "FIELD" and sel.get("owner") == "PLAYER":
		GameEngine.activate_field_effect("PLAYER", int(sel.get("index", -1)))


func _on_switch_stance_pressed() -> void:
	var sel := GameEngine.selected_card_ref
	if sel.get("zone") == "FIELD" and sel.get("owner") == "PLAYER":
		GameEngine.switch_card_stance("PLAYER", int(sel.get("index", -1)))


func _on_log_added(msg: String) -> void:
	if _log_box != null:
		_log_box.append_text(msg + "\n")


func _show_toast(title: String, detail: String, accent: String) -> void:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var border := Color(0.99, 0.78, 0.25)
	if accent == "night":
		border = Color(0.56, 0.50, 1.0)
	elif accent == "warn":
		border = Color(0.98, 0.44, 0.44)
	elif accent == "info":
		border = Color(0.32, 0.80, 1.0)
	panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.08, 0.16, 0.94), border, 8))

	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 13)
	t.add_theme_color_override("font_color", border)
	var d := Label.new()
	d.text = detail
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_font_size_override("font_size", 11)
	v.add_child(t)
	v.add_child(d)
	panel.add_child(v)
	_toast_vbox.add_child(panel)

	var tw := create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(panel, "modulate:a", 0.0, 0.4)
	tw.tween_callback(panel.queue_free)


func _on_match_ended(p_winner: String, p_reason: String) -> void:
	_victory_overlay.visible = true
	_victory_title.text = "🏆 VICTORY!" if p_winner == "PLAYER" else "💀 DEFEAT"
	_victory_title.add_theme_color_override("font_color", Color(0.35, 0.95, 0.60) if p_winner == "PLAYER" else Color(1.0, 0.45, 0.52))
	_victory_reason.text = p_reason
