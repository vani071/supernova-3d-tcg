extends Node3D
class_name CosmicArena3D
## 3D Deep-Space Cosmic Battlefield, Dynamic Day/Night Celestial Lighting, Unified 5-Slot Arena, & VFX.

signal card_3d_clicked(card_data: Dictionary, zone_type: String, owner_key: String, slot_index: int)

const SLOT_X: Array = [-4.4, -2.2, 0.0, 2.2, 4.4]
const PLAYER_Z: float = 2.45
const AI_Z: float = -2.45
const PARTNER_X_PLAYER: float = 6.65
const PARTNER_X_AI: float = -6.65

var _camera: Camera3D
var _sun_light: DirectionalLight3D
var _core_light: OmniLight3D
var _world_env: WorldEnvironment
var _arena_ring_mat: StandardMaterial3D

var _cards_root: Node3D
var _vfx_root: Node3D
var _cosmic_root: Node3D
var _supernova_rings: Array = []
var _ice_moon_pivot: Node3D
var _floating_crystals: Array = []
var _comets: Array = []

var _camera_preset_idx: int = 0
var _camera_presets: Array = [
	{"pos": Vector3(0.0, 11.4, 11.2), "look": Vector3(0.0, 0.0, -0.35), "label": "Commander View"},
	{"pos": Vector3(0.0, 15.6, 4.4),  "look": Vector3(0.0, 0.0, -0.20), "label": "Tactical Top-Down"},
	{"pos": Vector3(-6.2, 9.2, 10.6), "look": Vector3(0.0, 0.0, -0.30), "label": "Cinematic Angle"},
]

var _current_cycle: String = ""
var _card_nodes: Dictionary = {} # key: "OWNER_SLOT" -> Card3D
var _time_elapsed: float = 0.0


func _ready() -> void:
	_setup_environment_and_lights()
	_setup_camera()
	_build_cosmic_background()
	_build_arena_board()

	_cards_root = Node3D.new()
	add_child(_cards_root)
	_vfx_root = Node3D.new()
	add_child(_vfx_root)

	GameEngine.state_changed.connect(rebuild_board)
	GameEngine.summon_vfx.connect(play_summon_vfx)
	GameEngine.attack_vfx.connect(play_attack_vfx)
	GameEngine.effect_vfx.connect(play_effect_vfx)

	update_celestial_cycle("DAY")


func _setup_environment_and_lights() -> void:
	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.015, 0.018, 0.065)
	sky_mat.sky_horizon_color = Color(0.055, 0.04, 0.14)
	sky_mat.ground_bottom_color = Color(0.01, 0.01, 0.03)
	sky_mat.ground_horizon_color = Color(0.04, 0.03, 0.10)
	sky_mat.sun_angle_max = 8.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.28, 0.30, 0.45)
	env.ambient_light_energy = 0.85
	_world_env.environment = env
	add_child(_world_env)

	_sun_light = DirectionalLight3D.new()
	_sun_light.rotation_degrees = Vector3(-52.0, 28.0, 0.0)
	_sun_light.light_energy = 1.45
	_sun_light.shadow_enabled = false # Fast on integrated GPUs
	add_child(_sun_light)

	_core_light = OmniLight3D.new()
	_core_light.position = Vector3(0.0, 4.5, -14.0)
	_core_light.omni_range = 36.0
	_core_light.light_energy = 2.4
	add_child(_core_light)


func _setup_camera() -> void:
	_camera = Camera3D.new()
	_camera.fov = 44.0
	_camera.near = 0.1
	_camera.far = 220.0
	add_child(_camera)
	_apply_camera_preset(0, false)


func cycle_camera_preset() -> String:
	_camera_preset_idx = (_camera_preset_idx + 1) % _camera_presets.size()
	_apply_camera_preset(_camera_preset_idx, true)
	return str(_camera_presets[_camera_preset_idx]["label"])


func get_camera_preset_label() -> String:
	return str(_camera_presets[_camera_preset_idx]["label"])


func _apply_camera_preset(idx: int, animate: bool) -> void:
	var preset: Dictionary = _camera_presets[idx]
	var target_pos: Vector3 = preset["pos"]
	var target_look: Vector3 = preset["look"]
	if not animate:
		_camera.position = target_pos
		_camera.look_at(target_look, Vector3.UP)
		return
	var target_xf := Transform3D().looking_at(target_look - target_pos, Vector3.UP)
	target_xf.origin = target_pos
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_camera, "global_transform", target_xf, 0.55)


