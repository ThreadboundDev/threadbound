# Threadbound Roguelite Runs and Boss Rewards

*What-if design draft · December 8, 2026*

The Threadborne starts in the **Chamber of the First Weave**, takes a starting kit into one biome, and builds temporary power while exploring. A handcrafted boss encounter leads to an **Absorb or Spare** decision and a return to the Chamber. The reward is usable as soon as you earn it and becomes an optional part of your starting kit for future runs. The weapon, gear, and Pattern give the same Threadborne different ways to play.

## From Chamber to Boss and Back

1. **Chamber.** Pick a weapon, gear, and an optional Mask + Pattern from the pieces you own. Choose a biome door. The base kit can complete the route.
2. **Biome.** Use traversal and combat to decide how far to explore before heading to the boss. Earning a run level offers one of three Weaves that change how you use the kit you brought.
3. **Boss.** Enter a handcrafted room. Roaming spawns end at its threshold. The boss has its own encounter, followed by a quiet moment to choose Absorb or Spare.
4. **Return.** Keep the boss decision, story consequences, and earned equipment or Pattern. The temporary upgrades end with the run. If you fall before resolving the encounter, return to the Chamber and choose a loadout for another attempt.

## The Blue Reward

| Decision | At the Hermit | In future runs |
| --- | --- | --- |
| **Absorb** | Gain one Blue Thread. Spend it immediately to claim one piece of Blue gear, such as the spear or grapple gloves. Equip it at once, or hold the Thread and make the same choice in the Chamber. | The piece you claim joins your starting-kit options. The Thread pays for one item. You can equip that item repeatedly. |
| **Spare** | The Hermit offers his one Mask + Pattern. You receive it and can equip it immediately. Give it a useful effect with the base kit, such as earning Momentum when you carry a clean grapple release into an aerial hit. | The Pattern joins your starting-kit options. A later encounter with the Hermit can acknowledge the decision. |

Award **the Blue Thread on Absorb** and reserve the **Mask + Pattern for Spare**. Keeping the choice rewards distinct lets us see whether the Pattern is as appealing as a new weapon. Give both routes access to the boss's signature Weave through the victory itself.

Let the player preview what both rewards do before choosing. A Blue spear should offer a distinct way to fight at reach. The Hermit Pattern should offer a distinct way to play with a kit you already like. The Pattern's effect is a draft for this reward. The current Hermit mask concept scales with Blue armor, so its Base-kit behavior needs a decision before it can serve a Spare route. [Mask + Pattern](pattern_system.md)

## Temporary Power and Starting Gear

Take the Blue spear into a run for its reach. Draft an upgrade mid-run so a grapple release makes its next aerial attack sweep a wider arc. When you return, you can choose the spear again from your starting kit. You can draft into that aerial build again if the upgrade comes up. The combination is the point of the run. Owning the spear gives you a reliable place to start.

Keep that distinction clear in the reward screen. A **piece of gear or a Pattern** can be equipped now and selected again in the Chamber. A **Weave** changes the current run. Discovering Weaves could expand the future draft pool if that turns out to be worth tracking. Start with a small shared pool so we can judge the choices themselves.

## Boss Drops and Discoveries

Test one signature Weave tied to a specific boss. The victory makes it available on both Absorb and Spare, and the boss's identity determines the effect. For the Hermit, try a Weave that leaves a brief slowing wake behind a dash, so the base kit can use it to make space. With more signature Weaves, a boss could draw from a small table of its own. Each Weave can still have a regular rarity. *Risk of Rain 2* gives the Stone Titan a signature drop in the Titanic Knurl. [Risk of Rain 2 boss items](https://riskofrain2.fandom.com/wiki/Items)

- **If the run continues**, award the signature Weave after the fight so the player can build around it in later areas.
- **If the fight ends the run**, record a guaranteed first-clear discovery that makes the Weave eligible for a future themed encounter reward. For the Blue test, a later Blue side event could offer the Hermit's discovered Weave while there is still time to use it. Keep the discovery separate from the Blue Thread or Pattern and show what the player earned for future runs. Decide whether discovery persists across fresh story journeys alongside the starting-kit collection.

## EXP Across Areas

Keep one EXP gauge for the run. Enemies grant EXP, and reaching the next threshold opens a choice of three Weaves. Carry earned ranks, unspent EXP, and the next threshold across areas of the same run. The Chamber starts a new run with a fresh gauge. Blue Shore's current 8 EXP starting cost and +2 per earned pick are starting values for a single arena. Tune costs against the length and difficulty of a route once several encounters can be played in sequence.

Give deeper areas stronger encounters and higher base EXP payouts. Set that baseline by how far the player is into the run, so a biome can serve as an opening area when chosen first. Enemy roles and outlines still add to the payout. Keep the pressure clock running across the route and keep its EXP bonus modest. A safe early room should remain useful for finishing a bar or recovering from a hard pull. Advancing should usually offer more EXP per minute because it brings fresh encounters and occasional one-time rewards when an area is completed.

