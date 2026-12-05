extends Node
## Autoload singleton: GameEngine
## Complete Supernova GDD v1.1 Tactical TCG Rule Engine, Card Effects, Undo Snapshot, & AI Rival.

signal state_changed
signal log_added(message: String)
signal effect_toast(title: String, detail: String, accent: String)
signal summon_vfx(owner_key: String, slot_idx: int, card_type: String)
signal attack_vfx(atk_owner: String, atk_slot: int, def_owner: String, def_slot: int)
signal effect_vfx(owner_key: String, slot_idx: int, accent: String)
signal match_ended(winner: String, reason: String)

var turn: int = 1
var base_cycle: String = "DAY"
var override_cycle: String = ""
var active_player: String = "PLAYER"
var phase: String = "MAIN1"
var game_over: bool = false
var winner: String = ""
var win_reason: String = ""

var selected_deck_key: String = "A"
var selected_partner_id: String = "SN-31"
var chosen_start_cycle: String = "DAY"
var chosen_turn_order: String = "FIRST"

var players: Dictionary = {}
var battle_logs: Array = []

# Selection & pending interactive states (read by UI & 3D Board)
var selected_card_ref: Dictionary = {} # {"zone": "HAND"|"FIELD"|"PARTNER", "owner": String, "index": int}
var pending_summon: Dictionary = {}    # {"card": Dictionary, "from_zone": String, "hand_index": int, "position": String, "required": int, "eligible": Array, "chosen": Array}
var pending_attack_slot: int = -1

var _summon_undo_snapshot: Dictionary = {}
var _match_generation: int = 0


func _ready() -> void:
	randomize()
	_reset_player_containers()


func _reset_player_containers() -> void:
	players = {
		"PLAYER": _make_empty_player(),
		"AI": _make_empty_player(),
	}


func _make_empty_player() -> Dictionary:
	return {
		"lp": 7000,
		"deck": [],
		"hand": [],
		"field": [null, null, null, null, null],
		"underworld": [],
		"banished": [],
		"partner": {},
		"partnerInZone": true,
		"summonedTypesThisTurn": {"Attack": 0, "Defense": 0, "Support": 0},
	}


func get_opponent_key(player_key: String) -> String:
	return "AI" if player_key == "PLAYER" else "PLAYER"


func get_global_cycle() -> String:
	return override_cycle if not override_cycle.is_empty() else base_cycle


func get_cycle_step() -> int:
	return ((turn - 1) % 2) + 1


func get_card_effective_cycle(card: Dictionary) -> String:
	if card.is_empty():
		return get_global_cycle()
	var owner_key := str(card.get("owner", "PLAYER"))
	var p: Dictionary = players[owner_key]
	var opp: Dictionary = players[get_opponent_key(owner_key)]
	var global_c := get_global_cycle()

	# SN-30 Chronovore (Day): this card + 1 other ally have BOTH Day & Night active
	var has_friendly_chronovore_day := false
	for ally in p["field"]:
		if ally != null and ally["id"] == "SN-30" and int(ally["effectsNegatedUntilTurn"]) < turn:
			var c_state := str(ally["overrideCycle"]) if not str(ally["overrideCycle"]).is_empty() else global_c
			if c_state == "DAY":
				has_friendly_chronovore_day = true
				break
	if has_friendly_chronovore_day:
		var other_ally = null
		for ally in p["field"]:
			if ally != null and ally["id"] != "SN-30":
				other_ally = ally
				break
		if card["id"] == "SN-30" or (other_ally != null and card["uid"] == other_ally["uid"]):
			return "BOTH"

	var own_state := str(card.get("overrideCycle", ""))
	var c_state := own_state if not own_state.is_empty() else global_c
	if c_state == "NIGHT":
		for foe in opp["field"]:
			if foe != null and foe["id"] == "SN-30" and int(foe["effectsNegatedUntilTurn"]) < turn:
				var foe_c := str(foe["overrideCycle"]) if not str(foe["overrideCycle"]).is_empty() else global_c
				if foe_c == "NIGHT":
					return "NONE"
	return c_state


func is_day_active_for(card: Dictionary) -> bool:
	if card.is_empty() or int(card.get("effectsNegatedUntilTurn", -1)) >= turn:
		return false
	if card["id"] == "SN-07" and get_card_effective_cycle(card) == "NIGHT":
		return false
	var st := get_card_effective_cycle(card)
	return st == "DAY" or st == "BOTH"


func is_night_active_for(card: Dictionary) -> bool:
	if card.is_empty() or int(card.get("effectsNegatedUntilTurn", -1)) >= turn:
		return false
	var st := get_card_effective_cycle(card)
	return st == "NIGHT" or st == "BOTH"


func get_effective_stats(card: Dictionary, combat_target: Dictionary = {}) -> Dictionary:
	if card.is_empty():
		return {"atk": 0, "def": 0}
	var owner_key := str(card.get("owner", "PLAYER"))
	var owner_obj: Dictionary = players[owner_key]
	var opp_obj: Dictionary = players[get_opponent_key(owner_key)]

	var atk: int = int(card["baseAtk"]) + int(card["tempAtkMod"])
	var df: int = int(card["baseDef"]) + int(card["tempDefMod"]) + int(card["permDefMod"])

	# v1.1 Global Celestial Surges
	var global_c := get_global_cycle()
	if global_c == "DAY" and card["type"] == "Attack":
		atk += 200
	if global_c == "NIGHT" and card["type"] == "Defense":
		df += 200

	var day_on := is_day_active_for(card)
	var night_on := is_night_active_for(card)
	var cid := str(card["id"])

	if cid == "SN-02" and day_on and not combat_target.is_empty() and combat_target.get("position") == "HORIZONTAL":
		atk += 300
	if cid == "SN-03" and night_on:
		atk += 400
	if cid == "SN-04" and night_on:
		atk += mini(800, owner_obj["underworld"].size() * 200)
	if cid == "SN-07" and day_on and phase == "BATTLE" and active_player == owner_key:
		atk += 400
	if cid == "SN-09" and night_on:
		atk += 400
	if cid == "SN-11" and day_on:
		df += 300
	if cid == "SN-12" and night_on:
		df += 500
	if cid == "SN-17" and day_on:
		var open_slots := 0
		for s in owner_obj["field"]:
			if s == null:
				open_slots += 1
		df += open_slots * 200
	if cid == "SN-19" and night_on:
		df += 500
	if cid == "SN-29" and day_on and bool(owner_obj["partnerInZone"]):
		atk += 600
	if cid == "SN-P1" and day_on and phase == "BATTLE":
		atk += 600
	if cid == "SN-P2" and night_on:
		df += 400
	if cid == "SN-P5" and day_on:
		var uw_atk := 0
		for uw_c in owner_obj["underworld"]:
			if uw_c["type"] == "Attack":
				uw_atk += 1
		atk += uw_atk * 500
	if cid == "SN-31" and night_on:
		atk += mini(800, owner_obj["underworld"].size() * 400)

	# Friendly field auras
	for ally in owner_obj["field"]:
		if ally == null:
			continue
		var aid := str(ally["id"])
		if aid == "SN-22":
			if is_day_active_for(ally) and card["type"] == "Attack":
				atk += 200
			if is_night_active_for(ally) and card["type"] == "Defense":
				df += 200
		if aid == "SN-16" and is_night_active_for(ally) and card["type"] == "Support":
			df += 600
		if aid == "SN-P3" and is_day_active_for(ally) and card["type"] == "Attack":
			atk += 300
		if aid == "SN-P4" and is_night_active_for(ally) and card["type"] == "Support":
			df += 500
		if aid == "SN-33" and is_day_active_for(ally) and card["type"] == "Support":
			atk += 500

	# SN-32 Astral Leviathan (Day): Opponent Attack-type cards lose 400 ATK during battle
	if card["type"] == "Attack" and phase == "BATTLE":
		for foe in opp_obj["field"]:
			if foe != null and foe["id"] == "SN-32" and is_day_active_for(foe):
				atk = maxi(0, atk - 400)
				break

	# SN-14 Mirror-Shard Guardian (Day)
	if not combat_target.is_empty() and combat_target.get("id") == "SN-14" and is_day_active_for(combat_target) and card["type"] == "Attack":
		atk = maxi(0, atk - 300)

	return {"atk": maxi(0, atk), "def": maxi(0, df)}


func get_max_summons_for_type(player_key: String, card_type: String) -> int:
	var p: Dictionary = players[player_key]
	if card_type == "Support" and bool(p["partnerInZone"]):
		for c in p["field"]:
			if c != null and c["id"] == "SN-29" and is_day_active_for(c):
				return 2
	return 1