func _build_cosmic_background() -> void:
	_cosmic_root = Node3D.new()
	add_child(_cosmic_root)

	# 1. Single-draw-call Starfield (MultiMeshInstance3D — 900 twinkling cosmic stars)
	var mm_inst := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var star_mesh := SphereMesh.new()
	star_mesh.radius = 0.11
	star_mesh.height = 0.22
	star_mesh.radial_segments = 6
	star_mesh.rings = 4
	mm.mesh = star_mesh
	mm.instance_count = 900

	var palette := [
		Color(0.95, 0.97, 1.0),
		Color(0.68, 0.84, 1.0),
		Color(1.0, 0.86, 0.62),
		Color(0.86, 0.70, 1.0),
	]
	for i in range(900):
		var theta := randf() * TAU
		var phi := acos(randf_range(-0.65, 0.95))
		var dist := randf_range(34.0, 92.0)
		var pos := Vector3(
			dist * sin(phi) * cos(theta),
			dist * cos(phi) * 0.72 + 4.0,
			dist * sin(phi) * sin(theta) - 8.0
		)
		var sc := randf_range(0.45, 1.85)
		var xf := Transform3D(Basis().scaled(Vector3.ONE * sc), pos)
		mm.set_instance_transform(i, xf)
		mm.set_instance_color(i, palette[i % palette.size()])

	var star_mat := StandardMaterial3D.new()
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_mat.vertex_color_use_as_albedo = true
	mm_inst.multimesh = mm
	mm_inst.material_override = star_mat
	_cosmic_root.add_child(mm_inst)

	# 2. Glowing Supernova Core + Triple Astrolabe Rings behind AI Arena
	var nova_pos := Vector3(0.0, 7.5, -24.0)
	var nova_core := MeshInstance3D.new()
	var core_sphere := SphereMesh.new()
	core_sphere.radius = 2.6
	core_sphere.height = 5.2
	nova_core.mesh = core_sphere
	nova_core.position = nova_pos
	var core_mat := StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.albedo_color = Color(1.0, 0.92, 0.65)
	nova_core.material_override = core_mat
	_cosmic_root.add_child(nova_core)

	var ring_colors := [Color(0.99, 0.68, 0.22, 0.8), Color(0.35, 0.78, 1.0, 0.72), Color(0.82, 0.42, 0.98, 0.68)]
	for i in range(3):
		var r_inst := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 3.8 + float(i) * 1.45
		torus.outer_radius = 3.98 + float(i) * 1.45
		torus.rings = 48
		torus.ring_segments = 10
		r_inst.mesh = torus
		r_inst.position = nova_pos
		r_inst.rotation_degrees = Vector3(28.0 + float(i) * 24.0, float(i) * 35.0, -18.0 + float(i) * 22.0)
		var r_mat := StandardMaterial3D.new()
		r_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		r_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		r_mat.albedo_color = ring_colors[i]
		r_inst.material_override = r_mat
		_cosmic_root.add_child(r_inst)
		_supernova_rings.append(r_inst)

	# 3. Ringed Gas Giant (left cosmic horizon)
	var giant := MeshInstance3D.new()
	var g_mesh := SphereMesh.new()
	g_mesh.radius = 4.2
	g_mesh.height = 8.4
	giant.mesh = g_mesh
	giant.position = Vector3(-22.0, 8.2, -26.0)
	var g_mat := StandardMaterial3D.new()
	g_mat.albedo_color = Color(0.42, 0.25, 0.62)
	g_mat.roughness = 0.75
	giant.material_override = g_mat
	_cosmic_root.add_child(giant)

	var g_ring := MeshInstance3D.new()
	var g_torus := TorusMesh.new()
	g_torus.inner_radius = 5.4
	g_torus.outer_radius = 7.4
	g_ring.mesh = g_torus
	g_ring.scale = Vector3(1.0, 0.08, 1.0)
	g_ring.rotation_degrees = Vector3(18.0, 0.0, -24.0)
	var gr_mat := StandardMaterial3D.new()
	gr_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gr_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gr_mat.albedo_color = Color(0.86, 0.72, 0.98, 0.45)
	g_ring.material_override = gr_mat
	giant.add_child(g_ring)

	# 4. Ice Planet + Orbiting Moon (right cosmic horizon)
	var ice := MeshInstance3D.new()
	var i_mesh := SphereMesh.new()
	i_mesh.radius = 2.6
	i_mesh.height = 5.2
	ice.mesh = i_mesh
	ice.position = Vector3(21.0, 6.4, -22.0)
	var i_mat := StandardMaterial3D.new()
	i_mat.albedo_color = Color(0.24, 0.66, 0.92)
	i_mat.roughness = 0.35
	ice.material_override = i_mat
	_cosmic_root.add_child(ice)

	_ice_moon_pivot = Node3D.new()
	ice.add_child(_ice_moon_pivot)
	var moon := MeshInstance3D.new()
	var m_mesh := SphereMesh.new()
	m_mesh.radius = 0.62
	m_mesh.height = 1.24
	moon.mesh = m_mesh
	moon.position = Vector3(4.2, 0.6, 0.0)
	var m_mat := StandardMaterial3D.new()
	m_mat.albedo_color = Color(0.82, 0.88, 0.98)
	moon.material_override = m_mat
	_ice_moon_pivot.add_child(moon)

	# 5. Floating Space Crystals flanking the arena
	var cry_mesh := PrismMesh.new()
	cry_mesh.size = Vector3(0.65, 1.45, 0.65)
	var cry_mat := StandardMaterial3D.new()
	cry_mat.albedo_color = Color(0.32, 0.68, 0.98)
	cry_mat.emission_enabled = true
	cry_mat.emission = Color(0.24, 0.56, 0.96)
	cry_mat.emission_energy_multiplier = 0.9
	for i in range(10):
		var side := -1.0 if i % 2 == 0 else 1.0
		var cry := MeshInstance3D.new()
		cry.mesh = cry_mesh
		cry.material_override = cry_mat
		var base_y := randf_range(-1.4, 2.2)
		cry.position = Vector3(side * randf_range(9.5, 14.5), base_y, randf_range(-8.0, 6.0))
		cry.rotation_degrees = Vector3(randf_range(-25, 25), randf_range(0, 360), randf_range(-25, 25))
		_cosmic_root.add_child(cry)
		_floating_crystals.append({"node": cry, "base_y": base_y, "phase": float(i) * 0.9})

	# 6. Animated Shooting Comets
	var comet_mat := StandardMaterial3D.new()
	comet_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	comet_mat.albedo_color = Color(0.85, 0.95, 1.0)
	for i in range(3):
		var c_inst := MeshInstance3D.new()
		var c_mesh := CylinderMesh.new()
		c_mesh.top_radius = 0.02
		c_mesh.bottom_radius = 0.14
		c_mesh.height = 2.6
		c_inst.mesh = c_mesh
		c_inst.rotation_degrees = Vector3(0.0, 0.0, 72.0)
		c_inst.material_override = comet_mat
		c_inst.position = Vector3(-32.0 + float(i) * 18.0, 12.0 + float(i) * 2.5, -28.0 - float(i) * 4.0)
		_cosmic_root.add_child(c_inst)
		_comets.append({"node": c_inst, "speed": 10.5 + float(i) * 3.0})