For the first route test, give the player an opening area, a tougher second area, and an authored boss room. Aim for one or two earned Weaves through ordinary play before the second area. Compare a direct run, a run that explores both areas, and a run that stays in the opening area for the same amount of time. Track EXP per minute, time between picks, and how many Weaves each route brings into the boss. Tune the payouts if the tougher area's longer fights cancel out the extra EXP, or if the shortest route leaves the player without enough power to keep fighting.

Start with a one-time EXP award for a mid-run boss or an authored area objective. If that earns a Weave, present the choice in the quiet beat after the encounter. Test the EXP pacing before adding signature drops. Treasure chests or a vendor can come later as optional ways to spend run currency on supplies, a reroll, or a targeted upgrade.

Use *Vampire Survivors* as a reference for when to offer the choice, *Risk of Rain* for how repeated pickups compound, and *Gunfire Reborn* for upgrades that develop a particular attack and for rewarding a completed encounter. [Vampire Survivors level-ups](https://apps.apple.com/ba/ipad/story/id1743442113) · [Risk of Rain 2 item stacking](https://riskofrain2.wiki.gg/wiki/Item_Stacking) · [Gunfire Reborn Ascensions](https://gunfirereborn.fandom.com/wiki/Ascensions)

### Blue Shore pacing baseline

Model the 1× director as continuous arrivals at `60 / (1.4 + 38 / (minutes + 10))` per minute. Weight the four enemy roles 6:3:2:1 and apply the actual top-down elite rolls. Each kill earns its role's base EXP, its tier, and one extra EXP per ten spawn minutes up to +3. Convert 35%, 55%, or 75% of the scheduled arrivals into credited kills to bracket different kill speeds, missed spawns, and enemies left behind. The model excludes boss rewards, debug picks, and time spent with the pressure clock paused. The actual cap and available spawn lanes can reduce arrivals.

The cost of pick `n` is `8 + 2 × (n − 1)`, so `n` picks require `n × (n + 7)` total EXP. The steady case uses 55% kill conversion. Its EXP/min is the rate at that point in the run, including any clock bonus just unlocked at the breakpoint.

| Minute | Steady EXP/min | Steady cumulative EXP | Earned picks at 35% | Earned picks at 55% | Earned picks at 75% |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 5 | 28 | 111 | 5 | 7 | 9 |
| 10 | 50 | 282 | 10 | 13 | 16 |
| 20 | 85 | 908 | 20 | 26 | 31 |
| 30 | 113 | 1,832 | 30 | 39 | 46 |
| 40 | 123 | 3,013 | 40 | 51 | 60 |
| 50 | 131 | 4,282 | 48 | 62 | 72 |
| 60 | 137 | 5,618 | 56 | 71 | 84 |

Treat roughly one earned pick per late-run minute as the initial steady target. At 50 minutes the model expects 29.5 arrivals per minute, 16.2 credited kills, and 8.0 EXP per credited kill. After pick 62, the next pick costs 132 EXP. Track credited kills and picks at each breakpoint in ordinary play to calibrate the 55% assumption.

In 400 seeded runs for each of two pick priorities using the real offer pool, the 62-pick attack draft had a median of 9 Reinforced Thread ranks (+45% base attack damage) and a 90th percentile of 12 (+60%). The poison-focused draft had a median of Venom Thread V and Potent Stitch II. Its median Violet Wake rank was zero. A focused build should be strong by minute 50 even when its Legendary has yet to appear.

For the first HP pass, add another 1.5 percentage points of base HP per minute after 20:00 to the existing clock growth. At minute 50 this raises clock HP from 2.75× to 3.20× before the elite multiplier. A red Tensioner goes from 1,144 to 1,331 HP. Use the modeled 48-, 62-, and 72-pick builds to check how often normal mobs fall to an opener or short sequence and how long red heavies keep pressure on the player. Revisit base attack scaling after comparing those builds on the same clock and route.

In a controlled 50-minute comparison with a representative 62-pick attack draft, the unoutlined Threadling went from a median of 4 landed reference strikes to 5. The red Tensioner went from 22 to 25. The check uses 25-damage weapon hits and applies the run's direct-hit and crit effects. Skills, damage-over-time ticks, and time spent chasing a target belong in the live pacing test. The automated 62-pick playtest hit a retry with each HP curve. Measure the 55% kill conversion with human play before raising HP again.

## Optional Area Events

Make the way to the boss legible early and keep it open. Each optional event should have a visible reward and a readable commitment. With the pressure clock active, a player who is close to a Weave might take a short detour for EXP. A player who's already strong enough for the boss can head there while the fight is still manageable. Completing the event pays once per area per run.

For a Red Biome test, the proposed Prince asks the Threadborne to defend a shelter while people escape through the ash. The fight shows what he's trying to save while the Monarch seeks a worthy opponent. Start with one short encounter and show its EXP payout up front. A first completion could also discover a thematic utility Weave for later offers. Repeat completions still pay EXP. Other versions, such as reopening a route through the ash, can wait until the original detour is worth taking on a replay.

Offer a short conversation when the player chooses to approach the Prince for the first time. If the conversation pauses play, pause the pressure clock with it and start the defense after it closes. On repeat visits, use a brief line during play and keep the objective and reward readable. If dialogue gets a visibility setting later, keep those gameplay prompts visible.

Compare going straight to the Monarch with helping the Prince first using the same starting kit. Record time spent, whether the event earned a Weave before the fight, and how often each route gets past the boss. The event works if the player has a reason to take it on one run and pass it by on another.

## Combat Tempo and Loadout Upgrades

Give basic attacks a quick contact and a short recovery. Preserve horizontal steering so the player can jump past one enemy, hit another, and choose where to land. Reserve larger effects and committed movement for abilities with a clear job against a crowd. The December 10 Blue Shore playtest uses faster existing ground and air animations to test input response before choosing a shorter basic attack kit.

The starting loadout defines the playstyle. The weapon supplies basic attacks and weapon-specific upgrades. Equipment retains its traversal and utility abilities, and the Mask + Pattern can reward a behavior or combination. Spells can supply a separate source of crowd control. Which slot grants them remains open.

- A sword draft could add a traveling sword wave. Its reach and speed can change how you use the sword against a row of enemies.
- A staff draft could add a spin that covers both sides or augments an existing spin. Its radius and active time can change when you use it to make space.
- Spinning Slash needs separate knobs for damage, cooldown, movement speed, maximum travel distance, and the hitbox's radius or width. Travel distance determines where the Threadborne ends up. Hitbox range determines what the swing reaches during that movement. Test windup and recovery separately to preserve the timing of the input.

## Cascading Rarity Rolls

Generate each of the three run upgrade offers with a cascading roll. Check the highest rarity first. On a miss, roll the next tier, and continue down to the common pool if needed. Once a tier hits, draw one eligible upgrade from that tier. Adding a common upgrade changes which common upgrade appears while preserving the configured chance of a higher tier. [Making an RPG with Loot? Let me save you some time.](https://www.youtube.com/watch?v=HEsdTuOt-Vk&t=124s)

For the first Blue Shore test, filter the pool to Weaves the current loadout can use and exclude Weaves already offered on that screen. A tier with no eligible choices passes the offer to the next tier. Keep enough shared Weaves in the first test pool to fill all three slots. Check whether all three offers are usable, whether the choices lead to different ways of fighting, and whether adding a common Weave leaves the higher-tier roll rates steady.

The proposed per-offer distribution for ordinary level-ups is **60% Common, 27% Rare, 10% Epic, and 3% Legendary** when every tier has eligible Weaves. To produce those rates with the cascade, roll Legendary at 3%, Epic at about 10.31% after a Legendary miss, and Rare at about 31.03% after both miss. Common fills the remaining offers. Three independent rolls would show at least one Legendary about 8.7% of the time, before the eligibility and duplicate rules apply. Bosses, hidden rewards, and milestones can have their own profiles if the playtest calls for them.

## Universal Weaves

Run upgrades are called **Weaves**. **Choose a Weave** is the reward prompt, and **path** describes a family of related Weaves.

Weaves change how the Threadborne fights during a run. Common Weaves improve a stat, Rare Weaves reward a situation or action, Epic Weaves reshape an existing mechanic, and Legendary Weaves introduce a new effect. Each rarity is available on its own. The first two batches are universal so the starting kit can support a full build on any story route, including a run that spares every Thread Master.

Future equipment-specific Weaves enter the offer pool through the exact item currently equipped. Ranks earned for an item become dormant when it is swapped out and resume if it is re-equipped during the same run. Universal ranks stay active through swaps. Rarity colors can appear in the offer UI while the world retains its established use of color.

### Six-category foundation

The foundation has 24 Weaves, one of each rarity in each category. Every Weave works on its own and grants a benefit within its category. The effects below are rank I tuning proposals. The playtest catalog lists the current in-game tuning. [Current Blue Shore Weave catalog](../../Src/Tests/Roguelite/README.md#current-weave-catalog)

| Category | Common | Rare | Epic | Legendary |
| --- | --- | --- | --- | --- |
| Attack | **Reinforced Thread** adds 5% base attack damage. | **Follow Through** adds 40% base attack damage to every third attack that lands. | **First and Final Cut** adds 35% base attack damage against enemies at 80% health or higher, or at 20% or lower. | **Echo Strike** replays a landed weapon swing as a translucent copy of the equipped character. Its hit lands 0.25 seconds later in the original area for 40% of the swing's base attack damage. |
| Attack Speed | **Quick Stitch** adds 8% attack speed. | **Swift Form** shortens standard attack windup and recovery by 15%. | **Accelerando** speeds up swing two by 20% if the opener lands. Landing both speeds up the finisher by 40%. | **Unbroken Chain** lets a landed finisher chain into a queued opener when its hit window closes. |
| Resistance | **Tight Weave** adds 10 Resistance. | **Steady Guard** absorbs the next hit and recharges in 12 seconds, down to 6 seconds at rank IV. | **Staying Power** adds 25 Resistance for 4 seconds after taking damage. A new hit refreshes the timer. | **Iron Weave** activates Brace for 3 seconds on hit and applies Resistance twice, including to the triggering hit. Recharges in 15 seconds. |
| Crit | **Keen Stitch** adds 5 percentage points of crit chance. | **Severing Edge** adds 0.10× to the crit multiplier, up to 2.50×. | **Certain Cut** closes 20% of the remaining gap to 100% chance on each landed non-crit. Crits reset it. | **Perfect Severance** adds 25 percentage points of crit chance. Excess chance above 100% gives orange overcrits that add 1.00× of the original hit, up to 3.50× total damage at 2.50× normal crit damage. Overcrit chance caps at 100%. |
| Move Speed | **Silken Step** adds 5% movement speed per rank on land, in the air, and while swimming. | **Bob and Weave** grants 15% movement speed for 2 seconds after a landed attack. Each landed attack refreshes the duration. | **Slipstream** grants 20% movement speed after moving for 1.5 seconds. It wears off after 0.5 seconds without movement. | **Thread the Needle** grants 60% movement speed for 1.5 seconds when you move within 150 px of a living enemy. A different enemy can refresh the burst. Each enemy has its own 6-second cooldown. |
| Life | **Vital Thread** adds 10% max HP and preserves the current health percentage. | **Regrowth** restores 1% max HP per second after 4 seconds without taking damage. | **Second Breath** restores 20% max HP when a surviving hit drops you below 25% health. It can trigger once every 60 seconds. | **The Last Thread** saves you from a fatal combat hit and restores you to 30% max HP once every 120 seconds. |

Severing Edge moves into the Rare Crit slot. Gathering Tempo, Guarded Step, Mending Stitch, Weightless Edge, Woven Momentum, and Unraveling fit the later hybrid pool. They connect crits to speed or crowd damage, attacks to healing, or movement to Resistance or damage.

- **Attack** uses base attack damage for standard weapon attacks. Damaging specials have a separate Skill Damage path. Follow Through counts each landed swing once and adds 20 percentage points per extra rank. First and Final Cut checks the enemy's health before the hit and adds 10 percentage points per extra rank. Echo Strike has one rank and uses damage before conditional bonuses and crits, including Reinforced Thread.
- **Attack Speed** keeps the animation pose and combat phase together. Quick Stitch and Accelerando combine before the cap. Swift Form cuts windup and recovery. In Blue Shore, a full ground swing retains at least 250 ms and a retimed hit window retains at least 50 ms. Unbroken Chain can release a finisher from recovery after contact ends and at least 170 ms have elapsed for the next input.
- **Move Speed** scales ordinary running, horizontal air movement, and swimming. Active Move Speed bonuses add together. Bob and Weave and Slipstream each gain 5 percentage points per extra rank. Thread the Needle has one rank. Jump and Dash have their own drafts. Grapple augments are deferred to the equipment-specific pass.
- **Life** changes health capacity, recovery, and rescue from fatal enemy damage. Regrowth gains 0.5 percentage points of max HP healed per second per extra rank. Second Breath gains 5 percentage points of max HP healed per rank, up to 30% at rank III. The Last Thread has one rank. The two emergency cooldowns start when their effects trigger.
- **Resistance** has no points cap. Demo 2.0 uses `Resistance / (Resistance + 100)` for passive damage reduction. Add base and active run bonuses before calculating reduction. For ordinary hits, each 10 Resistance adds 10% of max HP to effective health before rounding and the one-damage minimum. Staying Power adds 10 more Resistance per rank. Iron Weave has one rank.

### Jump Weaves draft

| Rarity | Weave | Rank I proposal |
| --- | --- | --- |
| Common | **High Stitch** | Grounded jumps reach 10% higher when held. Releasing Jump early still gives a short hop. |
| Rare | **Late Lift** | Adds 0.08 seconds to the window for a ground jump after leaving a ledge, increasing it from 0.10 to 0.18 seconds in Blue Shore. |
| Epic | **Spare Step** | Adds one air jump between landings per rank. |
| Legendary | **Open Sky** | Each instance of damage you deal to an enemy while airborne restores one spent air jump, up to your current capacity. |

Air jumps use their usual 1 AP. Spare Step increases the number of jumps available, and Open Sky lets a player sustain airtime by following jumps with damaging hits. Extra High Stitch ranks add 10 percentage points of jump height. Late Lift adds 0.02 seconds per extra rank through rank V. Open Sky has one rank.

### Dash Weaves draft

Blue Shore uses a 1.00-second roll cooldown from the start of the roll. The ground roll lasts 0.46 seconds, travels about 317 px at base speed, and has 0.06 seconds of base grace before Momentum bonuses. Rolls travel through enemies during protection. If the player is still overlapping an enemy when protection ends, resolve one normal contact hit and push the player to a clear side when possible. Tune a distinct air dash before drafting air-dash Weaves.

| Rarity | Weave | Rank I proposal |
| --- | --- | --- |
| Common | **Long Step** | Roll 10% farther in the same amount of time. |
| Rare | **Quick Reset** | Shaves 0.20 seconds off the base cooldown, bringing it to 0.80 seconds. |
| Epic | **Evasive Stitch** | Extends roll invulnerability by 0.10 seconds at the end of the roll. |
| Legendary | **Breakthrough** | Dodge an enemy attack with a paid roll to earn one free follow-up roll in either direction. The follow-up can start as soon as the first roll ends and expires after 1 second. Only paid rolls earn a follow-up. |

Extra Long Step ranks add 10 percentage points of distance. Quick Reset subtracts another 0.05 seconds per rank through rank III. Evasive Stitch adds another 0.02 seconds of invulnerability per rank through rank III. Breakthrough has one rank, and its free roll uses the original paid roll's cooldown. Guarded Step stays in the hybrid pool because it grants a separate Resistance buff.

### AP Weaves draft

Blue Shore starts with six AP. Spent points normally recharge in parallel, with a base time of 10 seconds per point. An air jump or paid roll spends 1 AP. The neutral special spends 2 AP.

| Rarity | Weave | Rank I proposal |
| --- | --- | --- |
| Common | **Steady Current** | +10% AP recharge rate per rank. |
| Rare | **Deep Reserve** | +1 maximum AP per rank. Each new point starts charged. |
| Epic | **Efficient Stitch** | Each paid action refunds 0.25 AP per rank, up to what that action cost. Fractional refunds carry forward and restore an AP point when they add up to a whole one. |
| Legendary | **Open Spool** | Attempt an action you lack the AP to pay for. The action goes through and AP costs drop to zero for 3 seconds. Recharges in 45 seconds. |

Keep the six existing HUD pips. Show charged reserve AP and total reserve capacity beside them, such as `+1/2`. Spend reserve AP first. At rank IV, Efficient Stitch refunds one whole AP per paid action. Higher ranks keep lowering the cost of multi-AP actions, up to the amount spent. Open Spool actions cost zero and generate zero refund credit.

### Skill Damage Weaves draft

The neutral smash and forward Spinning Slash are the first skills to use this path in Blue Shore. Other damaging skills can use the same Weaves as they come online.

| Rarity | Weave | Rank I proposal |
| --- | --- | --- |
| Common | **Charged Thread** | +10% Skill Damage per rank. |
| Rare | **Wide Weave** | Enemies after the first unique target hit by the same skill cast take 25% more skill damage from that cast. |
| Epic | **Overrun** | When a skill overkills an enemy, send the excess damage to the nearest living enemy within 180 px of the defeated enemy. The transfer is capped at 50% of the killing hit and can trigger once per cast. |
| Legendary | **Cross Stitch** | The first hit of a skill cast marks its impact location for 5 seconds. If another skill lands before it fades, a damaging thread snaps between the two impact points. Enemies it touches take 60% of the new skill's first hit damage. The new impact becomes the mark for the next cast. |

Damage from Overrun and Cross Stitch is secondary. Direct skill hits start these effects. Extra Wide Weave ranks add 10 percentage points of damage. Extra Overrun ranks raise its transfer cap by 10 percentage points through rank VI. Cross Stitch has one rank. Bleed belongs to the neutral Weave pool.

### Base attack reach

| Rarity | Weave | Effect | Max rank |
| --- | --- | --- | --- |
| Common | **Long Edge** | +8% on all base swings | V |
| Rare | **Tipper** | +20% tip damage at rank I, then +10 percentage points per rank | IV |
| Epic | **Drawn Edge** | +8 percentage points of tip damage per consecutive tipped swing, up to three stacks. The bonus starts on the next swing. | I |
| Legendary | **Blade Wave** | The third ground swing sends a short wave for 40% of its base damage. Its far end can tip and the wave can crit. | I |

Long Edge extends the melee shape and trail together. Tipper applies to the outer 20% of the swing or the last 20% of Blade Wave's range. A base swing advances Drawn Edge once when any tip connects and resets it when the swing finishes without a tip. Blade Wave stops at the first eligible enemy and skips targets the same swing already hit. Its tips qualify for Tipper and Drawn Edge. For a future skill-range test, try **Widened Stitch** at +8% skill radius per rank, up to +32%.

### Sword-and-board special proposals

#### Up + Special · Rising Slash

- Start with the sword low beside the front knee. Sweep it underhand up past the chest and overhead, with the player's takeoff tied to the start of the rising swing. The hit follows the blade's arc in front and overhead as the player rises. Keep a little horizontal steering so the move can catch a flyer and lead into a normal aerial attack.
- Launch from the ground or in midair. Aim for an apex **1.5 times the unmodified ground jump height above the cast position**. Use the same takeoff speed in either case so starting during a jump or fall gives a predictable lift. A cast spends the special's one use until the next landing, including when the special itself starts the airtime. Regular air jumps remain available.

#### Down + Special · Shield Plant

- Start with a **2-second timer and one full frontal block per cast**. Plant the shield in the cast direction. The first frontal hit that would deal HP damage is fully blocked. Hits from behind and subsequent hits deal damage normally.
- Charge the shield by the HP damage it prevented after other mitigation, up to **100% of base attack damage**, including base attack bonuses such as Reinforced Thread. With 25 base attack damage, blocking a 40-damage hit prevents all 40 and fills the shield for a 25-damage blast at maximum size.
- Automatically start the forward blast as soon as the charge is full or the original timer expires, whichever happens first. A smaller hit leaves a partial charge and lets the player move again while the timer runs. A shield that absorbed nothing ends quietly.
- Scale the blast's damage, reach, and width with the stored charge. Match the hit area to the visible burst, from a compact blast at low charge to its full size at the cap. The blast deals the stored charge without crit or skill-damage multipliers. Every non-boss enemy hit is pushed away from the shield. Bosses take the damage and retain their position.
- During the blast windup and release, give the player the existing special armor for one hit. It prevents stagger and knockback so the counter can come out under pressure. The hit still costs HP, and recovery is vulnerable.

### Momentum / Flow tuning in Blue Shore

Scale Momentum loss from hits while building the meter and during Flow. Let `M` be current Momentum, `P` be `min(M / 100, 1)`, and `D` be HP damage actually taken. Before Steadfast, the loss is `M × min(0.60, (0.15 + 0.35 × P) × D / 25)`. A 25-damage hit takes about 2 Momentum at 10, 6 at 25, 16 at 50, 31 at 75, and 50 at 100. Apply Steadfast after the per-hit cap. Normal Flow entry stays at 100 and passive drain still carries Flow down to zero.

| Rarity | Weave | Rank I |
| --- | --- | --- |
| Common | **Rising Thread** | +10% Momentum gain per rank. |
| Rare | **Steadfast** | Lose 25% less Momentum when hit. Extra ranks add 10 percentage points through rank V. |
| Epic | **Second Wind** | Take damage during Flow, then land an attack within 2 seconds to recover 50% of the Momentum the hit cost, on top of the attack's normal gain. A successful recovery starts a 3-second cooldown. Extra ranks add 10 percentage points through rank IV (80%). |
| Legendary | **Overflow** | Entering Flow at 100 grants an extra 25 Momentum and raises the cap to 125. Above 100, existing Flow bonuses are 50% stronger. Drain and hits spend the extra Momentum first. |

While Second Wind is ready, each damaging hit refreshes the window and sets the refund from the most recent loss after Steadfast. Flow ending clears the window.

Keep **Encore** for a possible one-off reward. Its re-entry challenge asks for three different deliberate actions within 4 seconds after Flow ends and restarts Flow at 50 Momentum.

Build toward three four-card paths in the same family. **Build the meter** covers gain, capacity, and how much Momentum a hit costs. **Sustain Flow** covers drain and recovery windows. **Amplify Flow** covers stronger Flow bonuses and new effects during the state. The four Weaves above give the first playtest examples from these paths.

### Neutral Bleed Weaves

Bleed scales with the target's maximum HP, including the extra health from elite tiers. Poison deals flat damage per tick based on its own Weave ranks.

Each Bleed stack deals 1% of the target's maximum HP over four seconds at base, with a minimum of 1 damage. It starts with four ticks spaced one second apart. Each tick is worth 0.25% max HP with a 0.25 HP minimum. Stacks expire independently and have no per-target cap. Carry fractional damage forward between ticks on the same enemy. Bleed ticks are secondary damage and cannot crit, trigger crit effects, or apply Bleed.

| Rarity | Weave | First-rank design |
| --- | --- | --- |
| Common | **Draw Blood** | Each direct attack rolls once per swing per target for a 10% chance to apply one Bleed stack. Add 10 percentage points per rank through rank X (100%). |
| Rare | **Lingering Cut** | Each new stack gains one tick per rank, adding one second per rank to the base duration at the normal tick rate. |
| Epic | **Open Wound** | Each full group of five active stacks adds 1× base tick speed on that target per rank. At rank I the tick rate is 2× at five stacks, 3× at ten, and 4× at fifteen, with no tier cap. Each stack keeps its remaining damage total. |
| Legendary | **Blood Debt** | When the remaining Bleed is enough to kill its target, it resolves immediately on that target. Excess damage expires. One rank. |

Once the player has a Bleed source, the other three enter their eligible rarity pools. Attack speed earns more rolls by landing more swings, and Draw Blood ranks increase the odds per swing. At four landed swings per second against one target, ranks I, V, and X average 0.4, 2, and 4 applications per second. Faster ticks also finish stacks sooner, so maintaining a higher Open Wound tier takes a higher application rate.

Bleed uses smaller rose-red numbers with the existing dark outline. Poison uses violet. Normal hits stay white, crits gold, and overcrits orange.

### Neutral Poison Weaves

Poison stacks from direct hits, and each stack carries its own four-tick schedule. Venom Thread increases the chance to apply it, and Potent Stitch increases flat tick damage. Creeping Venom copies an existing stack's remaining ticks to a nearby enemy. Violet Wake turns a dying poisoned enemy's remaining ticks into half-strength area damage. It triggers on any killing blow, including Blood Debt, and can chain through other poisoned enemies. See the [Blue Shore catalog](../../Src/Tests/Roguelite/README.md#poison) for current tuning.

For a future Prismatic, consider changing what sets the strength of a dose. Scaling a stack with the hit that applied it could make a heavy-hitting Poison build possible without making attack damage the default Poison stat.

### Earlier offensive concepts

| Rarity | Weave | First rank | Additional ranks |
| --- | --- | --- | --- |
| Common | Reinforced Thread | +5% attack damage. | +5% per rank. |
| Common | Keen Stitch | +5 percentage points of critical chance. | +5 points per rank. |
| Common | Quick Stitch | +8% attack speed. | +8% per rank. |
| Common | Severing Edge | +10 percentage points to the critical damage multiplier. | +10 points per rank. |
| Rare | Gathering Tempo | Critical hits grant +15% attack speed for 4 seconds. Another critical hit refreshes it. | +10% speed and +0.5 seconds per rank. |
| Rare | Follow Through | Every third successful attack deals +40% attack damage. The count carries across enemies and gear swaps. | +20% damage per rank. |
| Rare | Weightless Edge | +15% damage on airborne light, heavy, ranged, and pogo attacks. | +10% damage per rank. |
| Epic | Perfect Severance | Critical hits have a 50% chance to deal twice their usual critical damage. | 100% at rank II. |
| Epic | Woven Momentum | Grapple, dash, or land a pogo to empower the next landed attack for +60% damage. The window lasts 4 seconds and the 3-second cooldown starts on the hit. | +30% damage per rank. |
| Legendary | Unraveling | Critical hits have a 50% chance to send snapped threads outward, hitting the original target and nearby enemies. The blast deals 75% of the triggering hit's pre-critical damage within 192 px. | Rank II gives 75% chance, 100% damage, and 224 px. Rank III gives 100% chance, 125% damage, and 256 px. |

### Earlier defensive concepts

| Rarity | Weave | First rank | Additional ranks |
| --- | --- | --- | --- |
| Common | Vital Thread | +10% maximum health. | +10% per rank. |
| Common | Tight Weave | +10 armor. | +10 armor per rank. |
| Common | Silken Step | +5% ground movement speed. | +5% per rank. |
| Common | Anchored Stitch | +10 percentage points of knockback resistance. | +10 points per rank. |
| Rare | Mending Stitch | Every fourth successful attack against a living enemy restores 1.5% of maximum health, with a 3-second healing cooldown. | +1 percentage point of maximum health healed per rank. |
| Rare | Guarded Step | Dashing grants +20 armor for 2.5 seconds. Another dash refreshes it. | +10 armor and +0.5 seconds per rank. |
| Rare | Defiant Thread | Taking health damage empowers the next attack for +30% damage. The window and activation cooldown each last 4 seconds. | +15% damage per rank. |
| Epic | Unbroken Weave | After 8 seconds without a hostile hit, refresh a barrier worth 15% of maximum health. | +10 percentage points of barrier and 0.5 seconds less recharge per rank, up to IV. |
| Epic | Refusal to Fray | Below 35% health, gain +30% attack damage and +30 armor. | +15% damage and +15 armor per rank, up to III. |
| Legendary | The Last Thread | A fatal combat hit reweaves the Threadborne at 30% health with 2 seconds of invulnerability. The cooldown is 120 seconds. Scripted deaths and environmental resets follow their usual rules. | Ranks II, III, and IV restore 45%, 60%, and 75% health and recharge in 100, 80, and 60 seconds. |

### Build paths

See the playtest reference for the live pool, rarities, and stack values. [Current Blue Shore Weave catalog](../../Src/Tests/Roguelite/README.md#current-weave-catalog)

Paths describe what gets stronger as the player takes related Weaves. A run can mix paths freely, and each eligible Weave can appear on its own. Rarity determines the kind of effect on offer. Rank determines what another pick of that same Weave improves. For example, Keen Stitch and Unraveling share a path, and players can discover either one first.

| Path | Starting choices | What a deeper build should change |
| --- | --- | --- |
| Health | Vital Thread, Mending Stitch | Build a bigger health pool and recover it through combat. The Last Thread can give that pool a second life. |
| Armor / Resistance | Tight Weave, Guarded Step | Take a smaller hit or time a dash before entering a crowd. Refusal to Fray can reward fighting while wounded. |
| Critical hits | Keen Stitch, Severing Edge | Raise critical frequency or impact. Perfect Severance adds burst, and Unraveling can turn one hit into crowd damage. |
| Attack speed | Quick Stitch, Gathering Tempo | Shorten attack cycles and sustain faster tempo with critical hits. Gathering Tempo also serves the critical path. |
| Momentum / Flow | Rising Thread, Steadfast, Second Wind, Overflow | Build the meter, sustain Flow, and amplify its bonuses. |
| Move Speed | Silken Step, Bob and Weave | Move faster across terrain and reposition between attacks. |
| Jump | High Stitch, Late Lift, Spare Step, Open Sky | Change jump height, ledge timing, and how many jumps a player can chain between landings. |
| Dash | Long Step, Quick Reset, Evasive Stitch, Breakthrough | Change how the player covers ground, dodges attacks, and follows up a well-timed roll. |
| Grapple | Deferred to the equipment-specific pass. | Build around the grapple on the equipped gloves. |
| Attack damage | Reinforced Thread, Follow Through | Improve each hit or build toward a predictable burst. |
| Skill Damage | Charged Thread, Wide Weave, Overrun, Cross Stitch | Build skill damage, carry excess damage into another enemy, or place successive skills to catch enemies between them. |
| AP | Steady Current, Deep Reserve, Efficient Stitch, Open Spool | Build for faster recharge, more capacity, fractional refunds, or a burst of free actions. |

Use Gunfire Reborn's Golden Goblets as a reference for choosing and ranking up an effect during a run. Risk of Rain 2 supplies examples of separately tuned stack values, and Riot's Arena and ARAM Mayhem augments show how rare effects can change the playstyle a player pursues. [Gunfire Reborn Ascensions](https://gunfirereborn.fandom.com/wiki/Ascensions) · [Risk of Rain 2 item stacking](https://riskofrain2.wiki.gg/wiki/Item_Stacking) · [Riot's ARAM Mayhem design notes](https://www.leagueoflegends.com/en-gb/news/dev/dev-bringing-mayhem-to-aram/)

### Blue Shore implementation order

| Pass | Scope | What to verify |
| --- | --- | --- |
| 1. Universal choices | Blue Shore offers Reinforced Thread, Quick Stitch, Vital Thread, Weightless Edge, and Woven Momentum. The first earned reward costs 8 EXP and each earned pick adds 2 EXP to the next cost. Enemy EXP depends on type, outline, and spawn time. **Y** opens an on-demand roll. [Blue Shore controls](../../Src/Tests/Roguelite/README.md#weaves) | Three usable choices, one selection, correct next-rank values, accurate health and attack timing, and a fresh pool on retry. Play the same loadout with a tempo pick and a traversal pick to compare decisions in combat. |
| 2. Critical hits and tempo | Add Keen Stitch and Severing Edge, then Gathering Tempo and Perfect Severance. Give Unraveling a forced offer for its first test before turning on the ordinary Legendary roll. | Critical chance caps correctly, repeated critical hits refresh tempo, and the blast applies once to eligible targets. Confirm that critical and attack-speed builds each have useful choices. |
| 3. Health and Resistance | Use the shared Demo 2.0 Resistance rule for armor bonuses. Add sustain first, then protections with new combat rules such as Unbroken Weave and The Last Thread. | Health, mitigation, healing, and fatal-hit prevention are legible during a run. Compare how an HP build and a Resistance build survive the same enemy wave. |
| 4. Utility and equipment | Test jump or grapple tuning after the base route is stable. Then try one item-specific Weave on one item, such as Blue Gloves. | The route works with the base kit. The item-specific Weave follows the exact equipped item and resumes its rank when re-equipped. |

### Rules to test in Blue Shore

- Store each Weave's rank and tuned values independently so effects can scale in multiple ways. Remove maxed Weaves from offers. Cap probabilities at 100%. Add bonuses to the same stat before applying them. Temporary bonuses refresh by default.
- Count successful attack instances for every-N effects so a single swing into a crowd counts once. Secondary damage such as an Unraveling blast is ineligible to trigger more effects by default. Keep attack animation and hit timing synchronized as speed changes. Preserve current health percentage when maximum health increases.
- The armor values above come from the proposal. Treat each point of armor as one point of Resistance. Critical hits, barriers, and fatal-hit prevention also need explicit combat rules before they enter the test.
- Keep level growth, stack limits, and effect values provisional until we see what the first set does to a run.

## Replays and Open Decisions

- **One story decision per Master per journey.** Record Absorb or Spare when the player makes the choice. Rematches can award challenge rewards and let you try a different build. Save the other story outcome for another journey.
- **How much of the Blue set should one journey earn?** Start with two useful gear choices for the first Thread. If players want more, try a one-time Blue challenge after Absorb before paying out another Thread on repeat kills. Repeated boss payouts could make it feel mandatory to clear the same fight several times just to finish a loadout.
- **Where should later journeys pick up?** Start by treating the starting-kit collection as part of the current journey. Decide separately whether a fresh story journey can bring gear or Patterns earned on a previous route.

For the first playtest, use one placeholder boss and enough space after the encounter to try the reward. Let the player pick between a weapon and gloves on the Absorb route or take one Pattern on the Spare route. Return to a mock Chamber, start again, and check whether the player can explain what they kept and why they would choose it. The finding that matters is whether **both rewards make you want to try a different build**.

The draft uses the existing [progression and choices](progression_and_choices.md) and [equipment slots](../gameplay/equipment_slots.md) as its starting point. The new reward rules are for a scoped playtest proposal.