func is_card_eligible_for_sacrifice(field_card: Dictionary, target_card: Dictionary) -> bool:
	if field_card.is_empty() or target_card.is_empty():
		return false
	if int(field_card["level"]) != int(target_card["level"]) - 1:
		return false
	if int(field_card["turnSummoned"]) < turn:
		return true
	if bool(field_card["bypassCooldownThisTurn"]) and int(target_card["level"]) == 1:
		return true
	if field_card["id"] == "SN-13" and is_night_active_for(field_card) and target_card["type"] == "Defense":
		return true
	return false


func get_sacrifice_weight(field_card: Dictionary, target_card: Dictionary) -> int:
	if bool(target_card.get("isPartner", false)) and int(target_card["level"]) == 3 and int(field_card["level"]) == 2 and bool(field_card["doublePartnerSacrifice"]):
		return 2
	return 1


func get_eligible_sacrifice_slots(player_key: String, target_card: Dictionary) -> Array:
	var p: Dictionary = players[player_key]
	var slots: Array = []
	for idx in range(5):
		var c = p["field"][idx]
		if c != null and is_card_eligible_for_sacrifice(c, target_card):
			slots.append(idx)
	return slots


func can_summon_card(player_key: String, card: Dictionary) -> Dictionary:
	if game_over:
		return {"ok": false, "reason": "Match has already ended."}
	var p: Dictionary = players[player_key]
	var ctype := str(card["type"])
	var max_for_type := get_max_summons_for_type(player_key, ctype)
	if int(p["summonedTypesThisTurn"][ctype]) >= max_for_type:
		return {"ok": false, "reason": "Already summoned %s-type this turn (max %d/turn)." % [ctype, max_for_type]}

	var lvl := int(card["level"])
	if lvl == 0:
		var has_open := false
		for s in p["field"]:
			if s == null:
				has_open = true
				break
		if not has_open:
			return {"ok": false, "reason": "All 5 unified field slots are full."}
		return {"ok": true, "requiredCount": 0, "eligibleSlots": []}

	# v1.1: LV1 -> 1xLV0, LV2 -> 2xLV1, LV3/Partner -> 2xLV2
	var req_count := 2 if lvl == 3 else lvl
	var eligible := get_eligible_sacrifice_slots(player_key, card)
	var total_weight := 0
	for idx in eligible:
		total_weight += get_sacrifice_weight(p["field"][idx], card)
	if total_weight < req_count:
		return {
			"ok": false,
			"reason": "Requires %d x LV%d summoned on a previous turn (Ready: %d)." % [req_count, lvl - 1, total_weight],
		}
	return {"ok": true, "requiredCount": req_count, "eligibleSlots": eligible}


func has_ready_field_effect(card: Dictionary) -> bool:
	if card.is_empty():
		return false
	if is_day_active_for(card) and bool(card.get("hasDayActive", false)) and not bool(card.get("usedDayEffectThisTurn", false)):
		return true
	if is_night_active_for(card) and bool(card.get("hasNightActive", false)) and not bool(card.get("usedNightEffectThisTurn", false)):
		return true
	return false


func can_undo_summon() -> bool:
	return not game_over and active_player == "PLAYER" and (phase == "MAIN1" or phase == "MAIN2") and not _summon_undo_snapshot.is_empty()


func _save_summon_undo_snapshot() -> void:
	_summon_undo_snapshot = {
		"players": players.duplicate(true),
		"override_cycle": override_cycle,
		"base_cycle": base_cycle,
	}


func clear_summon_undo_snapshot() -> void:
	_summon_undo_snapshot = {}


func undo_last_summon() -> bool:
	if not can_undo_summon():
		return false
	players = _summon_undo_snapshot["players"].duplicate(true)
	override_cycle = str(_summon_undo_snapshot["override_cycle"])
	base_cycle = str(_summon_undo_snapshot["base_cycle"])
	_summon_undo_snapshot = {}
	pending_summon = {}
	selected_card_ref = {}
	add_log("↩ Redo Summon: Reverted your last summon cleanly.")
	effect_toast.emit("↩ Redo Summon", "Returned summoned card and restored sacrifices.", "info")
	state_changed.emit()
	return true


func add_log(msg: String) -> void:
	battle_logs.append(msg)
	if battle_logs.size() > 80:
		battle_logs.pop_front()
	log_added.emit(msg)


func start_new_match(deck_key: String, partner_id: String, start_cycle: String, turn_order: String = "FIRST") -> void:
	_match_generation += 1
	selected_deck_key = deck_key
	selected_partner_id = partner_id
	chosen_start_cycle = start_cycle
	chosen_turn_order = turn_order

	_reset_player_containers()
	battle_logs.clear()
	selected_card_ref = {}
	pending_summon = {}
	pending_attack_slot = -1
	_summon_undo_snapshot = {}

	turn = 1
	base_cycle = chosen_start_cycle
	override_cycle = ""
	game_over = false
	winner = ""
	win_reason = ""

	var plr_deck_def: Dictionary = CardDatabase.starter_decks.get(deck_key, CardDatabase.starter_decks.get("A", {}))
	var ai_key := "B" if deck_key == "A" else "A"
	var ai_deck_def: Dictionary = CardDatabase.starter_decks.get(ai_key, CardDatabase.starter_decks.get("B", {}))

	var plr_ids: Array = plr_deck_def.get("cards", []).duplicate()
	plr_ids.shuffle()
	var ai_ids: Array = ai_deck_def.get("cards", []).duplicate()
	ai_ids.shuffle()

	for cid in plr_ids:
		players["PLAYER"]["deck"].append(CardDatabase.create_card_instance(str(cid), "PLAYER"))
	for cid in ai_ids:
		players["AI"]["deck"].append(CardDatabase.create_card_instance(str(cid), "AI"))

	var plr_partner := CardDatabase.create_card_instance(partner_id, "PLAYER")
	plr_partner["isPartner"] = true
	players["PLAYER"]["partner"] = plr_partner
	players["PLAYER"]["partnerInZone"] = true

	var ai_partner := CardDatabase.create_card_instance(str(ai_deck_def.get("partner", "SN-32")), "AI")
	ai_partner["isPartner"] = true
	players["AI"]["partner"] = ai_partner
	players["AI"]["partnerInZone"] = true

	draw_opening_hand_with_lv0_guarantee("PLAYER", 5)
	draw_opening_hand_with_lv0_guarantee("AI", 5)

	add_log("✦ Match Started! Starting Cycle: %s · 7,000 LP · GDD v1.1 Balanced" % base_cycle)
	var first_player := "PLAYER" if turn_order == "FIRST" else "AI"
	_start_turn(first_player, true)


func draw_opening_hand_with_lv0_guarantee(player_key: String, hand_size: int = 5) -> void:
	var p: Dictionary = players[player_key]
	draw_card(player_key, hand_size)
	var has_lv0 := false
	for c in p["hand"]:
		if int(c["level"]) == 0:
			has_lv0 = true
			break
	if not has_lv0:
		var lv0_indices: Array = []
		for idx in range(p["deck"].size()):
			if int(p["deck"][idx]["level"]) == 0:
				lv0_indices.append(idx)
		if lv0_indices.size() > 0 and p["hand"].size() > 0:
			var pick_deck_idx: int = lv0_indices[randi() % lv0_indices.size()]
			var swap_hand_idx: int = randi() % p["hand"].size()
			var guaranteed_lv0: Dictionary = p["deck"][pick_deck_idx]
			p["deck"].remove_at(pick_deck_idx)
			var returned_card: Dictionary = p["hand"][swap_hand_idx]
			p["hand"][swap_hand_idx] = guaranteed_lv0
			p["deck"].append(returned_card)
			p["deck"].shuffle()


func draw_card(player_key: String, count: int = 1) -> bool:
	var p: Dictionary = players[player_key]
	for _i in range(count):
		if p["deck"].is_empty():
			game_over = true
			winner = get_opponent_key(player_key)
			win_reason = "%s suffered a Deck-Out (0 cards remaining)!" % ("You" if player_key == "PLAYER" else "AI Rival")
			add_log("🏆 MATCH OVER: %s" % win_reason)
			match_ended.emit(winner, win_reason)
			state_changed.emit()
			return false
		p["hand"].append(p["deck"].pop_back())
	return true


