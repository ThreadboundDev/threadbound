extends RefCounted

enum Rarity { COMMON, RARE, EPIC, LEGENDARY }

const RARITY_NAMES := ["Common", "Rare", "Epic", "Legendary"]
const RARITY_ODDS := [1.0, 0.27 / 0.87, 0.10 / 0.97, 0.03]
const REINFORCED_THREAD := &"reinforced_thread"
const QUICK_STITCH := &"quick_stitch"
const VITAL_THREAD := &"vital_thread"
const WEIGHTLESS_EDGE := &"weightless_edge"
const WOVEN_MOMENTUM := &"woven_momentum"

const WEAVES := {
	REINFORCED_THREAD: {"name": "Reinforced Thread", "rarity": Rarity.COMMON, "first": 0.05, "per_rank": 0.05, "effect": "attack damage"},
	QUICK_STITCH: {"name": "Quick Stitch", "rarity": Rarity.COMMON, "first": 0.08, "per_rank": 0.08, "effect": "attack speed"},
	VITAL_THREAD: {"name": "Vital Thread", "rarity": Rarity.COMMON, "first": 0.10, "per_rank": 0.10, "effect": "maximum health"},
	WEIGHTLESS_EDGE: {"name": "Weightless Edge", "rarity": Rarity.RARE, "first": 0.15, "per_rank": 0.10, "effect": "damage while airborne"},
	WOVEN_MOMENTUM: {"name": "Woven Momentum", "rarity": Rarity.EPIC, "first": 0.60, "per_rank": 0.30, "effect": "damage on your next enemy hit"},
}


static func bonus(id: StringName, rank: int) -> float:
	if rank < 1:
		return 0.0
	var weave: Dictionary = WEAVES[id]
	return weave.first + (rank - 1) * weave.per_rank


static func roll_offer(rng: RandomNumberGenerator) -> Array[StringName]:
	var offer: Array[StringName] = []
	for _slot in 3:
		for tier in range(Rarity.LEGENDARY, Rarity.COMMON - 1, -1):
			if tier != Rarity.COMMON and rng.randf() >= RARITY_ODDS[tier]:
				continue
			var candidates: Array[StringName] = []
			for id: StringName in WEAVES:
				if WEAVES[id].rarity == tier and id not in offer:
					candidates.append(id)
			if not candidates.is_empty():
				offer.append(candidates[rng.randi_range(0, candidates.size() - 1)])
				break
	return offer
