extends Node3D
class_name Card3D
## 3D Battlefield & Partner Zone Card Visual with PBR Maps, Stance Pads, Color-Coded Stats, & Auto .glb Miniature Loader.

signal card_clicked(card_data: Dictionary, zone_type: String, owner_key: String, slot_index: int)

var card_data: Dictionary = {}
var zone_type: String = "FIELD"
var owner_key: String = "PLAYER"
var slot_index: int = 0

var _floating_model: Node3D = null
var _floating_base_y: float = 0.55
var _aura_root: Node3D = null
var _effect_badge: Label3D = null
var _hover_phase: float = 0.0
var _card_root: Node3D = null
var _stance_pad: MeshInstance3D = null


func setup(p_card: Dictionary, p_zone: String, p_owner: String, p_slot: int, is_selected: bool, is_sacrifice_target: bool, is_sacrifice_chosen: bool) -> void:
	card_data = p_card
	zone_type = p_zone
	owner_key = p_owner
	slot_index = p_slot
	_hover_phase = float(p_slot) * 0.85 + (0.0 if p_owner == "PLAYER" else 1.7)

	_build_visuals(is_selected, is_sacrifice_target, is_sacrifice_chosen)


func _build_visuals(is_selected: bool, is_sacrifice_target: bool, is_sacrifice_chosen: bool) -> void:
	var is_horizontal: bool = str(card_data.get("position", "VERTICAL")) == "HORIZONTAL"
	var stats: Dictionary = GameEngine.get_effective_stats(card_data)
	var eff_atk: int = int(stats["atk"])
	var eff_def: int = int(stats["def"])
	var base_atk: int = int(card_data.get("baseAtk", 0))
	var base_def: int = int(card_data.get("baseDef", 0))

	# 1. Glowing Stance Base Pad
	_stance_pad = MeshInstance3D.new()
	var pad_mesh := BoxMesh.new()
	pad_mesh.size = Vector3(1.88, 0.05, 2.52) if not is_horizontal else Vector3(2.52, 0.05, 1.88)
	_stance_pad.mesh = pad_mesh
	_stance_pad.position = Vector3(0.0, 0.03, 0.0)

	var pad_mat := StandardMaterial3D.new()
	pad_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if is_sacrifice_chosen:
		pad_mat.albedo_color = Color(0.98, 0.80, 0.15, 0.72)
		pad_mat.emission_enabled = true
		pad_mat.emission = Color(1.0, 0.85, 0.25)
		pad_mat.emission_energy_multiplier = 2.0
	elif is_sacrifice_target:
		pad_mat.albedo_color = Color(0.96, 0.62, 0.12, 0.55)
		pad_mat.emission_enabled = true
		pad_mat.emission = Color(0.96, 0.62, 0.12)
		pad_mat.emission_energy_multiplier = 1.4
	elif is_selected:
		pad_mat.albedo_color = Color(0.95, 0.90, 0.45, 0.62)
		pad_mat.emission_enabled = true
		pad_mat.emission = Color(1.0, 0.92, 0.50)
		pad_mat.emission_energy_multiplier = 1.6
	elif is_horizontal:
		pad_mat.albedo_color = Color(0.15, 0.62, 0.98, 0.42)
		pad_mat.emission_enabled = true
		pad_mat.emission = Color(0.22, 0.74, 0.98)
		pad_mat.emission_energy_multiplier = 1.15
	else:
		pad_mat.albedo_color = Color(0.96, 0.34, 0.20, 0.42)
		pad_mat.emission_enabled = true
		pad_mat.emission = Color(0.98, 0.45, 0.18)
		pad_mat.emission_energy_multiplier = 1.15
	_stance_pad.material_override = pad_mat
	add_child(_stance_pad)

	# 2. Card Mesh Root (rotates 90 deg when in Horizontal Defense stance)
	_card_root = Node3D.new()
	_card_root.position = Vector3(0.0, 0.12, 0.0)
	if is_horizontal:
		_card_root.rotation_degrees.y = 90.0
	add_child(_card_root)

	# Card Slab Backing (metallic celestial border)
	var body_mesh_inst := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(1.62, 0.06, 2.24)
	body_mesh_inst.mesh = body_mesh
	var body_mat := StandardMaterial3D.new()
	var ctype := str(card_data.get("type", "Attack"))
	if bool(card_data.get("isPartner", false)):
		body_mat.albedo_color = Color(0.88, 0.68, 0.22)
		body_mat.metallic = 0.65
		body_mat.roughness = 0.25
	elif ctype == "Attack":
		body_mat.albedo_color = Color(0.55, 0.16, 0.14)
		body_mat.metallic = 0.35
		body_mat.roughness = 0.4
	elif ctype == "Defense":
		body_mat.albedo_color = Color(0.12, 0.32, 0.56)
		body_mat.metallic = 0.35
		body_mat.roughness = 0.4
	else:
		body_mat.albedo_color = Color(0.42, 0.18, 0.56)
		body_mat.metallic = 0.35
		body_mat.roughness = 0.4
	body_mesh_inst.material_override = body_mat
	_card_root.add_child(body_mesh_inst)

	# Card Art Top Quad (with automatic PBR Normal + Roughness maps from manifest.json!)
	var art_quad := MeshInstance3D.new()
	var q_mesh := QuadMesh.new()
	q_mesh.size = Vector2(1.48, 2.08)
	art_quad.mesh = q_mesh
	art_quad.rotation_degrees.x = -90.0
	art_quad.position = Vector3(0.0, 0.035, 0.0)

	var art_mat := StandardMaterial3D.new()
	var art_tex := CardDatabase.get_texture(str(card_data.get("artPath", "")))
	if art_tex != null:
		art_mat.albedo_texture = art_tex
	else:
		art_mat.albedo_color = Color(0.18, 0.22, 0.36)
	art_mat.roughness = 0.42
	art_mat.metallic = 0.15

	# Apply CPU-generated PBR Normal/Roughness maps if present in assets/pbr/
	var pbr_info := CardDatabase.get_pbr_paths(str(card_data.get("id", "")))
	if not pbr_info.is_empty():
		var norm_tex := CardDatabase.get_texture(str(pbr_info.get("normalMap", "")))
		if norm_tex != null:
			art_mat.normal_enabled = true
			art_mat.normal_texture = norm_tex
			art_mat.normal_scale = 0.65
		var rough_tex := CardDatabase.get_texture(str(pbr_info.get("roughnessMap", "")))
		if rough_tex != null:
			art_mat.roughness_texture = rough_tex
			art_mat.metallic = 0.32 if bool(card_data.get("isPartner", false)) else 0.18
	art_quad.material_override = art_mat
	_card_root.add_child(art_quad)

	# 3. Stance Banner & Stat Labels (Billboarded cleanly toward camera)
	var stance_lbl := Label3D.new()
	stance_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	stance_lbl.no_depth_test = true
	stance_lbl.font_size = 24
	stance_lbl.outline_size = 8
	stance_lbl.outline_modulate = Color(0.04, 0.05, 0.10, 0.95)
	if zone_type == "PARTNER":
		stance_lbl.text = "★ PARTNER ZONE"
		stance_lbl.modulate = Color(0.99, 0.85, 0.30)
	elif is_horizontal:
		stance_lbl.text = "🛡 DEFENSE ACTIVE"
		stance_lbl.modulate = Color(0.42, 0.85, 1.0)
	else:
		stance_lbl.text = "⚔ ATTACK ACTIVE"
		stance_lbl.modulate = Color(1.0, 0.58, 0.36)
	stance_lbl.position = Vector3(0.0, 0.62, -0.78)
	add_child(stance_lbl)

	# ATK & DEF Labels with Buff (Green) / Debuff (Rose-Red) color coding
	var atk_delta := eff_atk - base_atk
	var def_delta := eff_def - base_def

	var atk_lbl := Label3D.new()
	atk_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	atk_lbl.no_depth_test = true
	atk_lbl.font_size = 26
	atk_lbl.outline_size = 8
	atk_lbl.outline_modulate = Color(0.03, 0.04, 0.08, 0.95)
	atk_lbl.text = "⚔ %d%s" % [eff_atk, " ▲" if atk_delta > 0 else (" ▼" if atk_delta < 0 else "")]
	atk_lbl.modulate = Color(0.29, 0.87, 0.50) if atk_delta > 0 else (Color(0.98, 0.44, 0.52) if atk_delta < 0 else Color(1.0, 0.96, 0.88))
	atk_lbl.position = Vector3(-0.46, 0.38, 0.92)
	add_child(atk_lbl)

	var def_lbl := Label3D.new()
	def_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	def_lbl.no_depth_test = true
	def_lbl.font_size = 26
	def_lbl.outline_size = 8
	def_lbl.outline_modulate = Color(0.03, 0.04, 0.08, 0.95)
	def_lbl.text = "🛡 %d%s" % [eff_def, " ▲" if def_delta > 0 else (" ▼" if def_delta < 0 else "")]
	def_lbl.modulate = Color(0.29, 0.87, 0.50) if def_delta > 0 else (Color(0.98, 0.44, 0.52) if def_delta < 0 else Color(0.86, 0.92, 1.0))
	def_lbl.position = Vector3(0.46, 0.38, 0.92)
	add_child(def_lbl)

	# Active Effect Ready Badge
	if zone_type == "FIELD" and GameEngine.has_ready_field_effect(card_data):
		_effect_badge = Label3D.new()
		_effect_badge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_effect_badge.no_depth_test = true
		_effect_badge.font_size = 22
		_effect_badge.outline_size = 8
		_effect_badge.outline_modulate = Color(0.05, 0.03, 0.10, 0.95)
		_effect_badge.text = "⚡ EFFECT READY"
		_effect_badge.modulate = Color(0.99, 0.88, 0.28)
		_effect_badge.position = Vector3(0.0, 0.95, 0.0)
		add_child(_effect_badge)

	# 4. Auto-Load Custom .glb 3D Miniature (from Gemini + Hunyuan3D-2/TRELLIS pipeline) OR Mythic Aura
	var glb_scene := CardDatabase.get_model_scene(str(card_data.get("id", "")))
	if glb_scene != null:
		_attach_glb_miniature(glb_scene)
	elif not str(card_data.get("auraStyle", "")).is_empty():
		_build_mythic_aura(str(card_data.get("auraStyle", "")))

	# 5. Clickable Area3D
	var area := Area3D.new()
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.9, 0.45, 2.5) if not is_horizontal else Vector3(2.5, 0.45, 1.9)
	col.shape = shape
	col.position = Vector3(0.0, 0.2, 0.0)
	area.add_child(col)
	area.input_event.connect(_on_area_input_event)
	add_child(area)