func check_lp_victory() -> bool:
	if int(players["PLAYER"]["lp"]) <= 0:
		players["PLAYER"]["lp"] = 0
		game_over = true
		winner = "AI"
		win_reason = "Your Life Points reached 0!"
		add_log("🏆 AI Rival wins by Life Point Depletion!")
		match_ended.emit(winner, win_reason)
		return true
	if int(players["AI"]["lp"]) <= 0:
		players["AI"]["lp"] = 0
		game_over = true
		winner = "PLAYER"
		win_reason = "AI Rival's Life Points reached 0!"
		add_log("🏆 VICTORY! You reduced AI Rival's Life Points to 0!")
		match_ended.emit(winner, win_reason)
		return true
	return false


func inflict_opponent_damage(damaged_key: String, amount: int, source_label: String) -> void:
	if amount <= 0 or game_over:
		return
	players[damaged_key]["lp"] = int(players[damaged_key]["lp"]) - amount
	if check_lp_victory():
		return
	var who := "You" if damaged_key == "PLAYER" else "AI Rival"
	add_log("🃏 Damage Draw! %s drew 1 card from taking %d LP damage (%s)." % [who, amount, source_label])
	draw_card(damaged_key, 1)


func send_card_to_underworld_or_partner(card: Dictionary, from_slot: int = -1, was_battle_destruction: bool = false) -> void:
	if card.is_empty():
		return
	var owner_key := str(card["owner"])
	var p: Dictionary = players[owner_key]
	if from_slot >= 0 and from_slot < 5 and p["field"][from_slot] != null and p["field"][from_slot]["uid"] == card["uid"]:
		p["field"][from_slot] = null
	card["tempAtkMod"] = 0
	card["tempDefMod"] = 0
	card["overrideCycle"] = ""
	card["bypassCooldownThisTurn"] = false
	card["doublePartnerSacrifice"] = false

	if bool(card["isPartner"]):
		p["partnerInZone"] = true
		card["position"] = "VERTICAL"
		add_log("⭐ %s returned face-up to %s Partner Zone!" % [card["name"], "Your" if owner_key == "PLAYER" else "Rival"])
		# SN-31 Day Rebirth
		if card["id"] == "SN-31" and get_global_cycle() == "DAY":
			var open_idx := _find_open_slot(owner_key)
			var uw_idx := _find_underworld_index(owner_key, func(c): return int(c["level"]) == 1)
			if open_idx != -1 and uw_idx != -1:
				var revived: Dictionary = p["underworld"].pop_at(uw_idx)
				revived["position"] = "VERTICAL"
				revived["turnSummoned"] = turn
				p["field"][open_idx] = revived
				add_log("🔥 Sol-Phoenix Rebirth (Day): Revived %s (LV1) from Underworld!" % revived["name"])
		return

	p["underworld"].append(card)
	if was_battle_destruction and card["id"] == "SN-11" and get_global_cycle() == "NIGHT":
		p["lp"] = int(p["lp"]) + 500
		add_log("🌙 Sunstone Sentinel Night Effect: +500 LP!")
	if not was_battle_destruction and card["id"] == "SN-14" and get_global_cycle() == "NIGHT":
		draw_card(owner_key, 1)
		add_log("🌙 Mirror-Shard Guardian (Night): Drew 1 card on sacrifice!")


func _find_open_slot(player_key: String) -> int:
	var field: Array = players[player_key]["field"]
	for i in range(5):
		if field[i] == null:
			return i
	return -1


func _find_underworld_index(player_key: String, predicate: Callable) -> int:
	var uw: Array = players[player_key]["underworld"]
	for i in range(uw.size() - 1, -1, -1):
		if predicate.call(uw[i]):
			return i
	return -1


func request_player_summon(from_zone: String, hand_index: int, position: String) -> bool:
	if game_over or active_player != "PLAYER" or (phase != "MAIN1" and phase != "MAIN2"):
		return false
	var p: Dictionary = players["PLAYER"]
	var card: Dictionary = {}
	if from_zone == "HAND":
		if hand_index < 0 or hand_index >= p["hand"].size():
			return false
		card = p["hand"][hand_index]
	elif from_zone == "PARTNER":
		if not bool(p["partnerInZone"]):
			return false
		card = p["partner"]
	else:
		return false

	var chk := can_summon_card("PLAYER", card)
	if not bool(chk["ok"]):
		effect_toast.emit("Cannot Summon", str(chk["reason"]), "warn")
		return false

	var req := int(chk["requiredCount"])
	if req == 0:
		return execute_summon("PLAYER", card, from_zone, hand_index, position, [])

	var eligible: Array = chk["eligibleSlots"]
	if eligible.size() == req:
		return execute_summon("PLAYER", card, from_zone, hand_index, position, eligible)

	# Prompt user to pick sacrifice slots on the 3D field
	pending_summon = {
		"card": card,
		"from_zone": from_zone,
		"hand_index": hand_index,
		"position": position,
		"required": req,
		"eligible": eligible,
		"chosen": [],
	}
	effect_toast.emit("Select Sacrifices", "Click %d highlighted LV%d card(s) on your board." % [req, int(card["level"]) - 1], "info")
	state_changed.emit()
	return true


func toggle_pending_sacrifice_slot(slot_idx: int) -> void:
	if pending_summon.is_empty():
		return
	var eligible: Array = pending_summon["eligible"]
	if not eligible.has(slot_idx):
		return
	var chosen: Array = pending_summon["chosen"]
	if chosen.has(slot_idx):
		chosen.erase(slot_idx)
	else:
		chosen.append(slot_idx)
	var card: Dictionary = pending_summon["card"]
	var total_w := 0
	for idx in chosen:
		total_w += get_sacrifice_weight(players["PLAYER"]["field"][idx], card)
	if total_w >= int(pending_summon["required"]):
		var from_z := str(pending_summon["from_zone"])
		var h_idx := int(pending_summon["hand_index"])
		var pos := str(pending_summon["position"])
		var chosen_copy := chosen.duplicate()
		pending_summon = {}
		execute_summon("PLAYER", card, from_z, h_idx, pos, chosen_copy)
	else:
		state_changed.emit()


func cancel_pending_actions() -> void:
	pending_summon = {}
	pending_attack_slot = -1
	state_changed.emit()


func execute_summon(player_key: String, card: Dictionary, from_zone: String, hand_index: int, position: String, sacrifice_slots: Array = []) -> bool:
	if player_key == "PLAYER":
		_save_summon_undo_snapshot()

	var p: Dictionary = players[player_key]
	var was_sacrifice := sacrifice_slots.size() > 0
	for s_idx in sacrifice_slots:
		var sac = p["field"][int(s_idx)]
		if sac != null:
			send_card_to_underworld_or_partner(sac, int(s_idx), false)

	var target_slot := _find_open_slot(player_key)
	if target_slot == -1:
		return false

	if from_zone == "HAND":
		p["hand"].remove_at(hand_index)
	elif from_zone == "PARTNER":
		p["partnerInZone"] = false

	card["position"] = position
	card["turnSummoned"] = turn
	card["switchedPosThisTurn"] = false
	card["attackedThisTurn"] = false
	card["usedDayEffectThisTurn"] = false
	card["usedNightEffectThisTurn"] = false
	p["field"][target_slot] = card
	p["summonedTypesThisTurn"][card["type"]] = int(p["summonedTypesThisTurn"][card["type"]]) + 1

	var who := "You" if player_key == "PLAYER" else "Rival"
	add_log("✨ %s summoned %s [LV%d %s] (%s)." % [who, card["name"], int(card["level"]), card["type"], position])
	summon_vfx.emit(player_key, target_slot, str(card["type"]))

	# SN-27 Rift-Weaver Conduit (Day): draw 1 when performing Sacrifice Summon
	if was_sacrifice:
		for ally in p["field"]:
			if ally != null and ally["id"] == "SN-27" and is_day_active_for(ally):
				draw_card(player_key, 1)
				add_log("✨ Rift-Weaver Conduit (Day): Drew 1 card from Sacrifice Summon!")
				effect_toast.emit("Rift-Weaver Conduit", "Drew 1 card from Sacrifice Summon!", "day")
				break

	_trigger_on_summon_effects(player_key, target_slot, card)

	if player_key == "PLAYER":
		selected_card_ref = {"zone": "FIELD", "owner": "PLAYER", "index": target_slot}
	state_changed.emit()
	return true