func _build_arena_board() -> void:
	# Main Obsidian Arena Table
	var board := MeshInstance3D.new()
	var b_mesh := BoxMesh.new()
	b_mesh.size = Vector3(16.2, 0.32, 9.2)
	board.mesh = b_mesh
	board.position = Vector3(0.0, -0.18, 0.0)
	var b_mat := StandardMaterial3D.new()
	b_mat.albedo_color = Color(0.055, 0.07, 0.13)
	b_mat.metallic = 0.35
	b_mat.roughness = 0.45
	board.material_override = b_mat
	add_child(board)

	# Glowing Celestial Under-Ring around the Arena
	var under_ring := MeshInstance3D.new()
	var u_torus := TorusMesh.new()
	u_torus.inner_radius = 8.8
	u_torus.outer_radius = 9.05
	u_torus.rings = 64
	under_ring.mesh = u_torus
	under_ring.position = Vector3(0.0, -0.25, 0.0)
	_arena_ring_mat = StandardMaterial3D.new()
	_arena_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_arena_ring_mat.albedo_color = Color(0.98, 0.72, 0.22)
	under_ring.material_override = _arena_ring_mat
	add_child(under_ring)

	# Center Divider Line
	var div := MeshInstance3D.new()
	var d_mesh := BoxMesh.new()
	d_mesh.size = Vector3(11.6, 0.03, 0.08)
	div.mesh = d_mesh
	div.position = Vector3(0.0, 0.0, 0.0)
	div.material_override = _arena_ring_mat
	add_child(div)

	# 5 Unified Player Slots & 5 AI Slots
	var slot_mesh := BoxMesh.new()
	slot_mesh.size = Vector3(1.82, 0.03, 2.44)
	var plr_slot_mat := StandardMaterial3D.new()
	plr_slot_mat.albedo_color = Color(0.12, 0.18, 0.30)
	plr_slot_mat.metallic = 0.25
	var ai_slot_mat := StandardMaterial3D.new()
	ai_slot_mat.albedo_color = Color(0.22, 0.11, 0.20)
	ai_slot_mat.metallic = 0.25

	for x in SLOT_X:
		var ps := MeshInstance3D.new()
		ps.mesh = slot_mesh
		ps.position = Vector3(float(x), 0.0, PLAYER_Z)
		ps.material_override = plr_slot_mat
		add_child(ps)

		var ais := MeshInstance3D.new()
		ais.mesh = slot_mesh
		ais.position = Vector3(float(x), 0.0, AI_Z)
		ais.material_override = ai_slot_mat
		add_child(ais)

	# Partner Zone Pedestals
	var pz_mat := StandardMaterial3D.new()
	pz_mat.albedo_color = Color(0.30, 0.23, 0.08)
	pz_mat.emission_enabled = true
	pz_mat.emission = Color(0.85, 0.62, 0.16)
	pz_mat.emission_energy_multiplier = 0.45
	for p_pos in [Vector3(PARTNER_X_PLAYER, 0.0, PLAYER_Z), Vector3(PARTNER_X_AI, 0.0, AI_Z)]:
		var pz := MeshInstance3D.new()
		pz.mesh = slot_mesh
		pz.position = p_pos
		pz.material_override = pz_mat
		add_child(pz)


