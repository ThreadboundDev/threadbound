class_name DamageData
extends Resource

@export var amount: int = 25
@export var knockback: Vector2 = Vector2.ZERO
@export var hitstun: float = 0.12
@export var hit_pause: float = 0.04
@export var screen_shake_strength: float = 0.0
@export var screen_shake_duration: float = 0.06
@export var use_receiver_screen_shake_fallback := true
@export var allow_friendly_fire := false
# Only direct melee hits recoil their source when popping traversal bulbs.
@export var is_melee := false
@export_storage var is_secondary := false
@export_storage var suppress_knockback := false
@export_storage var is_bleed := false
@export_storage var is_poison := false

var source: Node = null
var hit_position: Vector2 = Vector2.ZERO
var is_critical := false
var is_perfect_critical := false

func is_damage_over_time() -> bool:
	return is_bleed or is_poison

func duplicate_for_hit(hit_source: Node, position: Vector2) -> DamageData:
	var copy := duplicate(true) as DamageData
	copy.source = hit_source
	copy.hit_position = position
	return copy