func _attach_glb_miniature(glb_scene: PackedScene) -> void:
	var inst := glb_scene.instantiate()
	if not (inst is Node3D):
		return
	var model_root := Node3D.new()
	model_root.add_child(inst)

	# Compute rough bounding size to normalize scale cleanly
	var aabb := _compute_hierarchy_aabb(inst)
	var max_dim := maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z))
	if max_dim < 0.001:
		max_dim = 1.0
	var info := CardDatabase.get_model_info(str(card_data.get("id", "")))
	var target_scale := float(info.get("target_scale", 1.35)) * (0.85 if zone_type == "PARTNER" else 1.0)
	var factor := target_scale / max_dim
	inst.scale = Vector3.ONE * factor
	inst.position = -aabb.get_center() * factor
	inst.position.y += (aabb.size.y * 0.5) * factor

	_floating_base_y = float(info.get("hover_height", 0.45))
	model_root.position = Vector3(0.0, _floating_base_y, 0.0)
	add_child(model_root)
	_floating_model = model_root


func _compute_hierarchy_aabb(node: Node) -> AABB:
	var result := AABB()
	var first := true
	for child in node.get_children():
		if child is VisualInstance3D:
			var b: AABB = child.get_aabb()
			if first:
				result = b
				first = false
			else:
				result = result.merge(b)
		var sub := _compute_hierarchy_aabb(child)
		if sub.size.length() > 0.0001:
			if first:
				result = sub
				first = false
			else:
				result = result.merge(sub)
	return result