func _trigger_on_summon_effects(player_key: String, slot_idx: int, card: Dictionary) -> void:
	var p: Dictionary = players[player_key]
	var opp_key := get_opponent_key(player_key)
	var opp: Dictionary = players[opp_key]
	var cid := str(card["id"])

	if cid == "SN-01" and is_day_active_for(card) and p["deck"].size() >= 1:
		var look_count := mini(2, p["deck"].size())
		var top_cards: Array = []
		for _i in range(look_count):
			top_cards.append(p["deck"].pop_back())
		var found_lv1 := -1
		for i in range(top_cards.size()):
			if int(top_cards[i]["level"]) == 1:
				found_lv1 = i
				break
		if found_lv1 != -1:
			var picked: Dictionary = top_cards.pop_at(found_lv1)
			p["hand"].append(picked)
			for rem in top_cards:
				p["deck"].push_front(rem)
			add_log("☀️ Dawnblade Scout: Added %s (LV1) to hand!" % picked["name"])
			effect_toast.emit("Dawnblade Scout (Day)", "Added %s to hand!" % picked["name"], "day")
			effect_vfx.emit(player_key, slot_idx, "day")
		else:
			for rem in top_cards:
				p["deck"].push_front(rem)
			add_log("☀️ Dawnblade Scout: No LV1 card in top 2 cards.")

	elif cid == "SN-06" and is_day_active_for(card):
		var uw_idx := _find_underworld_index(player_key, func(c): return c["type"] == "Attack")
		if uw_idx != -1:
			var ret: Dictionary = p["underworld"].pop_at(uw_idx)
			p["hand"].append(ret)
			add_log("☀️ Umbral Soulreaper: Returned %s from Underworld to hand!" % ret["name"])
			effect_toast.emit("Umbral Soulreaper", "Returned %s to hand!" % ret["name"], "day")
			effect_vfx.emit(player_key, slot_idx, "day")

	elif cid == "SN-16" and is_day_active_for(card):
		var uw_idx := _find_underworld_index(player_key, func(c): return int(c["level"]) == 0 and c["type"] == "Defense")
		if uw_idx != -1:
			var ret: Dictionary = p["underworld"].pop_at(uw_idx)
			p["hand"].append(ret)
			add_log("☀️ Sanctum Warden: Returned %s to hand!" % ret["name"])
			effect_toast.emit("Sanctum Warden", "Returned %s to hand!" % ret["name"], "day")
			effect_vfx.emit(player_key, slot_idx, "day")

	elif cid == "SN-10" and is_day_active_for(card):
		var destroyed := 0
		for i in range(5):
			var foe = opp["field"][i]
			if foe != null and int(get_effective_stats(foe)["def"]) < 1800 and destroyed < 2:
				send_card_to_underworld_or_partner(foe, i, false)
				destroyed += 1
		if destroyed > 0:
			add_log("☀️ Apocalypse Nova Dragon: Obliterated %d opponent card(s) with DEF < 1,800!" % destroyed)
			effect_toast.emit("Apocalypse Nova Dragon", "Destroyed %d low-DEF enemy card(s)!" % destroyed, "day")
			effect_vfx.emit(player_key, slot_idx, "day")


func switch_card_stance(player_key: String, slot_idx: int) -> bool:
	if game_over or active_player != player_key or (phase != "MAIN1" and phase != "MAIN2"):
		return false
	var card = players[player_key]["field"][slot_idx]
	if card == null:
		return false
	if int(card["turnSummoned"]) == turn:
		effect_toast.emit("Stance Locked", "Cannot manually switch stance on the turn summoned.", "warn")
		return false
	if bool(card["switchedPosThisTurn"]):
		effect_toast.emit("Stance Locked", "Already switched stance once this turn.", "warn")
		return false
	card["position"] = "HORIZONTAL" if card["position"] == "VERTICAL" else "VERTICAL"
	card["switchedPosThisTurn"] = true
	clear_summon_undo_snapshot()
	add_log("🔄 %s switched to %s stance." % [card["name"], "ATTACK" if card["position"] == "VERTICAL" else "DEFENSE"])
	state_changed.emit()
	return true


func activate_hand_trigger(player_key: String, hand_index: int) -> bool:
	if game_over or active_player != player_key or (phase != "MAIN1" and phase != "MAIN2"):
		return false
	var p: Dictionary = players[player_key]
	if hand_index < 0 or hand_index >= p["hand"].size():
		return false
	var card: Dictionary = p["hand"][hand_index]
	if not bool(card.get("hasHandTrigger", false)):
		return false
	var cid := str(card["id"])

	# Validate BEFORE discarding
	if cid == "SN-21":
		var uw_idx := _find_underworld_index(player_key, func(c): return int(c["level"]) <= 1)
		if uw_idx == -1:
			effect_toast.emit("No Valid Target", "Needs a LV0 or LV1 card in your Underworld Zone.", "warn")
			return false
		p["hand"].remove_at(hand_index)
		p["underworld"].append(card)
		var ret: Dictionary = p["underworld"].pop_at(uw_idx)
		p["hand"].append(ret)
		add_log("⚡ Soul-Lantern Shepherd (Hand): Returned %s from Underworld!" % ret["name"])
		effect_toast.emit("Soul-Lantern Shepherd", "Returned %s to your hand!" % ret["name"], "info")

	elif cid == "SN-22":
		p["hand"].remove_at(hand_index)
		p["underworld"].append(card)
		override_cycle = "NIGHT" if get_global_cycle() == "DAY" else "DAY"
		add_log("⚡ Equinox Pendulum (Hand): Shifted celestial cycle to %s until End Phase!" % override_cycle)
		effect_toast.emit("Equinox Pendulum", "Shifted Celestial Cycle to %s!" % override_cycle, "day" if override_cycle == "DAY" else "night")

	elif cid == "SN-24":
		var target_slot := -1
		for i in range(5):
			if p["field"][i] != null:
				target_slot = i
				break
		if target_slot == -1:
			effect_toast.emit("No Friendly Card", "Summon a card on the field first to switch its stance.", "warn")
			return false
		p["hand"].remove_at(hand_index)
		p["underworld"].append(card)
		var fcard: Dictionary = p["field"][target_slot]
		fcard["position"] = "HORIZONTAL" if fcard["position"] == "VERTICAL" else "VERTICAL"
		add_log("⚡ Temporal Hourglass (Hand): Switched %s to %s!" % [fcard["name"], fcard["position"]])
		effect_toast.emit("Temporal Hourglass", "Switched %s to %s!" % [fcard["name"], fcard["position"]], "info")

	elif cid == "SN-P4":
		p["hand"].remove_at(hand_index)
		p["underworld"].append(card)
		draw_card(player_key, 1)
		if get_global_cycle() == "NIGHT":
			for i in range(5):
				if p["field"][i] != null:
					p["field"][i]["tempAtkMod"] = int(p["field"][i]["tempAtkMod"]) + 400
					p["field"][i]["tempDefMod"] = int(p["field"][i]["tempDefMod"]) + 400
					break
		add_log("⚡ Celestial Prism (Hand): Drew 1 card!")
		effect_toast.emit("Celestial Prism", "Drew 1 card (+400 ATK/DEF bonus if Night)!", "night")
	else:
		return false

	clear_summon_undo_snapshot()
	state_changed.emit()
	return true


