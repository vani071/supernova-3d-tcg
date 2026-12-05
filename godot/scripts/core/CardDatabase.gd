extends Node
## Autoload singleton: CardDatabase
## Loads the 38-card GDD v1.1 catalog, starter decks, and PBR/GLB asset manifest.

const CARDS_JSON_PATH := "res://data/cards.json"
const MANIFEST_JSON_PATH := "res://assets/models/manifest.json"

var catalog: Dictionary = {}
var starter_decks: Dictionary = {}
var asset_manifest: Dictionary = {"models": {}, "pbr": {}}

var _instance_counter: int = 1
var _texture_cache: Dictionary = {}
var _model_scene_cache: Dictionary = {}


func _ready() -> void:
	_load_cards_json()
	_load_asset_manifest()


func _load_cards_json() -> void:
	if not FileAccess.file_exists(CARDS_JSON_PATH):
		push_error("CardDatabase: Missing %s" % CARDS_JSON_PATH)
		return
	var file := FileAccess.open(CARDS_JSON_PATH, FileAccess.READ)
	if file == null:
		push_error("CardDatabase: Cannot open %s" % CARDS_JSON_PATH)
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("CardDatabase: Invalid JSON in %s" % CARDS_JSON_PATH)
		return
	catalog = parsed.get("catalog", {})
	starter_decks = parsed.get("starterDecks", {})


func _load_asset_manifest() -> void:
	if not FileAccess.file_exists(MANIFEST_JSON_PATH):
		return
	var file := FileAccess.open(MANIFEST_JSON_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		asset_manifest = {
			"models": parsed.get("models", {}),
			"pbr": parsed.get("pbr", {}),
		}


func get_card_proto(card_id: String) -> Dictionary:
	return catalog.get(card_id, {})


func get_partner_ids() -> Array:
	return ["SN-31", "SN-32", "SN-33"]


func create_card_instance(card_id: String, owner_key: String) -> Dictionary:
	var proto: Dictionary = catalog.get(card_id, {})
	if proto.is_empty():
		push_error("CardDatabase: Unknown card ID %s" % card_id)
		return {}
	var uid := "c_%d" % _instance_counter
	_instance_counter += 1
	return {
		"uid": uid,
		"id": str(proto.get("id", card_id)),
		"name": str(proto.get("name", card_id)),
		"level": int(proto.get("level", 0)),
		"type": str(proto.get("type", "Attack")),
		"baseAtk": int(proto.get("atk", 0)),
		"baseDef": int(proto.get("def", 0)),
		"artPath": str(proto.get("artPath", "")),
		"dayText": str(proto.get("dayText", "")),
		"nightText": str(proto.get("nightText", "")),
		"handText": str(proto.get("handText", "")),
		"hasHandTrigger": bool(proto.get("hasHandTrigger", false)),
		"hasDayActive": bool(proto.get("hasDayActive", false)),
		"hasNightActive": bool(proto.get("hasNightActive", false)),
		"mythicCreature": str(proto.get("mythicCreature", "")),
		"auraStyle": str(proto.get("auraStyle", "")),
		"isPartner": false,
		"owner": owner_key,
		"position": "VERTICAL",
		"turnSummoned": -1,
		"switchedPosThisTurn": false,
		"attackedThisTurn": false,
		"usedDayEffectThisTurn": false,
		"usedNightEffectThisTurn": false,
		"usedOnceProtection": false,
		"tempAtkMod": 0,
		"tempDefMod": 0,
		"permDefMod": 0,
		"overrideCycle": "",
		"bypassCooldownThisTurn": false,
		"doublePartnerSacrifice": false,
		"effectsNegatedUntilTurn": -1,
	}


func get_texture(res_path: String) -> Texture2D:
	if res_path.is_empty():
		return null
	if _texture_cache.has(res_path):
		return _texture_cache[res_path]
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		var loaded = load(res_path)
		if loaded is Texture2D:
			tex = loaded
	_texture_cache[res_path] = tex
	return tex


func get_pbr_paths(card_id: String) -> Dictionary:
	var pbr_dict: Dictionary = asset_manifest.get("pbr", {})
	return pbr_dict.get(card_id, {})


func get_model_info(card_id: String) -> Dictionary:
	var models_dict: Dictionary = asset_manifest.get("models", {})
	return models_dict.get(card_id, {})


func get_model_scene(card_id: String) -> PackedScene:
	if _model_scene_cache.has(card_id):
		return _model_scene_cache[card_id]
	var info := get_model_info(card_id)
	var model_path := str(info.get("modelPath", ""))
	if model_path.is_empty():
		var fallback := "res://assets/models/%s.glb" % card_id
		if ResourceLoader.exists(fallback):
			model_path = fallback
	var scene: PackedScene = null
	if not model_path.is_empty() and ResourceLoader.exists(model_path):
		var loaded = load(model_path)
		if loaded is PackedScene:
			scene = loaded
	_model_scene_cache[card_id] = scene
	return scene
