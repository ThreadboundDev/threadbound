extends RefCounted

enum Rarity { COMMON, RARE, EPIC, LEGENDARY }

const RARITY_NAMES := ["Common", "Rare", "Epic", "Legendary"]
const RARITY_COLORS := [Color("d0dbe2"), Color("8bd0fb"), Color("d3b2ff"), Color("f5cc82")]
const RARITY_ODDS := [1.0, 0.27 / 0.87, 0.10 / 0.97, 0.03]
const REINFORCED_THREAD := &"reinforced_thread"
const FOLLOW_THROUGH := &"follow_through"
const FIRST_AND_FINAL_CUT := &"first_and_final_cut"
const ECHO_STRIKE := &"echo_strike"
const LONG_EDGE := &"long_edge"
const TIPPER := &"tipper"
const DRAWN_EDGE := &"drawn_edge"
const BLADE_WAVE := &"blade_wave"
const QUICK_STITCH := &"quick_stitch"
const SWIFT_FORM := &"swift_form"
const ACCELERANDO := &"accelerando"
const UNBROKEN_CHAIN := &"unbroken_chain"
const SILKEN_STEP := &"silken_step"
const BOB_AND_WEAVE := &"bob_and_weave"
const SLIPSTREAM := &"slipstream"
const THREAD_THE_NEEDLE := &"thread_the_needle"
const HIGH_STITCH := &"high_stitch"
const LATE_LIFT := &"late_lift"
const SPARE_STEP := &"spare_step"
const OPEN_SKY := &"open_sky"
const LONG_STEP := &"long_step"
const QUICK_RESET := &"quick_reset"
const EVASIVE_STITCH := &"evasive_stitch"
const BREAKTHROUGH := &"breakthrough"
const CHARGED_THREAD := &"charged_thread"
const WIDE_WEAVE := &"wide_weave"
const OVERRUN := &"overrun"
const CROSS_STITCH := &"cross_stitch"
const STEADY_CURRENT := &"steady_current"
const DEEP_RESERVE := &"deep_reserve"
const EFFICIENT_STITCH := &"efficient_stitch"
const OPEN_SPOOL := &"open_spool"
const RISING_THREAD := &"rising_thread"
const STEADFAST := &"steadfast"
const SECOND_WIND := &"second_wind"
const OVERFLOW := &"overflow"
const DRAW_BLOOD := &"draw_blood"
const LINGERING_CUT := &"lingering_cut"
const OPEN_WOUND := &"open_wound"
const BLOOD_DEBT := &"blood_debt"
const BLEED_FOLLOWUPS: Array[StringName] = [LINGERING_CUT, OPEN_WOUND, BLOOD_DEBT]
const VENOM_THREAD := &"venom_thread"
const POTENT_STITCH := &"potent_stitch"
const CREEPING_VENOM := &"creeping_venom"
const VIOLET_WAKE := &"violet_wake"
const POISON_FOLLOWUPS: Array[StringName] = [POTENT_STITCH, CREEPING_VENOM, VIOLET_WAKE]
const VITAL_THREAD := &"vital_thread"
const REGROWTH := &"regrowth"
const SECOND_BREATH := &"second_breath"
const THE_LAST_THREAD := &"the_last_thread"
const WEIGHTLESS_EDGE := &"weightless_edge"
const WOVEN_MOMENTUM := &"woven_momentum"
const KEEN_STITCH := &"keen_stitch"
const SEVERING_EDGE := &"severing_edge"
const GATHERING_TEMPO := &"gathering_tempo"
const PERFECT_SEVERANCE := &"perfect_severance"
const CERTAIN_CUT := &"certain_cut"
const UNRAVELING := &"unraveling"
const TIGHT_WEAVE := &"tight_weave"
const STEADY_GUARD := &"steady_guard"
const STAYING_POWER := &"staying_power"
const IRON_WEAVE := &"iron_weave"
const MENDING_STITCH := &"mending_stitch"
const GUARDED_STEP := &"guarded_step"
const CRIT_TEST_WEAVES: Array[StringName] = [PERFECT_SEVERANCE, UNRAVELING, KEEN_STITCH]
const OVERCRIT_DAMAGE_BONUS := 1.0
const CRIT_DAMAGE_CAP := 2.50
const EMPOWERMENT_DURATION := 4.0
const EMPOWERMENT_COOLDOWN := 3.0
const TEMPO_DURATION := 4.0
const TEMPO_DURATION_PER_RANK := 0.5
const MENDING_ATTACKS := 4
const MENDING_COOLDOWN := 3.0
const FOLLOW_THROUGH_ATTACKS := 3
const FIRST_CUT_HEALTH := 0.8
const FINAL_CUT_HEALTH := 0.2
const ECHO_STRIKE_DELAY := 0.25
const TIP_START := 0.80
const DRAWN_EDGE_MAX_STACKS := 3
const BOB_AND_WEAVE_DURATION := 2.0
const SLIPSTREAM_WARMUP := 1.5
const SLIPSTREAM_STOP_GRACE := 0.5
const THREAD_THE_NEEDLE_RANGE := 150.0
const THREAD_THE_NEEDLE_DURATION := 1.5
const THREAD_THE_NEEDLE_ENEMY_COOLDOWN := 6.0
const REGROWTH_DELAY := 4.0
const SECOND_BREATH_THRESHOLD := 0.25
const SECOND_BREATH_COOLDOWN := 60.0
const THE_LAST_THREAD_COOLDOWN := 120.0
const BREAKTHROUGH_FOLLOWUP_WINDOW := 1.0
const OVERRUN_RADIUS := 180.0
const CROSS_STITCH_MARK_DURATION := 5.0
const CROSS_STITCH_HALF_WIDTH := 26.0
const OVERRUN_DELAY := 0.15
const CROSS_STITCH_DELAY := 0.30
const OPEN_SPOOL_DURATION := 3.0
const OPEN_SPOOL_COOLDOWN := 45.0
const STAYING_POWER_DURATION := 4.0
const IRON_WEAVE_DURATION := 3.0
const IRON_WEAVE_COOLDOWN := 15.0
const SECOND_WIND_WINDOW := 2.0
const SECOND_WIND_COOLDOWN := 3.0
const OVERFLOW_BONUS_STRENGTH := 0.50
const BLEED_BASE_TICKS := 4
# Each tick deals 1 / 400 of max HP, with a quarter-HP floor.
const BLEED_DAMAGE_UNITS_PER_HP := 400
const OPEN_WOUND_STACKS_PER_TIER := 5
const POISON_BASE_TICKS := 4
const POISON_BASE_TICK_DAMAGE := 1
const CREEPING_VENOM_RADIUS := 180.0
const VIOLET_WAKE_RADIUS := 144.0
const VIOLET_WAKE_DAMAGE_FRACTION := 0.50