func activate_field_effect(player_key: String, slot_idx: int) -> bool:
	if game_over or active_player != player_key or (phase != "MAIN1" and phase != "MAIN2"):
		return false
	var p: Dictionary = players[player_key]
	var opp_key := get_opponent_key(player_key)
	var opp: Dictionary = players[opp_key]
	var card = p["field"][slot_idx]
	if card == null:
		return false

	var day_ready := is_day_active_for(card) and bool(card["hasDayActive"]) and not bool(card["usedDayEffectThisTurn"])
	var night_ready := is_night_active_for(card) and bool(card["hasNightActive"]) and not bool(card["usedNightEffectThisTurn"])
	if not day_ready and not night_ready:
		effect_toast.emit("Effect Not Ready", "This card has no available active effect in %s." % get_global_cycle(), "warn")
		return false

	var cid := str(card["id"])
	var used_mode := ""

	if day_ready:
		match cid:
			"SN-04":
				if p["hand"].is_empty():
					effect_toast.emit("No Hand Card", "Needs 1 card in hand to discard.", "warn")
					return false
				var uw_idx := _find_underworld_index(player_key, func(c): return int(c["level"]) == 0)
				if uw_idx == -1:
					effect_toast.emit("No Target", "Needs a LV0 card in your Underworld.", "warn")
					return false
				p["underworld"].append(p["hand"].pop_back())
				var ret: Dictionary = p["underworld"].pop_at(uw_idx)
				p["hand"].append(ret)
				add_log("☀️ Graveflare Striker: Returned %s (LV0) from Underworld!" % ret["name"])
				effect_toast.emit("Graveflare Striker", "Returned %s to hand!" % ret["name"], "day")
				used_mode = "DAY"
			"SN-08":
				var f_idx := _find_field_index(opp_key, func(c): return c["position"] == "HORIZONTAL")
				if f_idx == -1:
					effect_toast.emit("No Defense Target", "Opponent has no Horizontal Defense card.", "warn")
					return false
				var foe: Dictionary = opp["field"][f_idx]
				foe["position"] = "VERTICAL"
				foe["tempAtkMod"] = int(foe["tempAtkMod"]) - 500
				add_log("☀️ Corona Dreadknight: Forced %s to Attack & -500 ATK!" % foe["name"])
				effect_toast.emit("Corona Dreadknight", "%s forced to Attack (-500 ATK)!" % foe["name"], "day")
				used_mode = "DAY"
			"SN-09":
				if p["underworld"].size() < 2:
					effect_toast.emit("Need 2 Underworld Cards", "Needs 2 cards in your Underworld to banish.", "warn")
					return false
				var s_idx := _find_field_index(opp_key, func(c): return c["type"] == "Support")
				if s_idx == -1:
					effect_toast.emit("No Support Target", "Opponent controls no Support-type card.", "warn")
					return false
				p["banished"].append(p["underworld"].pop_back())
				p["banished"].append(p["underworld"].pop_back())
				var foe: Dictionary = opp["field"][s_idx]
				send_card_to_underworld_or_partner(foe, s_idx, false)
				add_log("☀️ Voidrift Executioner: Destroyed Support card %s!" % foe["name"])
				effect_toast.emit("Voidrift Executioner", "Destroyed %s!" % foe["name"], "day")
				used_mode = "DAY"
			"SN-10":
				var open_s := _find_open_slot(player_key)
				var uw_idx := _find_underworld_index(player_key, func(c): return c["type"] == "Attack" and (int(c["level"]) == 1 or int(c["level"]) == 2))
				if open_s == -1 or uw_idx == -1:
					effect_toast.emit("Cannot Revive", "Needs an open slot and a LV1/LV2 Attack card in Underworld.", "warn")
					return false
				var rev: Dictionary = p["underworld"].pop_at(uw_idx)
				rev["position"] = "VERTICAL"
				rev["turnSummoned"] = turn
				p["field"][open_s] = rev
				add_log("☀️ Apocalypse Nova Dragon: Revived %s from Underworld!" % rev["name"])
				effect_toast.emit("Apocalypse Nova Dragon", "Revived %s!" % rev["name"], "day")
				used_mode = "DAY"
			"SN-13":
				if p["underworld"].is_empty():
					effect_toast.emit("Empty Underworld", "Needs 1 card in Underworld.", "warn")
					return false
				p["deck"].push_front(p["underworld"].pop_back())
				card["permDefMod"] = int(card["permDefMod"]) + 300
				add_log("☀️ Chronos Gear-Wall: Recycled 1 card & gained +300 DEF!")
				effect_toast.emit("Chronos Gear-Wall", "+300 DEF gained!", "day")
				used_mode = "DAY"
			"SN-18":
				var open_s := _find_open_slot(player_key)
				if open_s == -1 or p["underworld"].is_empty():
					effect_toast.emit("Cannot Summon", "Needs an open slot and 1 Underworld card.", "warn")
					return false
				var rev: Dictionary = p["underworld"].pop_back()
				rev["position"] = "HORIZONTAL"
				rev["turnSummoned"] = turn
				p["field"][open_s] = rev
				add_log("☀️ Celestial Citadel: Summoned %s in Defense!" % rev["name"])
				effect_toast.emit("Celestial Citadel", "Revived %s in Defense!" % rev["name"], "day")
				used_mode = "DAY"
			"SN-19":
				if int(p["lp"]) <= 500:
					effect_toast.emit("Low LP", "Requires > 500 LP to activate.", "warn")
					return false
				var s_idx := _find_field_index(opp_key, func(c): return c["type"] == "Support")
				if s_idx == -1:
					effect_toast.emit("No Support Target", "Opponent has no Support card to negate.", "warn")
					return false
				p["lp"] = int(p["lp"]) - 500
				opp["field"][s_idx]["effectsNegatedUntilTurn"] = turn
				add_log("☀️ Eclipse Dread-Wall: Paid 500 LP to negate %s!" % opp["field"][s_idx]["name"])
				effect_toast.emit("Eclipse Dread-Wall", "Negated %s!" % opp["field"][s_idx]["name"], "day")
				used_mode = "DAY"
			"SN-20":
				var count := 0
				for s in p["field"]:
					if s != null:
						count += 1
				var heal := count * 400
				p["lp"] = int(p["lp"]) + heal
				add_log("☀️ Aethelgard: Restored +%d LP!" % heal)
				effect_toast.emit("Aethelgard", "Restored +%d LP!" % heal, "day")
				used_mode = "DAY"
			"SN-21":
				p["lp"] = int(p["lp"]) + 400
				add_log("☀️ Soul-Lantern Shepherd: Restored +400 LP!")
				effect_toast.emit("Soul-Lantern Shepherd", "Restored +400 LP!", "day")
				used_mode = "DAY"
			"SN-23":
				if not draw_card(player_key, 1):
					return true
				if not p["hand"].is_empty():
					var disc: Dictionary = p["hand"].pop_back()
					p["underworld"].append(disc)
					add_log("☀️ Astral Scribe: Drew 1 card & discarded %s." % disc["name"])
					effect_toast.emit("Astral Scribe", "Drew 1, discarded %s." % disc["name"], "day")
				used_mode = "DAY"
			"SN-24":
				var lv0_s := _find_field_index(player_key, func(c): return int(c["level"]) == 0 and int(c["turnSummoned"]) == turn)
				if lv0_s == -1:
					effect_toast.emit("No Target", "Needs a LV0 card summoned this turn.", "warn")
					return false
				p["field"][lv0_s]["bypassCooldownThisTurn"] = true
				add_log("☀️ Temporal Hourglass: %s can be sacrificed this turn!" % p["field"][lv0_s]["name"])
				effect_toast.emit("Temporal Hourglass", "%s bypasses sacrifice cooldown!" % p["field"][lv0_s]["name"], "day")
				used_mode = "DAY"
			"SN-25":
				if p["underworld"].is_empty():
					effect_toast.emit("Empty Underworld", "Needs at least 1 card in Underworld.", "warn")
					return false
				var rec := mini(3, p["underworld"].size())
				for _i in range(rec):
					p["deck"].append(p["underworld"].pop_back())
				p["deck"].shuffle()
				p["lp"] = int(p["lp"]) + 300
				add_log("☀️ Starlight Alchemist: Shuffled %d card(s) into deck & +300 LP!" % rec)
				effect_toast.emit("Starlight Alchemist", "Shuffled %d card(s) & +300 LP!" % rec, "day")
				used_mode = "DAY"
			"SN-26":
				card["overrideCycle"] = "NIGHT"
				add_log("☀️ Twilight Oracle: Shifted personal phase to NIGHT until End Phase!")
				effect_toast.emit("Twilight Oracle", "Now treats cycle as NIGHT!", "night")
				used_mode = "DAY"
			"SN-28":
				var open_s := _find_open_slot(player_key)
				var uw_idx := _find_underworld_index(player_key, func(c): return int(c["level"]) == 1 or int(c["level"]) == 2)
				if int(p["lp"]) <= 800 or open_s == -1 or uw_idx == -1:
					effect_toast.emit("Cannot Revive", "Needs > 800 LP, an open slot, and LV1/LV2 in Underworld.", "warn")
					return false
				p["lp"] = int(p["lp"]) - 800
				var rev: Dictionary = p["underworld"].pop_at(uw_idx)
				rev["position"] = "VERTICAL"
				rev["turnSummoned"] = turn
				p["field"][open_s] = rev
				add_log("☀️ Necropolis Bell-Ringer: Paid 800 LP to revive %s!" % rev["name"])
				effect_toast.emit("Necropolis Bell-Ringer", "Revived %s!" % rev["name"], "day")
				used_mode = "DAY"
			"SN-30":
				if p["underworld"].is_empty():
					effect_toast.emit("Empty Underworld", "Needs 1 card in Underworld.", "warn")
					return false
				var ret: Dictionary = p["underworld"].pop_back()
				p["hand"].append(ret)
				add_log("☀️ Chronovore: Returned %s from Underworld to hand!" % ret["name"])
				effect_toast.emit("Chronovore", "Returned %s to hand!" % ret["name"], "day")
				used_mode = "DAY"
			"SN-31":
				for ally in p["field"]:
					if ally != null and ally["type"] == "Attack":
						ally["tempAtkMod"] = int(ally["tempAtkMod"]) + 300
				add_log("☀️ Sol-Phoenix: Solar Burn! 500 burn damage + friendly Attack cards +300 ATK!")
				effect_toast.emit("Sol-Phoenix (Solar Burn)", "500 burn damage & +300 ATK to Attack allies!", "day")
				inflict_opponent_damage(opp_key, 500, "Sol-Phoenix Solar Burn")
				used_mode = "DAY"
			"SN-32":
				var f_idx := _find_field_index(opp_key, func(c): return c["position"] == "VERTICAL")
				if f_idx == -1:
					effect_toast.emit("No Attack Target", "Opponent has no Vertical Attack card.", "warn")
					return false
				opp["field"][f_idx]["position"] = "HORIZONTAL"
				add_log("☀️ Astral Leviathan: Forced %s into Defense Position!" % opp["field"][f_idx]["name"])
				effect_toast.emit("Astral Leviathan", "Forced %s into Defense!" % opp["field"][f_idx]["name"], "day")
				used_mode = "DAY"
			"SN-33":
				var open_s := _find_open_slot(player_key)
				var uw_idx := _find_underworld_index(player_key, func(c): return int(c["level"]) == 0)
				if open_s == -1 or uw_idx == -1:
					effect_toast.emit("Cannot Revive", "Needs an open slot and a LV0 card in Underworld.", "warn")
					return false
				var rev: Dictionary = p["underworld"].pop_at(uw_idx)
				rev["position"] = "VERTICAL"
				rev["turnSummoned"] = turn
				rev["bypassCooldownThisTurn"] = true
				p["field"][open_s] = rev
				add_log("☀️ Eclipse Kitsune: Revived %s (LV0) ready to sacrifice immediately!" % rev["name"])
				effect_toast.emit("Eclipse Kitsune", "Revived %s (no cooldown)!" % rev["name"], "day")
				used_mode = "DAY"
			"SN-P3":
				if not draw_card(player_key, 1):
					return true
				if not p["hand"].is_empty():
					p["deck"].push_front(p["hand"].pop_back())
				add_log("☀️ Twilight Astrolabe: Drew 1 card & tucked 1 to deck bottom!")
				effect_toast.emit("Twilight Astrolabe", "Cycled 1 card!", "day")
				used_mode = "DAY"
			"SN-P4":
				var f_idx := _find_field_index(player_key, func(_c): return true)
				if f_idx == -1:
					return false
				p["field"][f_idx]["position"] = "HORIZONTAL" if p["field"][f_idx]["position"] == "VERTICAL" else "VERTICAL"
				add_log("☀️ Celestial Prism: Switched %s stance!" % p["field"][f_idx]["name"])
				effect_toast.emit("Celestial Prism", "Switched %s stance!" % p["field"][f_idx]["name"], "day")
				used_mode = "DAY"
			"SN-P5":
				var f_idx := _find_field_index(opp_key, func(_c): return true)
				if f_idx == -1:
					effect_toast.emit("No Enemy Card", "Opponent controls no field cards.", "warn")
					return false
				var foe: Dictionary = opp["field"][f_idx]
				send_card_to_underworld_or_partner(foe, f_idx, false)
				add_log("☀️ Supernova Archon: Vaporized %s!" % foe["name"])
				effect_toast.emit("Supernova Archon", "Destroyed %s!" % foe["name"], "day")
				used_mode = "DAY"

	if used_mode.is_empty() and night_ready:
		match cid:
			"SN-03":
				if opp["underworld"].is_empty():
					effect_toast.emit("No Target", "Opponent Underworld Zone is empty.", "warn")
					return false
				opp["banished"].append(opp["underworld"].pop_back())
				add_log("🌙 Duskstalker Assassin: Banished 1 enemy Underworld card for 300 burn!")
				effect_toast.emit("Duskstalker Assassin", "300 burn damage dealt!", "night")
				inflict_opponent_damage(opp_key, 300, "Duskstalker Assassin")
				used_mode = "NIGHT"
			"SN-05":
				card["position"] = "HORIZONTAL"
				add_log("🌙 Helion Lancer: Shifted to Horizontal Defense!")
				effect_toast.emit("Helion Lancer", "Shifted to Defense stance!", "night")
				used_mode = "NIGHT"
			"SN-07":
				var sac_idx := _find_field_index(player_key, func(c): return c["uid"] != card["uid"] and int(c["turnSummoned"]) < turn)
				var foe_idx := _find_field_index(opp_key, func(c): return c["position"] == "VERTICAL")
				if sac_idx == -1 or foe_idx == -1:
					effect_toast.emit("Missing Target", "Needs another ready ally and an enemy Attack card.", "warn")
					return false
				send_card_to_underworld_or_partner(p["field"][sac_idx], sac_idx, false)
				var foe: Dictionary = opp["field"][foe_idx]
				send_card_to_underworld_or_partner(foe, foe_idx, false)
				add_log("🌙 Solar Berserker: Sacrificed ally to destroy %s!" % foe["name"])
				effect_toast.emit("Solar Berserker", "Destroyed %s!" % foe["name"], "night")
				used_mode = "NIGHT"
			"SN-10":
				override_cycle = "DAY"
				add_log("🌙 Apocalypse Nova Dragon: Forced Global Cycle to DAY until End Phase!")
				effect_toast.emit("Apocalypse Nova Dragon", "Forced Celestial Cycle to DAY!", "day")
				used_mode = "NIGHT"
			"SN-19":
				var foe_idx := _find_field_index(opp_key, func(c): return c["position"] == "VERTICAL")
				if foe_idx == -1:
					effect_toast.emit("No Attack Target", "Opponent has no Vertical Attack card.", "warn")
					return false
				opp["field"][foe_idx]["position"] = "HORIZONTAL"
				add_log("🌙 Eclipse Dread-Wall: Forced %s to Defense!" % opp["field"][foe_idx]["name"])
				effect_toast.emit("Eclipse Dread-Wall", "Forced %s to Defense!" % opp["field"][foe_idx]["name"], "night")
				used_mode = "NIGHT"
			"SN-21":
				var open_s := _find_open_slot(player_key)
				var uw_idx := _find_underworld_index(player_key, func(c): return int(c["level"]) == 0)
				if open_s == -1 or uw_idx == -1:
					effect_toast.emit("Cannot Revive", "Needs an open slot and a LV0 card in Underworld.", "warn")
					return false
				var rev: Dictionary = p["underworld"].pop_at(uw_idx)
				rev["position"] = "HORIZONTAL"
				rev["turnSummoned"] = turn
				p["field"][open_s] = rev
				add_log("🌙 Soul-Lantern Shepherd: Revived %s (LV0) in Defense!" % rev["name"])
				effect_toast.emit("Soul-Lantern Shepherd", "Revived %s in Defense!" % rev["name"], "night")
				used_mode = "NIGHT"
			"SN-23":
				if opp["deck"].is_empty():
					effect_toast.emit("Deck Empty", "Opponent deck is empty.", "warn")
					return false
				var milled: Dictionary = opp["deck"].pop_back()
				opp["underworld"].append(milled)
				add_log("🌙 Astral Scribe: Milled %s from rival deck!" % milled["name"])
				effect_toast.emit("Astral Scribe", "Milled %s from rival deck!" % milled["name"], "night")
				used_mode = "NIGHT"
			"SN-25":
				if int(card["turnSummoned"]) >= turn:
					effect_toast.emit("Cooldown Active", "Must have been summoned on a previous turn.", "warn")
					return false
				var d_idx := -1
				for i in range(p["deck"].size()):
					if int(p["deck"][i]["level"]) == 2:
						d_idx = i
						break
				if d_idx == -1:
					effect_toast.emit("No LV2 in Deck", "No Level 2 card remaining in deck.", "warn")
					return false
				send_card_to_underworld_or_partner(card, slot_idx, false)
				var tutored: Dictionary = p["deck"].pop_at(d_idx)
				p["hand"].append(tutored)
				p["deck"].shuffle()
				add_log("🌙 Starlight Alchemist: Sacrificed self to search %s (LV2)!" % tutored["name"])
				effect_toast.emit("Starlight Alchemist", "Added %s to hand!" % tutored["name"], "night")
				used_mode = "NIGHT"
			"SN-26":
				card["overrideCycle"] = "DAY"
				add_log("🌙 Twilight Oracle: Shifted personal phase to DAY until End Phase!")
				effect_toast.emit("Twilight Oracle", "Now treats cycle as DAY!", "day")
				used_mode = "NIGHT"
			"SN-27":
				var uw_idx := _find_underworld_index(player_key, func(c): return int(c["level"]) == 1)
				if uw_idx == -1:
					effect_toast.emit("No LV1 Target", "Needs a LV1 card in Underworld.", "warn")
					return false
				var ret: Dictionary = p["underworld"].pop_at(uw_idx)
				p["hand"].append(ret)
				if not opp["hand"].is_empty():
					var r_idx := randi() % opp["hand"].size()
					opp["underworld"].append(opp["hand"].pop_at(r_idx))
				add_log("🌙 Rift-Weaver Conduit: Returned %s & rival discarded 1 card!" % ret["name"])
				effect_toast.emit("Rift-Weaver Conduit", "Returned %s & rival discarded 1!" % ret["name"], "night")
				used_mode = "NIGHT"
			"SN-29":
				var lv2_idx := _find_field_index(player_key, func(c): return int(c["level"]) == 2)
				if lv2_idx == -1:
					effect_toast.emit("No LV2 Card", "Needs a Level 2 card on your field.", "warn")
					return false
				p["field"][lv2_idx]["doublePartnerSacrifice"] = true
				add_log("🌙 Celestial Pact-Keeper: %s now counts as 2x LV2 for Partner Summon!" % p["field"][lv2_idx]["name"])
				effect_toast.emit("Celestial Pact-Keeper", "%s = 2x LV2 Partner Sacrifice!" % p["field"][lv2_idx]["name"], "night")
				used_mode = "NIGHT"
			"SN-30":
				var milled := 0
				for _i in range(2):
					if not opp["deck"].is_empty():
						opp["underworld"].append(opp["deck"].pop_back())
						milled += 1
				add_log("🌙 Chronovore: Milled %d card(s) from opponent deck!" % milled)
				effect_toast.emit("Chronovore", "Milled %d rival deck card(s)!" % milled, "night")
				used_mode = "NIGHT"
			"SN-32":
				p["lp"] = int(p["lp"]) + 400
				draw_card(player_key, 1)
				add_log("🌙 Astral Leviathan: Drew 1 card & gained +400 LP!")
				effect_toast.emit("Astral Leviathan", "Drew 1 card & +400 LP!", "night")
				used_mode = "NIGHT"
			"SN-33":
				override_cycle = "DAY" if get_global_cycle() == "NIGHT" else "NIGHT"
				if not opp["deck"].is_empty():
					opp["banished"].append(opp["deck"].pop_back())
				add_log("🌙 Eclipse Kitsune: Flipped cycle to %s & banished top rival deck card!" % override_cycle)
				effect_toast.emit("Eclipse Kitsune", "Flipped cycle to %s & banished 1!" % override_cycle, "day" if override_cycle == "DAY" else "night")
				used_mode = "NIGHT"
			"SN-P1":
				var f_idx := _find_field_index(opp_key, func(c): return c["type"] == "Defense")
				if p["hand"].is_empty() or f_idx == -1:
					effect_toast.emit("Missing Cost/Target", "Needs 1 hand card and an enemy Defense card.", "warn")
					return false
				p["underworld"].append(p["hand"].pop_back())
				var foe: Dictionary = opp["field"][f_idx]
				send_card_to_underworld_or_partner(foe, f_idx, false)
				add_log("🌙 Solar Flare Vanguard: Destroyed %s!" % foe["name"])
				effect_toast.emit("Solar Flare Vanguard", "Destroyed %s!" % foe["name"], "night")
				used_mode = "NIGHT"
			"SN-P3":
				var f_idx := _find_field_index(opp_key, func(_c): return true)
				if f_idx == -1:
					return false
				opp["field"][f_idx]["effectsNegatedUntilTurn"] = turn
				add_log("🌙 Twilight Astrolabe: Negated %s until End Phase!" % opp["field"][f_idx]["name"])
				effect_toast.emit("Twilight Astrolabe", "Negated %s!" % opp["field"][f_idx]["name"], "night")
				used_mode = "NIGHT"

	if used_mode.is_empty():
		return false

	if used_mode == "DAY":
		card["usedDayEffectThisTurn"] = true
		effect_vfx.emit(player_key, slot_idx, "day")
	else:
		card["usedNightEffectThisTurn"] = true
		effect_vfx.emit(player_key, slot_idx, "night")

	clear_summon_undo_snapshot()
	state_changed.emit()
	return true