func _build_mythic_aura(style: String) -> void:
	_aura_root = Node3D.new()
	_aura_root.position = Vector3(0.0, 0.35, 0.0)
	add_child(_aura_root)

	var ring_color := Color(1.0, 0.52, 0.16)
	if style == "leviathan":
		ring_color = Color(0.22, 0.78, 1.0)
	elif style == "kitsune":
		ring_color = Color(0.82, 0.42, 1.0)

	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = ring_color
	ring_mat.emission_enabled = true
	ring_mat.emission = ring_color
	ring_mat.emission_energy_multiplier = 2.0
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color.a = 0.78

	for i in range(2):
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.78 + float(i) * 0.18
		torus.outer_radius = 0.84 + float(i) * 0.18
		torus.rings = 24
		torus.ring_segments = 10
		ring.mesh = torus
		ring.material_override = ring_mat
		ring.rotation_degrees = Vector3(22.0 if i == 0 else -28.0, float(i) * 45.0, 18.0 if i == 0 else -15.0)
		_aura_root.add_child(ring)

	# Orbiting celestial orbs
	var orb_mesh := SphereMesh.new()
	orb_mesh.radius = 0.075
	orb_mesh.height = 0.15
	var orb_count := 6 if style == "kitsune" else 4
	for i in range(orb_count):
		var angle := (TAU / float(orb_count)) * float(i)
		var orb := MeshInstance3D.new()
		orb.mesh = orb_mesh
		orb.material_override = ring_mat
		orb.position = Vector3(cos(angle) * 0.95, 0.25 + sin(angle * 2.0) * 0.15, sin(angle) * 0.95)
		_aura_root.add_child(orb)


func _process(delta: float) -> void:
	_hover_phase += delta
	if _floating_model != null:
		_floating_model.rotation.y += delta * 0.75
		_floating_model.position.y = _floating_base_y + sin(_hover_phase * 2.1) * 0.09
	if _aura_root != null:
		_aura_root.rotation.y += delta * 0.95
		_aura_root.position.y = 0.36 + sin(_hover_phase * 2.4) * 0.06
	if _effect_badge != null:
		_effect_badge.position.y = 0.96 + sin(_hover_phase * 4.0) * 0.05


func _on_area_input_event(_camera: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		card_clicked.emit(card_data, zone_type, owner_key, slot_index)