const SET_STITCH := &"set_stitch"
const FOLLOW_THE_THREAD := &"follow_the_thread"
const RUNNING_STITCH := &"running_stitch"
const BACKSTITCH := &"backstitch"
const RUNNING_STITCH_WINDOW := 1.0

const WEAVES := {
	SET_STITCH: {
		"name": "Set Stitch", "rarity": Rarity.COMMON, "first": 0.10, "per_rank": 0.10,
		"effect": "damage on your next base attack after a skill hit",
		"icon": preload("res://Assets/UI/WeaveMenu/Icons/set_stitch.tres"),
	},
	FOLLOW_THE_THREAD: {
		"name": "Follow the Thread", "rarity": Rarity.RARE, "first": 0.20, "per_rank": 0.10,
		"effect": "damage on your next skill after a landed combo finisher",
		"icon": preload("res://Assets/UI/WeaveMenu/Icons/follow_the_thread.tres"),
	},
	RUNNING_STITCH: {
		"name": "Running Stitch", "rarity": Rarity.EPIC, "first": RUNNING_STITCH_WINDOW, "per_rank": 0.0, "max_rank": 1,
		"effect": "to resume your ground combo after a skill",
		"icon": preload("res://Assets/UI/WeaveMenu/Icons/running_stitch.tres"),
	},
	BACKSTITCH: {
		"name": "Backstitch", "rarity": Rarity.LEGENDARY, "first": 0.50, "per_rank": 0.0, "max_rank": 1,
		"effect": "of the skill hit dealt again by a finisher",
		"icon": preload("res://Assets/UI/WeaveMenu/Icons/backstitch.tres"),
	},
	REINFORCED_THREAD: {
		"name": "Reinforced Thread", "rarity": Rarity.COMMON, "first": 0.05, "per_rank": 0.05,
		"effect": "base attack damage", "icon": preload("res://Assets/UI/WeaveMenu/Icons/reinforced_thread.tres"),
	},
	FOLLOW_THROUGH: {
		"name": "Follow Through", "rarity": Rarity.RARE, "first": 0.40, "per_rank": 0.20,
		"effect": "base attack damage", "icon": preload("res://Assets/UI/WeaveMenu/Icons/follow_through.tres"),
	},
	FIRST_AND_FINAL_CUT: {
		"name": "First and Final Cut", "rarity": Rarity.EPIC, "first": 0.35, "per_rank": 0.10,
		"effect": "base attack damage", "icon": preload("res://Assets/UI/WeaveMenu/Icons/first_and_final_cut.tres"),
	},
	ECHO_STRIKE: {
		"name": "Echo Strike", "rarity": Rarity.LEGENDARY, "first": 0.40, "per_rank": 0.0, "max_rank": 1,
		"effect": "of the swing's base attack damage", "icon": preload("res://Assets/UI/WeaveMenu/Icons/echo_strike.tres"),
	},
	LONG_EDGE: {
		"name": "Long Edge", "rarity": Rarity.COMMON, "first": 0.08, "per_rank": 0.08, "max_rank": 5,
		"effect": "base attack reach", "icon": preload("res://Assets/UI/WeaveMenu/weave_icon_long_edge.png"),
	},
	TIPPER: {
		"name": "Tipper", "rarity": Rarity.RARE, "first": 0.20, "per_rank": 0.10, "max_rank": 4,
		"effect": "damage on tip hits", "icon": preload("res://Assets/UI/WeaveMenu/weave_icon_tipper.png"),
	},
	DRAWN_EDGE: {
		"name": "Drawn Edge", "rarity": Rarity.EPIC, "first": 0.08, "per_rank": 0.0, "max_rank": 1,
		"effect": "tip damage per consecutive tipped swing", "icon": preload("res://Assets/UI/WeaveMenu/weave_icon_drawn_edge.png"),
	},
	BLADE_WAVE: {
		"name": "Blade Wave", "rarity": Rarity.LEGENDARY, "first": 0.40, "per_rank": 0.0, "max_rank": 1,
		"effect": "of finisher damage as a blade wave", "icon": preload("res://Assets/UI/WeaveMenu/weave_icon_blade_wave.png"),
	},
	QUICK_STITCH: {
		"name": "Quick Stitch", "rarity": Rarity.COMMON, "first": 0.08, "per_rank": 0.08,
		"effect": "attack speed", "icon": preload("res://Assets/UI/WeaveMenu/Icons/quick_stitch.tres"),
	},
	VITAL_THREAD: {
		"name": "Vital Thread", "rarity": Rarity.COMMON, "first": 0.10, "per_rank": 0.10,
		"effect": "maximum health", "icon": preload("res://Assets/UI/WeaveMenu/Icons/vital_thread.tres"),
	},
	WEIGHTLESS_EDGE: {
		"name": "Weightless Edge", "rarity": Rarity.RARE, "first": 0.15, "per_rank": 0.10,
		"effect": "damage while airborne", "icon": preload("res://Assets/UI/WeaveMenu/Icons/weightless_edge.tres"),
	},
	WOVEN_MOMENTUM: {
		"name": "Woven Momentum", "rarity": Rarity.EPIC, "first": 0.60, "per_rank": 0.30,
		"effect": "damage on your next enemy hit", "icon": preload("res://Assets/UI/WeaveMenu/Icons/woven_momentum.tres"),
	},
	KEEN_STITCH: {
		"name": "Keen Stitch", "rarity": Rarity.COMMON, "first": 0.05, "per_rank": 0.05,
		"effect": "crit chance (percentage points)", "icon": preload("res://Assets/UI/WeaveMenu/Icons/keen_stitch.tres"),
	},
	SEVERING_EDGE: {
		"name": "Severing Edge", "rarity": Rarity.RARE, "first": 0.10, "per_rank": 0.10, "max_rank": 10,
		"effect": "crit damage multiplier", "icon": preload("res://Assets/UI/WeaveMenu/Icons/severing_edge.tres"),
	},
	GATHERING_TEMPO: {
		"name": "Gathering Tempo", "rarity": Rarity.RARE, "first": 0.15, "per_rank": 0.10,
		"effect": "attack speed after a crit", "icon": preload("res://Assets/UI/WeaveMenu/Icons/gathering_tempo.tres"),
	},
	PERFECT_SEVERANCE: {
		"name": "Perfect Severance", "rarity": Rarity.LEGENDARY, "first": 0.25, "per_rank": 0.0, "max_rank": 1,
		"effect": "crit chance and unlocks orange overcrits", "icon": preload("res://Assets/UI/WeaveMenu/Icons/perfect_severance.tres"),
	},
	CERTAIN_CUT: {
		"name": "Certain Cut", "rarity": Rarity.EPIC, "first": 0.20, "per_rank": 0.05, "max_rank": 5,
		"effect": "of the remaining gap to 100% crit chance closed on a non-crit", "icon": preload("res://Assets/UI/WeaveMenu/Icons/certain_cut.tres"),
	},
	UNRAVELING: {
		"name": "Unraveling", "rarity": Rarity.LEGENDARY, "first": 0.50, "per_rank": 0.25, "max_rank": 3,
		"effect": "chance to burst on crit", "icon": preload("res://Assets/UI/WeaveMenu/Icons/unraveling.tres"),
	},
	TIGHT_WEAVE: {
		"name": "Tight Weave", "rarity": Rarity.COMMON, "first": 10.0, "per_rank": 10.0,
		"effect": "Resistance", "icon": preload("res://Assets/UI/WeaveMenu/Icons/tight_weave.tres"),
	},
	STEADY_GUARD: {
		"name": "Steady Guard", "rarity": Rarity.RARE, "first": 12.0, "per_rank": -2.0, "max_rank": 4,
		"effect": "to recharge a full hit absorb", "icon": preload("res://Assets/UI/WeaveMenu/Icons/steady_guard.tres"),
	},
	STAYING_POWER: {
		"name": "Staying Power", "rarity": Rarity.EPIC, "first": 25.0, "per_rank": 10.0,
		"effect": "Resistance after taking damage", "icon": preload("res://Assets/UI/WeaveMenu/Icons/staying_power.tres"),
	},
	IRON_WEAVE: {
		"name": "Iron Weave", "rarity": Rarity.LEGENDARY, "first": 3.0, "per_rank": 0.0, "max_rank": 1,
		"effect": "of Brace on hit", "icon": preload("res://Assets/UI/WeaveMenu/Icons/iron_weave.tres"),
	},
	MENDING_STITCH: {
		"name": "Mending Stitch", "rarity": Rarity.RARE, "first": 0.015, "per_rank": 0.01,
		"effect": "of max HP restored", "icon": preload("res://Assets/UI/WeaveMenu/Icons/mending_stitch.tres"),
	},
	GUARDED_STEP: {
		"name": "Guarded Step", "rarity": Rarity.RARE, "first": 20.0, "per_rank": 10.0,
		"effect": "Resistance after a dash", "icon": preload("res://Assets/UI/WeaveMenu/Icons/guarded_step.tres"),
	},
	SWIFT_FORM: {
		"name": "Swift Form", "rarity": Rarity.RARE, "first": 0.15, "per_rank": 0.05, "max_rank": 5,
		"effect": "windup and recovery time", "icon": preload("res://Assets/UI/WeaveMenu/Icons/swift_form.tres"),
	},
	ACCELERANDO: {
		"name": "Accelerando", "rarity": Rarity.EPIC, "first": 0.20, "per_rank": 0.05, "max_rank": 5,
		"effect": "attack speed after each landed combo strike", "icon": preload("res://Assets/UI/WeaveMenu/Icons/accelerando.tres"),
	},
	UNBROKEN_CHAIN: {
		"name": "Unbroken Chain", "rarity": Rarity.LEGENDARY, "first": 0.0, "per_rank": 0.0, "max_rank": 1,
		"effect": "follow-up after a landed finisher", "icon": preload("res://Assets/UI/WeaveMenu/Icons/unbroken_chain.tres"),
	},
	SILKEN_STEP: {
		"name": "Silken Step", "rarity": Rarity.COMMON, "first": 0.05, "per_rank": 0.05,
		"effect": "move speed", "icon": preload("res://Assets/UI/WeaveMenu/Icons/silken_step.tres"),
	},
	BOB_AND_WEAVE: {
		"name": "Bob and Weave", "rarity": Rarity.RARE, "first": 0.15, "per_rank": 0.05,
		"effect": "move speed after a landed attack", "icon": preload("res://Assets/UI/WeaveMenu/Icons/bob_and_weave.tres"),
	},
	SLIPSTREAM: {
		"name": "Slipstream", "rarity": Rarity.EPIC, "first": 0.20, "per_rank": 0.05,
		"effect": "move speed while moving continuously", "icon": preload("res://Assets/UI/WeaveMenu/Icons/slipstream.tres"),
	},
	THREAD_THE_NEEDLE: {
		"name": "Thread the Needle", "rarity": Rarity.LEGENDARY, "first": 0.60, "per_rank": 0.0, "max_rank": 1,
		"effect": "move speed after moving close to an enemy", "icon": preload("res://Assets/UI/WeaveMenu/Icons/thread_the_needle.tres"),
	},
	REGROWTH: {
		"name": "Regrowth", "rarity": Rarity.RARE, "first": 0.01, "per_rank": 0.005,
		"effect": "of max HP restored per second", "icon": preload("res://Assets/UI/WeaveMenu/Icons/regrowth.tres"),
	},
	SECOND_BREATH: {
		"name": "Second Breath", "rarity": Rarity.EPIC, "first": 0.20, "per_rank": 0.05, "max_rank": 3,
		"effect": "of max HP restored in an emergency", "icon": preload("res://Assets/UI/WeaveMenu/Icons/second_breath.tres"),
	},
	THE_LAST_THREAD: {
		"name": "The Last Thread", "rarity": Rarity.LEGENDARY, "first": 0.30, "per_rank": 0.0, "max_rank": 1,
		"effect": "of max HP after surviving a fatal hit", "icon": preload("res://Assets/UI/WeaveMenu/Icons/the_last_thread.tres"),
	},
	HIGH_STITCH: {
		"name": "High Stitch", "rarity": Rarity.COMMON, "first": 0.10, "per_rank": 0.10,
		"effect": "ground jump height", "icon": preload("res://Assets/UI/WeaveMenu/Icons/high_stitch.tres"),
	},
	LATE_LIFT: {
		"name": "Late Lift", "rarity": Rarity.RARE, "first": 0.08, "per_rank": 0.02, "max_rank": 5,
		"effect": "to jump after leaving a ledge", "icon": preload("res://Assets/UI/WeaveMenu/Icons/late_lift.tres"),
	},
	SPARE_STEP: {
		"name": "Spare Step", "rarity": Rarity.EPIC, "first": 1.0, "per_rank": 1.0,
		"effect": "air jump capacity", "icon": preload("res://Assets/UI/WeaveMenu/Icons/spare_step.tres"),
	},
	OPEN_SKY: {
		"name": "Open Sky", "rarity": Rarity.LEGENDARY, "first": 1.0, "per_rank": 0.0, "max_rank": 1,
		"effect": "air jump restored per airborne hit", "icon": preload("res://Assets/UI/WeaveMenu/Icons/open_sky.tres"),
	},
	LONG_STEP: {
		"name": "Long Step", "rarity": Rarity.COMMON, "first": 0.10, "per_rank": 0.10,
		"effect": "roll distance", "icon": preload("res://Assets/UI/WeaveMenu/Icons/long_step.tres"),
	},
	QUICK_RESET: {
		"name": "Quick Reset", "rarity": Rarity.RARE, "first": 0.20, "per_rank": 0.05, "max_rank": 3,
		"effect": "roll cooldown", "icon": preload("res://Assets/UI/WeaveMenu/Icons/quick_reset.tres"),
	},
	EVASIVE_STITCH: {
		"name": "Evasive Stitch", "rarity": Rarity.EPIC, "first": 0.10, "per_rank": 0.02, "max_rank": 3,
		"effect": "roll invulnerability", "icon": preload("res://Assets/UI/WeaveMenu/Icons/evasive_stitch.tres"),
	},
	BREAKTHROUGH: {
		"name": "Breakthrough", "rarity": Rarity.LEGENDARY, "first": 1.0, "per_rank": 0.0, "max_rank": 1,
		"effect": "free follow-up roll after a dodge", "icon": preload("res://Assets/UI/WeaveMenu/Icons/breakthrough.tres"),
	},
	CHARGED_THREAD: {
		"name": "Charged Thread", "rarity": Rarity.COMMON, "first": 0.10, "per_rank": 0.10,
		"effect": "skill damage", "icon": preload("res://Assets/UI/WeaveMenu/Icons/charged_thread.tres"),
	},
	WIDE_WEAVE: {
		"name": "Wide Weave", "rarity": Rarity.RARE, "first": 0.25, "per_rank": 0.10,
		"effect": "skill damage to additional targets", "icon": preload("res://Assets/UI/WeaveMenu/Icons/wide_weave.tres"),
	},
	OVERRUN: {
		"name": "Overrun", "rarity": Rarity.EPIC, "first": 0.50, "per_rank": 0.10, "max_rank": 6,
		"effect": "of the killing hit can carry over", "icon": preload("res://Assets/UI/WeaveMenu/Icons/overrun.tres"),
	},
	CROSS_STITCH: {
		"name": "Cross Stitch", "rarity": Rarity.LEGENDARY, "first": 0.60, "per_rank": 0.0, "max_rank": 1,
		"effect": "of the next skill hit along the thread", "icon": preload("res://Assets/UI/WeaveMenu/Icons/cross_stitch.tres"),
	},
	STEADY_CURRENT: {
		"name": "Steady Current", "rarity": Rarity.COMMON, "first": 0.10, "per_rank": 0.10,
		"effect": "AP recharge rate", "icon": preload("res://Assets/UI/WeaveMenu/Icons/steady_current.tres"),
	},
	DEEP_RESERVE: {
		"name": "Deep Reserve", "rarity": Rarity.RARE, "first": 1.0, "per_rank": 1.0,
		"effect": "maximum AP", "icon": preload("res://Assets/UI/WeaveMenu/Icons/deep_reserve.tres"),
	},
	EFFICIENT_STITCH: {
		"name": "Efficient Stitch", "rarity": Rarity.EPIC, "first": 0.25, "per_rank": 0.25,
		"effect": "AP refund per paid action", "icon": preload("res://Assets/UI/WeaveMenu/Icons/efficient_stitch.tres"),
	},
	OPEN_SPOOL: {
		"name": "Open Spool", "rarity": Rarity.LEGENDARY, "first": 3.0, "per_rank": 0.0, "max_rank": 1,
		"effect": "of free AP actions", "icon": preload("res://Assets/UI/WeaveMenu/Icons/open_spool.tres"),
	},
	RISING_THREAD: {
		"name": "Rising Thread", "rarity": Rarity.COMMON, "first": 0.10, "per_rank": 0.10,
		"effect": "Momentum gain", "icon": preload("res://Assets/UI/WeaveMenu/Icons/rising_thread.tres"),
	},
	STEADFAST: {
		"name": "Steadfast", "rarity": Rarity.RARE, "first": 0.25, "per_rank": 0.10, "max_rank": 5,
		"effect": "Momentum lost when hit", "icon": preload("res://Assets/UI/WeaveMenu/Icons/steadfast.tres"),
	},
	SECOND_WIND: {
		"name": "Second Wind", "rarity": Rarity.EPIC, "first": 0.50, "per_rank": 0.10, "max_rank": 4,
		"effect": "of lost Momentum recovered", "icon": preload("res://Assets/UI/WeaveMenu/Icons/second_wind.tres"),
	},
	OVERFLOW: {
		"name": "Overflow", "rarity": Rarity.LEGENDARY, "first": 25.0, "per_rank": 0.0, "max_rank": 1,
		"effect": "Momentum and capacity on entering Flow", "icon": preload("res://Assets/UI/WeaveMenu/Icons/overflow.tres"),
	},
	DRAW_BLOOD: {
		"name": "Draw Blood", "rarity": Rarity.COMMON, "first": 0.10, "per_rank": 0.10, "max_rank": 10,
		"effect": "chance to apply Bleed", "icon": preload("res://Assets/UI/WeaveMenu/Icons/draw_blood.tres"),
	},
	LINGERING_CUT: {
		"name": "Lingering Cut", "rarity": Rarity.RARE, "first": 1.0, "per_rank": 1.0,
		"effect": "extra ticks per Bleed stack", "icon": preload("res://Assets/UI/WeaveMenu/Icons/lingering_cut.tres"),
	},
	OPEN_WOUND: {
		"name": "Open Wound", "rarity": Rarity.EPIC, "first": 1.0, "per_rank": 1.0,
		"effect": "base tick speed per five active Bleed stacks", "icon": preload("res://Assets/UI/WeaveMenu/Icons/open_wound.tres"),
	},
	BLOOD_DEBT: {
		"name": "Blood Debt", "rarity": Rarity.LEGENDARY, "first": 1.0, "per_rank": 0.0, "max_rank": 1,
		"effect": "when remaining Bleed damage is lethal", "icon": preload("res://Assets/UI/WeaveMenu/Icons/blood_debt.tres"),
	},
	VENOM_THREAD: {
		"name": "Venom Thread", "rarity": Rarity.COMMON, "first": 0.20, "per_rank": 0.20, "max_rank": 5,
		"effect": "chance to apply Poison", "icon": preload("res://Assets/UI/WeaveMenu/Icons/venom_thread.tres"),
	},
	POTENT_STITCH: {
		"name": "Potent Stitch", "rarity": Rarity.RARE, "first": 1.0, "per_rank": 1.0,
		"effect": "Poison damage per stack per tick", "icon": preload("res://Assets/UI/WeaveMenu/Icons/potent_stitch.tres"),
	},
	CREEPING_VENOM: {
		"name": "Creeping Venom", "rarity": Rarity.EPIC, "first": 0.25, "per_rank": 0.05, "max_rank": 6,
		"effect": "chance to spread a Poison stack", "icon": preload("res://Assets/UI/WeaveMenu/Icons/creeping_venom.tres"),
	},
	VIOLET_WAKE: {
		"name": "Violet Wake", "rarity": Rarity.LEGENDARY, "first": VIOLET_WAKE_DAMAGE_FRACTION, "per_rank": 0.0, "max_rank": 1,
		"effect": "of remaining Poison damage in an area", "icon": preload("res://Assets/UI/WeaveMenu/Icons/violet_wake.tres"),
	},
}