func _find_field_index(player_key: String, predicate: Callable) -> int:
	var field: Array = players[player_key]["field"]
	for i in range(5):
		if field[i] != null and predicate.call(field[i]):
			return i
	return -1


func enter_battle_phase() -> bool:
	if game_over or active_player != "PLAYER" or phase != "MAIN1":
		return false
	if turn == 1:
		effect_toast.emit("Turn 1 Protection", "The opening player cannot enter Battle Phase on Turn 1.", "warn")
		return false
	phase = "BATTLE"
	pending_summon = {}
	clear_summon_undo_snapshot()
	add_log("⚔️ Entered Battle Phase! Click your Attack cards to strike.")
	state_changed.emit()
	return true


func end_player_turn() -> void:
	if game_over or active_player != "PLAYER":
		return
	pending_summon = {}
	pending_attack_slot = -1
	clear_summon_undo_snapshot()
	_run_end_phase("PLAYER")
	if not game_over:
		_start_turn("AI", false)


func _run_end_phase(player_key: String) -> void:
	var p: Dictionary = players[player_key]
	for c in p["field"]:
		if c != null and c["id"] == "SN-12" and is_day_active_for(c) and c["position"] == "VERTICAL":
			c["position"] = "HORIZONTAL"
			add_log("☀️ Nocturne Gargoyle shifted to Horizontal Defense at End Phase.")


