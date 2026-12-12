extends RefCounted

enum Rarity { COMMON, RARE, EPIC, LEGENDARY }

const RARITY_NAMES := ["Common", "Rare", "Epic", "Legendary"]
const RARITY_COLORS := [Color("d0dbe2"), Color("8bd0fb"), Color("d3b2ff"), Color("f5cc82")]
const RARITY_ODDS := [1.0, 0.27 / 0.87, 0.10 / 0.97, 0.03]
const REINFORCED_THREAD := &"reinforced_thread"
const QUICK_STITCH := &"quick_stitch"
const VITAL_THREAD := &"vital_thread"
const WEIGHTLESS_EDGE := &"weightless_edge"
const WOVEN_MOMENTUM := &"woven_momentum"
const KEEN_STITCH := &"keen_stitch"
const SEVERING_EDGE := &"severing_edge"
const GATHERING_TEMPO := &"gathering_tempo"
const PERFECT_SEVERANCE := &"perfect_severance"
const UNRAVELING := &"unraveling"
const CRIT_TEST_WEAVES: Array[StringName] = [PERFECT_SEVERANCE, UNRAVELING, KEEN_STITCH]
const PERFECT_DAMAGE_MULTIPLIER := 2.0
const EMPOWERMENT_DURATION := 4.0
const EMPOWERMENT_COOLDOWN := 3.0
const TEMPO_DURATION := 4.0
const TEMPO_DURATION_PER_RANK := 0.5

const WEAVES := {
	REINFORCED_THREAD: {
		"name": "Reinforced Thread", "rarity": Rarity.COMMON, "first": 0.05, "per_rank": 0.05,
		"effect": "attack damage", "icon": preload("res://Assets/UI/WeaveMenu/weave_icon_attack.png"),
	},
	QUICK_STITCH: {
		"name": "Quick Stitch", "rarity": Rarity.COMMON, "first": 0.08, "per_rank": 0.08,
		"effect": "attack speed", "icon": preload("res://Assets/UI/WeaveMenu/weave_icon_skill_damage.png"),
	},
	VITAL_THREAD: {
		"name": "Vital Thread", "rarity": Rarity.COMMON, "first": 0.10, "per_rank": 0.10,
		"effect": "maximum health", "icon": preload("res://Assets/UI/WeaveMenu/weave_icon_health.png"),
	},
	WEIGHTLESS_EDGE: {
		"name": "Weightless Edge", "rarity": Rarity.RARE, "first": 0.15, "per_rank": 0.10,
		"effect": "damage while airborne", "icon": preload("res://Assets/UI/WeaveMenu/weave_icon_ap_recharge.png"),
	},
	WOVEN_MOMENTUM: {
		"name": "Woven Momentum", "rarity": Rarity.EPIC, "first": 0.60, "per_rank": 0.30,
		"effect": "damage on your next enemy hit", "icon": preload("res://Assets/UI/WeaveMenu/weave_icon_momentum.png"),
	},
	KEEN_STITCH: {
		"name": "Keen Stitch", "rarity": Rarity.COMMON, "first": 0.05, "per_rank": 0.05,
		"effect": "crit chance (percentage points)", "icon": preload("res://Assets/UI/WeaveMenu/weave_icon_attack.png"),
	},
	SEVERING_EDGE: {
		"name": "Severing Edge", "rarity": Rarity.COMMON, "first": 0.10, "per_rank": 0.10,
		"effect": "crit damage multiplier", "icon": preload("res://Assets/UI/WeaveMenu/weave_icon_skill_damage.png"),
	},
	GATHERING_TEMPO: {
		"name": "Gathering Tempo", "rarity": Rarity.RARE, "first": 0.15, "per_rank": 0.10,
		"effect": "attack speed after a crit", "icon": preload("res://Assets/UI/WeaveMenu/weave_icon_momentum.png"),
	},
	PERFECT_SEVERANCE: {
		"name": "Perfect Severance", "rarity": Rarity.EPIC, "first": 0.50, "per_rank": 0.50, "max_rank": 2,
		"effect": "chance to double crit damage", "icon": preload("res://Assets/UI/WeaveMenu/weave_icon_attack.png"),
	},
	UNRAVELING: {
		"name": "Unraveling", "rarity": Rarity.LEGENDARY, "first": 0.50, "per_rank": 0.25, "max_rank": 3,
		"effect": "chance to burst on crit", "icon": preload("res://Assets/UI/WeaveMenu/weave_icon_ap_recharge.png"),
	},
}


static func bonus(id: StringName, rank: int) -> float:
	if rank < 1:
		return 0.0
	var weave: Dictionary = WEAVES[id]
	return weave.first + (rank - 1) * weave.per_rank


static func bonus_text(id: StringName, rank: int) -> String:
	if id == SEVERING_EDGE:
		return "+%.2f×" % bonus(id, rank)
	if id == PERFECT_SEVERANCE or id == UNRAVELING:
		return "%d%%" % roundi(bonus(id, rank) * 100.0)
	return "+%d%%" % roundi(bonus(id, rank) * 100.0)


static func tempo_duration(rank: int) -> float:
	return TEMPO_DURATION + (rank - 1) * TEMPO_DURATION_PER_RANK


static func unraveling_damage_multiplier(rank: int) -> float:
	return 0.75 + (rank - 1) * 0.25


static func unraveling_radius(rank: int) -> float:
	return 192.0 + (rank - 1) * 32.0


static func activation_text(id: StringName, rank: int) -> String:
	if id == WOVEN_MOMENTUM:
		return "After a grapple, dash, or pogo. %ss window, %ss cooldown." % [
			str(EMPOWERMENT_DURATION).trim_suffix(".0"), str(EMPOWERMENT_COOLDOWN).trim_suffix(".0"),
		]
	if id == KEEN_STITCH:
		return "Total crit chance caps at 100%."
	if id == GATHERING_TEMPO:
		return "Lasts %ss. Another crit refreshes the timer." % str(tempo_duration(rank)).trim_suffix(".0")
	if id == PERFECT_SEVERANCE:
		return "Doubled crits show a red damage number."
	if id == UNRAVELING:
		return "Hits the original target and enemies within %d px for %d%% of pre-crit damage." % [
			unraveling_radius(rank), roundi(unraveling_damage_multiplier(rank) * 100.0),
		]
	return ""


static func can_rank_up(id: StringName, current_rank: int) -> bool:
	if not WEAVES.has(id):
		return false
	var max_rank: int = WEAVES[id].get("max_rank", 0)
	return max_rank == 0 or current_rank < max_rank


static func roll_offer(rng: RandomNumberGenerator, ranks: Dictionary = {}, preferred: Array[StringName] = []) -> Array[StringName]:
	var offer: Array[StringName] = []
	for id in preferred:
		if can_rank_up(id, ranks.get(id, 0)) and id not in offer:
			offer.append(id)
	for _slot in range(offer.size(), 3):
		for tier in range(Rarity.LEGENDARY, Rarity.COMMON - 1, -1):
			if tier != Rarity.COMMON and rng.randf() >= RARITY_ODDS[tier]:
				continue
			var candidates: Array[StringName] = []
			for id: StringName in WEAVES:
				if WEAVES[id].rarity == tier and id not in offer and can_rank_up(id, ranks.get(id, 0)):
					candidates.append(id)
			if not candidates.is_empty():
				offer.append(candidates[rng.randi_range(0, candidates.size() - 1)])
				break
	return offer