static func bonus(id: StringName, rank: int) -> float:
	if rank < 1:
		return 0.0
	var weave: Dictionary = WEAVES[id]
	return weave.first + (rank - 1) * weave.per_rank


static func poison_tick_damage(ranks: Dictionary) -> int:
	return POISON_BASE_TICK_DAMAGE + int(bonus(POTENT_STITCH, ranks.get(POTENT_STITCH, 0)))


static func bonus_text(id: StringName, rank: int) -> String:
	if id == RUNNING_STITCH:
		return "%.0fs" % RUNNING_STITCH_WINDOW
	if id in [LINGERING_CUT, POTENT_STITCH]:
		return "+%d" % int(bonus(id, rank))
	if id in [DRAW_BLOOD, VENOM_THREAD, CREEPING_VENOM, VIOLET_WAKE]:
		return "%d%%" % roundi(bonus(id, rank) * 100.0)
	if id == OPEN_WOUND:
		return "+%d×" % int(bonus(id, rank))
	if id == BLOOD_DEBT:
		return "Execute"
	if id == STEADFAST:
		return "−%d%%" % roundi(bonus(id, rank) * 100.0)
	if id == SECOND_WIND:
		return "%d%%" % roundi(bonus(id, rank) * 100.0)
	if id == OVERFLOW:
		return "+%d" % roundi(bonus(id, rank))
	if id in [STEADY_GUARD, IRON_WEAVE]:
		return "%ds" % int(bonus(id, rank))
	if id == STAYING_POWER:
		return "+%d" % roundi(bonus(id, rank))
	if id == DEEP_RESERVE:
		return "+%d" % roundi(bonus(id, rank))
	if id == EFFICIENT_STITCH:
		return "%.2f" % bonus(id, rank)
	if id == OPEN_SPOOL:
		return "%ds" % int(OPEN_SPOOL_DURATION)
	if id == SEVERING_EDGE:
		return "+%.2f×" % bonus(id, rank)
	if id in [CERTAIN_CUT, UNRAVELING, ECHO_STRIKE, OVERRUN, CROSS_STITCH, BLADE_WAVE, BACKSTITCH]:
		return "%d%%" % roundi(bonus(id, rank) * 100.0)
	if id in [TIGHT_WEAVE, GUARDED_STEP, SPARE_STEP, OPEN_SKY, BREAKTHROUGH]:
		return "+%d" % roundi(bonus(id, rank))
	if id in [LATE_LIFT, EVASIVE_STITCH]:
		return "+%.2fs" % bonus(id, rank)
	if id == QUICK_RESET:
		return "−%.2fs" % bonus(id, rank)
	if id in [MENDING_STITCH, REGROWTH]:
		return "%.1f%%" % (bonus(id, rank) * 100.0)
	if id in [SECOND_BREATH, THE_LAST_THREAD]:
		return "%d%%" % roundi(bonus(id, rank) * 100.0)
	if id == SWIFT_FORM:
		return "−%d%%" % roundi(bonus(id, rank) * 100.0)
	if id == UNBROKEN_CHAIN:
		return "Immediate"
	return "+%d%%" % roundi(bonus(id, rank) * 100.0)