func can_card_attack(card: Dictionary) -> bool:
	if card.is_empty() or bool(card["attackedThisTurn"]):
		return false
	if card["position"] == "VERTICAL":
		return true
	if card["id"] == "SN-20" and is_night_active_for(card) and card["position"] == "HORIZONTAL":
		return true
	return false


func execute_attack(attacker_owner: String, attacker_slot: int, target_slot: int = -1) -> void:
	if game_over:
		return
	var atk_player: Dictionary = players[attacker_owner]
	var def_owner := get_opponent_key(attacker_owner)
	var def_player: Dictionary = players[def_owner]
	var attacker = atk_player["field"][attacker_slot]
	if attacker == null or not can_card_attack(attacker):
		return

	# Check taunt guards (SN-15 / SN-P2)
	var taunt_slot := _find_field_index(def_owner, func(c):
		return (c["id"] == "SN-15" and is_day_active_for(c) and c["position"] == "HORIZONTAL") or (c["id"] == "SN-P2" and is_day_active_for(c))
	)
	if taunt_slot != -1 and target_slot != taunt_slot:
		target_slot = taunt_slot

	attacker["attackedThisTurn"] = true
	var is_aethelgard_horiz: bool = attacker["id"] == "SN-20" and is_night_active_for(attacker) and attacker["position"] == "HORIZONTAL"

	# Direct attack if target_slot == -1
	if target_slot == -1:
		var atk_stats := get_effective_stats(attacker)
		var atk_val := int(atk_stats["def"]) if is_aethelgard_horiz else int(atk_stats["atk"])
		var direct_dmg := int(ceil(float(atk_val) / 2.0)) if is_aethelgard_horiz else atk_val
		add_log("⚔️ Direct Attack! %s dealt %d LP damage!" % [attacker["name"], direct_dmg])
		attack_vfx.emit(attacker_owner, attacker_slot, def_owner, 2)
		inflict_opponent_damage(def_owner, direct_dmg, "%s Direct Attack" % attacker["name"])
		state_changed.emit()
		return

	var target = def_player["field"][target_slot]
	if target == null:
		return
	var atk_stats := get_effective_stats(attacker, target)
	var def_stats := get_effective_stats(target, attacker)
	var atk_val := int(atk_stats["def"]) if is_aethelgard_horiz else int(atk_stats["atk"])
	attack_vfx.emit(attacker_owner, attacker_slot, def_owner, target_slot)

	if target["position"] == "VERTICAL":
		var diff := atk_val - int(def_stats["atk"])
		if diff > 0:
			var dmg := int(ceil(float(diff) / 2.0)) if is_aethelgard_horiz else diff
			send_card_to_underworld_or_partner(target, target_slot, true)
			add_log("⚔️ %s destroyed %s (%d LP damage)!" % [attacker["name"], target["name"], dmg])
			inflict_opponent_damage(def_owner, dmg, "%s Attack" % attacker["name"])
			_on_battle_destroy_bonus(attacker_owner, attacker, target)
		elif diff == 0:
			send_card_to_underworld_or_partner(target, target_slot, true)
			send_card_to_underworld_or_partner(attacker, attacker_slot, true)
			add_log("💥 Mutual destruction: %s & %s!" % [attacker["name"], target["name"]])
		else:
			var recoil := absi(diff)
			send_card_to_underworld_or_partner(attacker, attacker_slot, true)
			add_log("🛡️ Counter-clash! %s lost %d LP." % [attacker_owner, recoil])
			inflict_opponent_damage(attacker_owner, recoil, "%s Clash" % target["name"])
	else:
		var diff := atk_val - int(def_stats["def"])
		if diff > 0:
			var dmg := int(ceil(float(diff) / 2.0)) if is_aethelgard_horiz else diff
			send_card_to_underworld_or_partner(target, target_slot, true)
			add_log("⚔️ %s breached Defense %s (%d LP damage)!" % [attacker["name"], target["name"], dmg])
			inflict_opponent_damage(def_owner, dmg, "%s Breach" % attacker["name"])
			if attacker["id"] == "SN-05" and is_day_active_for(attacker):
				add_log("🔥 Helion Lancer (Day): 600 bonus burn damage!")
				inflict_opponent_damage(def_owner, 600, "Helion Lancer Burn")
			_on_battle_destroy_bonus(attacker_owner, attacker, target)
		elif diff < 0:
			var counter_dmg := int(ceil(float(absi(diff)) / 2.0))
			add_log("🛡️ Defense Wall held! %s took %d LP (50%% counter-damage)." % [attacker_owner, counter_dmg])
			inflict_opponent_damage(attacker_owner, counter_dmg, "%s Counter-Wall" % target["name"])
			if target["id"] == "SN-17" and is_night_active_for(target):
				inflict_opponent_damage(attacker_owner, 400, "Lunar Ironclad Burn")
			if target["id"] == "SN-32" and is_night_active_for(target):
				for _i in range(2):
					if not atk_player["deck"].is_empty():
						atk_player["underworld"].append(atk_player["deck"].pop_back())
				add_log("🌙 Astral Leviathan: Milled 2 cards from attacker deck!")
			if target["id"] == "SN-P2" and is_night_active_for(target):
				draw_card(def_owner, 1)
		else:
			add_log("🛡️ Stalemate against %s's Defense!" % target["name"])

	check_lp_victory()
	state_changed.emit()