func update_celestial_cycle(cycle: String) -> void:
	if cycle == _current_cycle:
		return
	_current_cycle = cycle
	var is_day := (cycle == "DAY")
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	if is_day:
		tw.tween_property(_sun_light, "light_color", Color(1.0, 0.92, 0.72), 0.7)
		tw.tween_property(_sun_light, "light_energy", 1.55, 0.7)
		tw.tween_property(_core_light, "light_color", Color(1.0, 0.72, 0.28), 0.7)
		tw.tween_property(_arena_ring_mat, "albedo_color", Color(0.98, 0.74, 0.24), 0.7)
		tw.tween_property(_world_env.environment, "ambient_light_color", Color(0.36, 0.33, 0.42), 0.7)
	else:
		tw.tween_property(_sun_light, "light_color", Color(0.55, 0.68, 1.0), 0.7)
		tw.tween_property(_sun_light, "light_energy", 1.05, 0.7)
		tw.tween_property(_core_light, "light_color", Color(0.45, 0.35, 1.0), 0.7)
		tw.tween_property(_arena_ring_mat, "albedo_color", Color(0.46, 0.40, 1.0), 0.7)
		tw.tween_property(_world_env.environment, "ambient_light_color", Color(0.18, 0.22, 0.42), 0.7)


func rebuild_board() -> void:
	update_celestial_cycle(GameEngine.get_global_cycle())
	for child in _cards_root.get_children():
		child.queue_free()
	_card_nodes.clear()

	var sel := GameEngine.selected_card_ref
	var pend := GameEngine.pending_summon
	var eligible_sac: Array = pend.get("eligible", []) if not pend.is_empty() else []
	var chosen_sac: Array = pend.get("chosen", []) if not pend.is_empty() else []

	for owner_key in ["PLAYER", "AI"]:
		var p: Dictionary = GameEngine.players[owner_key]
		var z_pos := PLAYER_Z if owner_key == "PLAYER" else AI_Z

		for idx in range(5):
			var c = p["field"][idx]
			if c == null:
				continue
			var is_sel: bool = sel.get("zone") == "FIELD" and sel.get("owner") == owner_key and int(sel.get("index", -1)) == idx
			var is_sac_t: bool = owner_key == "PLAYER" and eligible_sac.has(idx)
			var is_sac_c: bool = owner_key == "PLAYER" and chosen_sac.has(idx)
			var card3d := Card3D.new()
			card3d.position = Vector3(float(SLOT_X[idx]), 0.0, z_pos)
			card3d.setup(c, "FIELD", owner_key, idx, is_sel, is_sac_t, is_sac_c)
			card3d.card_clicked.connect(_on_card_clicked)
			_cards_root.add_child(card3d)
			_card_nodes["%s_%d" % [owner_key, idx]] = card3d

		# Partner Zone card if waiting in zone
		if bool(p.get("partnerInZone", false)) and not p.get("partner", {}).is_empty():
			var is_psel: bool = sel.get("zone") == "PARTNER" and sel.get("owner") == owner_key
			var p3d := Card3D.new()
			p3d.position = Vector3(PARTNER_X_PLAYER if owner_key == "PLAYER" else PARTNER_X_AI, 0.0, z_pos)
			p3d.setup(p["partner"], "PARTNER", owner_key, -1, is_psel, false, false)
			p3d.card_clicked.connect(_on_card_clicked)
			_cards_root.add_child(p3d)