static func tempo_duration(rank: int) -> float:
	return TEMPO_DURATION + (rank - 1) * TEMPO_DURATION_PER_RANK


static func guarded_step_duration(rank: int) -> float:
	return 2.5 + (rank - 1) * 0.5


static func unraveling_damage_multiplier(rank: int) -> float:
	return 0.75 + (rank - 1) * 0.25


static func unraveling_radius(rank: int) -> float:
	return 192.0 + (rank - 1) * 32.0


static func offer_detail_text(id: StringName, rank: int) -> String:
	if id in [DRAW_BLOOD, VENOM_THREAD]:
		return ""
	return activation_text(id, rank)


static func activation_text(id: StringName, rank: int) -> String:
	if id == RUNNING_STITCH:
		return "Land swing one or two, then cast once. A second cast clears the saved step."
	if id == BACKSTITCH:
		return "A skill marks its first target. Land a combo finisher on that enemy to break the mark."
	if id == DRAW_BLOOD:
		return "One roll per attack per target. Each stack deals 1% max HP (minimum 1 damage) over 4s at base."
	if id == LINGERING_CUT:
		return "Each extra tick deals 0.25% of the target's max HP, with a minimum of 0.25 HP."
	if id == OPEN_WOUND:
		return "More active stacks speed up every tick. Each stack keeps its total damage."
	if id == BLOOD_DEBT:
		return "The target dies immediately when its pending Bleed can finish it."
	if id == VENOM_THREAD:
		return "Direct hits can apply a stack. Each stack deals %d damage per second for %ds at base." % [POISON_BASE_TICK_DAMAGE, POISON_BASE_TICKS]
	if id == POTENT_STITCH:
		return "%d total Poison damage per stack per tick." % (POISON_BASE_TICK_DAMAGE + int(bonus(id, rank)))
	if id == CREEPING_VENOM:
		return "Rolls on a tick, up to once per enemy per second. Favors unpoisoned targets."
	if id == VIOLET_WAKE:
		return "Poisoned enemies leave a cloud on death. It deals at least one pulse and can chain."
	if id == SECOND_WIND:
		return "After taking a hit in Flow, attack within %ds to recover Momentum plus the normal gain. %ds cooldown." % [int(SECOND_WIND_WINDOW), int(SECOND_WIND_COOLDOWN)]
	if id == OVERFLOW:
		return "Above 100 Momentum, Flow bonuses are %d%% stronger." % roundi(OVERFLOW_BONUS_STRENGTH * 100.0)
	if id == STEADY_GUARD:
		return "Absorbs the entire next hit when charged."
	if id == STAYING_POWER:
		return "Lasts %ds. Each damaging hit refreshes it." % int(STAYING_POWER_DURATION)
	if id == IRON_WEAVE:
		return "Brace applies Resistance twice, including to the triggering hit. %ds cooldown." % int(IRON_WEAVE_COOLDOWN)
	if id == DEEP_RESERVE:
		return "New reserve points start charged and are spent first."
	if id == EFFICIENT_STITCH:
		return "Refunds up to the amount spent. Partial points carry over."
	if id == OPEN_SPOOL:
		return "Attempt a move you lack the AP for. %ds cooldown." % int(OPEN_SPOOL_COOLDOWN)
	if id == WIDE_WEAVE:
		return "Applies to enemies reached after the first target of a skill cast."
	if id == OVERRUN:
		return "A skill's excess killing damage jumps to an enemy within %d px, once per cast." % int(OVERRUN_RADIUS)
	if id == CROSS_STITCH:
		return "Land two skills within %ds to snap a damaging thread between their first hits." % int(CROSS_STITCH_MARK_DURATION)
	if id == LONG_STEP:
		return "Roll farther in the same amount of time."
	if id == EVASIVE_STITCH:
		return "Adds invulnerability at the end of the roll."
	if id == BREAKTHROUGH:
		return "Dodge an enemy attack with a paid roll. Use the free roll within %ss after that roll ends." % str(BREAKTHROUGH_FOLLOWUP_WINDOW).trim_suffix(".0")
	if id == HIGH_STITCH:
		return "Hold Jump for full height. Release early for a short hop."
	if id == SPARE_STEP:
		return "Each air jump costs the usual 1 AP."
	if id == OPEN_SKY:
		return "Each instance of damage you deal to an enemy while airborne restores one spent air jump."
	if id == REGROWTH:
		return "Starts after %ds without taking damage." % int(REGROWTH_DELAY)
	if id == SECOND_BREATH:
		return "A hit you survive drops you below %d%% HP. %ds cooldown." % [
			roundi(SECOND_BREATH_THRESHOLD * 100.0), int(SECOND_BREATH_COOLDOWN),
		]
	if id == THE_LAST_THREAD:
		return "Protects you from a fatal enemy hit. %ds cooldown." % int(THE_LAST_THREAD_COOLDOWN)
	if id == SILKEN_STEP:
		return "Applies to running, air movement, and swimming."
	if id == BOB_AND_WEAVE:
		return "Lasts %ss. Another direct hit refreshes it." % str(BOB_AND_WEAVE_DURATION).trim_suffix(".0")
	if id == SLIPSTREAM:
		return "Starts after %.1fs of movement. Wears off after %.1fs without it." % [SLIPSTREAM_WARMUP, SLIPSTREAM_STOP_GRACE]
	if id == THREAD_THE_NEEDLE:
		return "Lasts %.1fs. Pass another enemy to refresh it. Each enemy recharges in %ds." % [
			THREAD_THE_NEEDLE_DURATION, int(THREAD_THE_NEEDLE_ENEMY_COOLDOWN),
		]
	if id == SWIFT_FORM:
		return "Shortens the phases before and after a standard weapon swing's hit window."
	if id == ACCELERANDO:
		return "Land the opener to speed up swing two. Land both to give the finisher +%d%% before the speed cap." % roundi(bonus(id, rank) * 200.0)
	if id == UNBROKEN_CHAIN:
		return "Queue another attack to restart the combo when the hit window closes."
	if id == FOLLOW_THROUGH:
		return "Every third landed base attack."
	if id == FIRST_AND_FINAL_CUT:
		return "Against enemies at %d%% HP or higher, or %d%% HP or lower." % [
			roundi(FIRST_CUT_HEALTH * 100.0), roundi(FINAL_CUT_HEALTH * 100.0),
		]
	if id == ECHO_STRIKE:
		return "A landed weapon swing strikes again in place after %.2fs." % ECHO_STRIKE_DELAY
	if id == TIPPER:
		return "The outer 20% of a swing or Blade Wave counts as a tip."
	if id == DRAWN_EDGE:
		return "Up to 3 stacks. A swing without a tip hit resets the chain."
	if id == BLADE_WAVE:
		return "The third ground swing sends a wave. Its far end can tip and crit."
	if id == WOVEN_MOMENTUM:
		return "After a grapple, dash, or pogo. %ss window, %ss cooldown." % [
			str(EMPOWERMENT_DURATION).trim_suffix(".0"), str(EMPOWERMENT_COOLDOWN).trim_suffix(".0"),
		]
	if id == KEEN_STITCH:
		return "Crit chance caps at 100%, or 200% with Perfect Severance."
	if id == GATHERING_TEMPO:
		return "Lasts %ss. Another crit refreshes the timer." % str(tempo_duration(rank)).trim_suffix(".0")
	if id == PERFECT_SEVERANCE:
		return "Chance above 100% can overcrit for an extra 1.00× original damage."
	if id == CERTAIN_CUT:
		return "A crit resets the temporary bonus."
	if id == MENDING_STITCH:
		return "Every %d attacks that damage an enemy. %ds cooldown after healing." % [MENDING_ATTACKS, MENDING_COOLDOWN]
	if id == GUARDED_STEP:
		return "Lasts %ss. Another dash refreshes the timer." % str(guarded_step_duration(rank)).trim_suffix(".0")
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
	var eligible: Array[StringName] = []
	for id: StringName in WEAVES:
		if (id in BLEED_FOLLOWUPS and ranks.get(DRAW_BLOOD, 0) < 1) or (id in POISON_FOLLOWUPS and ranks.get(VENOM_THREAD, 0) < 1):
			continue
		if can_rank_up(id, ranks.get(id, 0)):
			eligible.append(id)
	for id in preferred:
		if id in eligible and id not in offer:
			offer.append(id)
	for _slot in range(offer.size(), 3):
		for tier in range(Rarity.LEGENDARY, Rarity.COMMON - 1, -1):
			if tier != Rarity.COMMON and rng.randf() >= RARITY_ODDS[tier]:
				continue
			var candidates: Array[StringName] = []
			for id in eligible:
				if WEAVES[id].rarity == tier and id not in offer:
					candidates.append(id)
			if not candidates.is_empty():
				offer.append(candidates[rng.randi_range(0, candidates.size() - 1)])
				break
	return offer