func _on_battle_destroy_bonus(attacker_owner: String, attacker: Dictionary, _destroyed: Dictionary) -> void:
	var p: Dictionary = players[attacker_owner]
	var opp_key := get_opponent_key(attacker_owner)
	var opp: Dictionary = players[opp_key]
	if attacker["id"] == "SN-06" and is_night_active_for(attacker):
		for _i in range(2):
			if not opp["deck"].is_empty():
				opp["underworld"].append(opp["deck"].pop_back())
		add_log("🌙 Umbral Soulreaper: Milled 2 cards from rival deck!")
	if attacker["id"] == "SN-31" and is_night_active_for(attacker):
		var uw_idx := _find_underworld_index(attacker_owner, func(c): return int(c["level"]) <= 1)
		if uw_idx != -1:
			var ret: Dictionary = p["underworld"].pop_at(uw_idx)
			p["hand"].append(ret)
			add_log("🌙 Sol-Phoenix: Returned %s from Underworld!" % ret["name"])
	if attacker["id"] == "SN-P1" and is_day_active_for(attacker):
		inflict_opponent_damage(opp_key, 500, "Solar Flare Vanguard")


func _start_turn(player_key: String, is_first_turn: bool = false) -> void:
	if game_over:
		return
	active_player = player_key
	pending_summon = {}
	pending_attack_slot = -1
	clear_summon_undo_snapshot()

	if not is_first_turn:
		turn += 1
		var round_idx := floori(float(turn - 1) / 2.0)
		if round_idx % 2 == 0:
			base_cycle = chosen_start_cycle
		else:
			base_cycle = "NIGHT" if chosen_start_cycle == "DAY" else "DAY"
	override_cycle = ""

	var p: Dictionary = players[player_key]
	p["summonedTypesThisTurn"] = {"Attack": 0, "Defense": 0, "Support": 0}
	for c in p["field"]:
		if c != null:
			c["switchedPosThisTurn"] = false
			c["attackedThisTurn"] = false
			c["usedDayEffectThisTurn"] = false
			c["usedNightEffectThisTurn"] = false
			c["tempAtkMod"] = 0
			c["tempDefMod"] = 0
			c["overrideCycle"] = ""
			c["bypassCooldownThisTurn"] = false
			c["doublePartnerSacrifice"] = false

	if not is_first_turn:
		if not draw_card(player_key, 1):
			return
	else:
		add_log("🛡️ Turn 1 Protection: Opening player skips Turn 1 Draw & Battle Phase.")

	phase = "MAIN1"
	add_log("— Turn %d (%s %d/2) · %s Turn —" % [turn, get_global_cycle(), get_cycle_step(), "Your" if player_key == "PLAYER" else "AI Rival"])
	state_changed.emit()

	if player_key == "AI":
		_run_ai_turn(_match_generation)


func _run_ai_turn(gen_id: int) -> void:
	await get_tree().create_timer(0.65).timeout
	if game_over or gen_id != _match_generation or active_player != "AI":
		return

	var ai: Dictionary = players["AI"]
	# Try summoning Partner first if eligible
	if bool(ai["partnerInZone"]):
		var p_chk := can_summon_card("AI", ai["partner"])
		if bool(p_chk["ok"]):
			var p_pos := "HORIZONTAL" if ai["partner"]["type"] == "Defense" else "VERTICAL"
			execute_summon("AI", ai["partner"], "PARTNER", -1, p_pos, p_chk["eligibleSlots"].slice(0, int(p_chk["requiredCount"])))
			await get_tree().create_timer(0.45).timeout
			if game_over or gen_id != _match_generation:
				return

	# Summon highest-level playable cards from hand
	var indices := range(ai["hand"].size())
	indices.reverse()
	for i in indices:
		if i >= ai["hand"].size():
			continue
		var c: Dictionary = ai["hand"][i]
		var chk := can_summon_card("AI", c)
		if bool(chk["ok"]):
			var pos := "HORIZONTAL" if c["type"] == "Defense" else "VERTICAL"
			execute_summon("AI", c, "HAND", i, pos, chk["eligibleSlots"].slice(0, int(chk["requiredCount"])))
			await get_tree().create_timer(0.35).timeout
			if game_over or gen_id != _match_generation:
				return

	# Activate ready AI field effects
	for idx in range(5):
		var fcard = ai["field"][idx]
		if fcard != null and has_ready_field_effect(fcard):
			activate_field_effect("AI", idx)
			await get_tree().create_timer(0.3).timeout
			if game_over or gen_id != _match_generation:
				return

	if turn == 1:
		_run_end_phase("AI")
		if not game_over and gen_id == _match_generation:
			_start_turn("PLAYER", false)
		return

	# AI Battle Phase
	phase = "BATTLE"
	state_changed.emit()
	await get_tree().create_timer(0.35).timeout
	if game_over or gen_id != _match_generation:
		return

	for idx in range(5):
		var atk_card = ai["field"][idx]
		if atk_card == null or not can_card_attack(atk_card):
			continue
		var target_idx := -1
		var best_score := -99999
		var my_atk := int(get_effective_stats(atk_card)["atk"])
		for p_i in range(5):
			var foe = players["PLAYER"]["field"][p_i]
			if foe != null:
				var f_stats := get_effective_stats(foe, atk_card)
				var f_val := int(f_stats["atk"]) if foe["position"] == "VERTICAL" else int(f_stats["def"])
				var score := my_atk - f_val
				if score > best_score:
					best_score = score
					target_idx = p_i
		var has_player_cards := _find_field_index("PLAYER", func(_c): return true) != -1
		if not has_player_cards:
			execute_attack("AI", idx, -1)
		elif target_idx != -1 and best_score >= 0:
			execute_attack("AI", idx, target_idx)
		await get_tree().create_timer(0.45).timeout
		if game_over or gen_id != _match_generation:
			return

	_run_end_phase("AI")
	if not game_over and gen_id == _match_generation:
		_start_turn("PLAYER", false)