func _on_card_clicked(card_data: Dictionary, zone_type: String, owner_key: String, slot_index: int) -> void:
	card_3d_clicked.emit(card_data, zone_type, owner_key, slot_index)


func _slot_world_pos(owner_key: String, slot_idx: int) -> Vector3:
	var clamped := clampi(slot_idx, 0, 4)
	return Vector3(float(SLOT_X[clamped]), 0.25, PLAYER_Z if owner_key == "PLAYER" else AI_Z)


func play_summon_vfx(owner_key: String, slot_idx: int, card_type: String) -> void:
	var col := Color(0.99, 0.48, 0.20)
	if card_type == "Defense":
		col = Color(0.24, 0.78, 1.0)
	elif card_type == "Support":
		col = Color(0.80, 0.42, 1.0)
	_spawn_shockwave(_slot_world_pos(owner_key, slot_idx), col, 2.3)


func play_effect_vfx(owner_key: String, slot_idx: int, accent: String) -> void:
	var col := Color(1.0, 0.80, 0.26) if accent == "day" else Color(0.55, 0.46, 1.0)
	_spawn_shockwave(_slot_world_pos(owner_key, slot_idx), col, 2.8)


func play_attack_vfx(atk_owner: String, atk_slot: int, def_owner: String, def_slot: int) -> void:
	var start_pos := _slot_world_pos(atk_owner, atk_slot) + Vector3(0.0, 0.35, 0.0)
	var end_pos := _slot_world_pos(def_owner, def_slot) + Vector3(0.0, 0.35, 0.0)

	var bolt := MeshInstance3D.new()
	var s_mesh := SphereMesh.new()
	s_mesh.radius = 0.28
	s_mesh.height = 0.56
	bolt.mesh = s_mesh
	bolt.position = start_pos
	var b_mat := StandardMaterial3D.new()
	b_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b_mat.albedo_color = Color(1.0, 0.62, 0.22)
	bolt.material_override = b_mat
	_vfx_root.add_child(bolt)

	var tw := create_tween()
	tw.tween_property(bolt, "position", end_pos, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_spawn_shockwave(end_pos, Color(1.0, 0.36, 0.22), 2.5)
		bolt.queue_free()
	)


func _spawn_shockwave(pos: Vector3, col: Color, max_scale: float) -> void:
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 0.90
	ring.mesh = torus
	ring.position = pos
	ring.scale = Vector3(0.3, 0.3, 0.3)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = col
	ring.material_override = mat
	_vfx_root.add_child(ring)

	var tw := create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(max_scale, max_scale, max_scale), 0.55).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.55)
	tw.chain().tween_callback(ring.queue_free)


func _process(delta: float) -> void:
	_time_elapsed += delta
	for i in range(_supernova_rings.size()):
		var r: Node3D = _supernova_rings[i]
		r.rotation.y += delta * (0.28 + float(i) * 0.14) * (1.0 if i % 2 == 0 else -1.0)
		r.rotation.z += delta * 0.12
	if _ice_moon_pivot != null:
		_ice_moon_pivot.rotation.y += delta * 0.55
	for item in _floating_crystals:
		var n: Node3D = item["node"]
		n.rotation.y += delta * 0.45
		n.position.y = float(item["base_y"]) + sin(_time_elapsed * 1.4 + float(item["phase"])) * 0.32
	for c in _comets:
		var cn: Node3D = c["node"]
		cn.position.x += float(c["speed"]) * delta
		cn.position.y -= float(c["speed"]) * 0.28 * delta
		if cn.position.x > 36.0:
			cn.position.x = -36.0
			cn.position.y = randf_range(10.0, 18.0)
