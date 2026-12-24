# Blue Shore Roguelite Playtest

On `threadbound/feature-roguelite`, open `res://Src/Tests/Roguelite/blue_roguelite_playtest.tscn` in Godot and press **F6**. This scene combines the latest saved chamber art with the full Weave catalog and spindle timer. Use this checkout for Blue Shore art edits and gameplay tests. Blue Shore uses faster ground combo and air attack playback with stronger horizontal steering in the air.

The upper-right spindle shows elapsed run time. The badge below advances through Threadling, Loomkin, Snagback, Tensioner, and the demo boss every ten minutes. The five-segment difficulty meter fills over 50 minutes. The clock and scaling continue past 50:00. In placed-enemy mode the clock runs with an empty difficulty meter.

- **+ / −** adjust spawn speed from **0.5× to 3×** during an attempt. The HUD shows the current rate.
- **P** pauses or resumes spawning and its timer while play continues. The normal game pause also freezes spawning.
- **T** advances the difficulty clock by **5 minutes**. New arrivals reflect the new difficulty so you can jump straight to later tiers.
- **Y** opens a Weave offer on demand. Choose with **1–3** or move focus and confirm on a controller. Mouse clicks leave the offer open.
- **Down + Special** (**S + Q** or **left stick down + Y** on an Xbox controller) uses Shield Plant on land for two AP. Face the incoming hit to catch it. The counter fires at full charge or after two seconds, grows with absorbed damage, and pushes regular enemies away.
- **Up + Special** (**W + Q** or **left stick up + Y**) uses Rising Slash for two AP on land or in midair. It sweeps the sword overhead and launches you about 1.5 base jump heights. Landing re-arms it, and any regular air jumps remain available.
- **Shift+Y** offers Perfect Severance, Unraveling, and Keen Stitch for repeatable crit testing. Once a Weave reaches its rank limit, ordinary rolls fill the available slots.
- Click **Dev Weaves** in the run HUD to add ranks from the full list without spending EXP. The list stays open for repeated picks and displays the current rank. **Resume run** closes it.
- In **Dev Weaves**, **Start 50-minute test** starts a fresh run at 50:00 with 1× spawns and 62 ranks across Poison, Bleed, attack, crit, and defense. It starts at the landing with the EXP cost of a 62-pick run. **R** returns to a fresh run at 00:00.
- Use **Show Weaves** to expand the owned ranks in the run HUD. It starts collapsed so the playtest panel stays compact during combat.
- **I** or **D-pad Up** opens Inventory. Hover or focus an equipped item or Weave to inspect it. Increase a Weave's rank and reopen the menu to see the new total and stack count.
- **R** restarts the attempt at the selected speed. **B** switches between escalating spawns and the placed-enemy comparison.

## Weaves

The first earned reward costs 8 EXP. Each earned pick adds 2 EXP to the next cost, so the first five costs are 8, 10, 12, 14 and 16. The scene pauses while you choose one of three distinct Weaves. Taking the same Weave again increases its rank, and its card previews the current and next values. The HUD lists your ranks and shows when Woven Momentum is ready. Retry or defeat resets the cost and ranks.

Inventory shows the current loadout, run stats, and Weaves in three columns. Base attack damage shows the stat that scales standard weapon attacks. Attack speed shows the current multiplier, including Quick Stitch and Momentum. Conditional boosts have their own rows. Each owned Weave uses the same icon and rarity color as its offer card, with the count and cumulative effect for this attempt.

Threadlings grant 2 EXP, Loomkin grant 3, Snagbacks grant 4, and Tensioners grant 5. Green, blue, yellow, and red outlines add 1, 2, 3, and 4 EXP respectively. Enemies spawned at or after 10, 20, and 30 minutes grant a clock bonus of +1, +2, and +3 EXP, capped at +3. The crescent between the Pattern and AP orbs shows progress. Extra EXP carries into the next reward, and the **Y** offer leaves earned EXP and future costs alone.

### Current Weave catalog

Each category names the main effect. Triggers such as dashing, landing a crit, and staying airborne are listed with the effect.

#### Health and healing

| Weave | Rarity | First rank | Additional ranks |
| --- | --- | --- | --- |
| Vital Thread | Common | +10% maximum health. Your current health percentage stays the same. | +10 percentage points per rank. |
| Regrowth | Rare | Restore 1% max HP per second after 4 seconds without taking damage. | +0.5 percentage points of max HP per second per rank. |
| Second Breath | Epic | When a surviving hit drops you from at least 25% HP to below it, immediately restore 20% max HP. Recharges in 60 seconds. | 25% at rank II and 30% at rank III, the maximum. |
| The Last Thread | Legendary | Survive a fatal enemy hit at 30% max HP. Recharges in 120 seconds. | Rank I is the maximum. |
| Mending Stitch | Rare | Every fourth attack that damages an enemy restores 1.5% max HP, rounded to whole HP. The next count begins after a 3-second cooldown. | +1 percentage point of max HP healed per rank. |

#### Resistance

| Weave | Rarity | First rank | Additional ranks |
| --- | --- | --- | --- |
| Tight Weave | Common | +10 Resistance. | +10 Resistance per rank. |
| Steady Guard | Rare | Absorbs one hit and recharges in 12 seconds. | 10, 8, then 6 seconds at rank IV. |
| Staying Power | Epic | +25 Resistance for 4 seconds after taking damage. A new hit refreshes it. | +10 Resistance per rank. |
| Iron Weave | Legendary | A hit activates Brace for 3 seconds. Resistance applies twice to that hit and subsequent hits while braced. Recharges in 15 seconds. | Rank I is the maximum. |
| Guarded Step | Rare | Dashing grants +20 Resistance for 2.5 seconds. Another dash refreshes the buff. | +10 Resistance and +0.5 seconds per rank. |

#### Attack damage

| Weave | Rarity | First rank | Additional ranks |
| --- | --- | --- | --- |
| Reinforced Thread | Common | +5% base attack damage. | +5 percentage points per rank. |
| Follow Through | Rare | +40% base attack damage on every third landed attack. A swing counts once, even if it hits several enemies. | +20 percentage points per rank. |
| First and Final Cut | Epic | +35% base attack damage if the enemy has at least 80% HP or at most 20% HP before the hit. | +10 percentage points per rank. |
| Echo Strike | Legendary | A half-opacity copy of the equipped character replays a landed swing in place. Its hit lands 0.25 seconds later for 40% of the swing's base attack damage, including Reinforced Thread and before conditional bonuses and crits. Echo damage is secondary. | Rank I is the maximum. |
| Weightless Edge | Rare | +15% attack damage while airborne. | +10 percentage points per rank. |
| Woven Momentum | Epic | A grapple, dash, or pogo primes your next landed enemy hit for +60% damage. The window lasts 4 seconds and the cooldown lasts 3 seconds after that hit. | +30 percentage points per rank. |

#### Base attack reach

Long Edge extends the hit shape and sword trail together. The outer 20% of the swing and the last 20% of Blade Wave's range count as tips. Inventory shows reach, the current tip bonus, and the Drawn Edge chain.

| Weave | Rarity | Effect | Max rank |
| --- | --- | --- | --- |
| Long Edge | Common | +8% on all base swings | V |
| Tipper | Rare | +20% tip damage at rank I, then +10 percentage points per rank | IV |
| Drawn Edge | Epic | +8 percentage points of tip damage per consecutive tipped swing, up to three stacks. The bonus starts on the next swing. A swing without a tip resets the chain. | I |
| Blade Wave | Legendary | The third ground swing fires a short wave for 40% of the finisher's base damage. It hits the first enemy the blade missed and can tip or crit. Blade and wave tips count as one swing. | I |

#### Attack speed

| Weave | Rarity | First rank | Additional ranks |
| --- | --- | --- | --- |
| Quick Stitch | Common | +8% attack speed. | +8 percentage points per rank. |
| Swift Form | Rare | Shortens the windup and recovery of standard attacks by 15%. | +5 percentage points of reduction per rank, up to 35% at rank V. |
| Accelerando | Epic | A landed opener speeds up swing two by 20%. Landing both speeds up the finisher by 40%. | +5 and +10 percentage points per rank respectively, up to 40% and 80% at rank V. |
| Unbroken Chain | Legendary | Queue a follow-up after a landed ground finisher to restart immediately when its hit window closes. | Rank I is the maximum. |
| Gathering Tempo | Rare | A landed crit grants +15% attack speed for 4 seconds. Another crit refreshes the buff. | +10 percentage points of attack speed and +0.5 seconds per rank. |

#### Move speed

| Weave | Rarity | First rank | Additional ranks |
| --- | --- | --- | --- |
| Silken Step | Common | +5% movement speed. | +5 percentage points per rank. |
| Bob and Weave | Rare | A landed attack grants +15% movement speed for 2 seconds. Another direct hit refreshes the buff. | +5 percentage points per rank. |
| Slipstream | Epic | Move for 1.5 seconds to gain +20% movement speed. It wears off after 0.5 seconds without movement. | +5 percentage points per rank. |
| Thread the Needle | Legendary | Move within 150 px of a living enemy to gain +60% movement speed for 1.5 seconds. A different enemy can refresh the buff right away. Each enemy can trigger it again after 6 seconds if you leave and reenter its range. | Rank I is the maximum. |

Move Speed bonuses add together on regular running, horizontal air movement, and swimming. Inventory shows the resulting run and swim speeds and the active Weave bonus.

#### Jump

| Weave | Rarity | First rank | Additional ranks |
| --- | --- | --- | --- |
| High Stitch | Common | +10% ground jump height when held. Releasing early gives a short hop. | +10 percentage points per rank. |
| Late Lift | Rare | Extends the time to jump after leaving a ledge from 0.10 to 0.18 seconds. | +0.02 seconds per rank, up to 0.26 seconds at rank V. |
| Spare Step | Epic | +1 air jump between landings. | +1 air jump per rank. |
| Open Sky | Legendary | Each instance of damage you deal to an enemy while airborne restores one spent air jump. Each damaging enemy contact in a multi-target swing counts separately. | Rank I is the maximum. |

The run HUD shows air jumps remaining and total capacity when you own Spare Step or Open Sky. Every air jump costs the usual 1 AP. Land and take off again to refill your air jumps, or land damaging hits in the air with Open Sky.

#### Dash

Blue Shore's roll starts from the ground and has a 1.00-second cooldown from the start of a paid roll. Each paid roll costs 1 AP. A midair press spends no AP. Swimming has its separate burst. The 0.46-second ground roll travels about 317 px at base speed and has 0.06 seconds of base grace at the end. Rolls pass through enemies during protection. Ending protection inside a damaging enemy resolves one normal contact hit and pushes the player to a clear side when available.

| Weave | Rarity | First rank | Additional ranks |
| --- | --- | --- | --- |
| Long Step | Common | Roll 10% farther in the same amount of time. | +10 percentage points per rank. |
| Quick Reset | Rare | Reduces the roll cooldown to 0.80 seconds. | 0.75 seconds at rank II and 0.70 at rank III, the maximum. |
| Evasive Stitch | Epic | Adds 0.10 seconds of invulnerability at the end of the roll. | +0.02 seconds per rank, up to +0.14 seconds at rank III. |
| Breakthrough | Legendary | Blocking enemy damage with a paid roll's invulnerability earns one free roll in either direction. Use it within 1 second after the paid roll ends. | Rank I is the maximum. |

Breakthrough's free roll can start during the paid roll's remaining cooldown. It uses no AP and leaves that cooldown counting down. The run HUD shows the available follow-up.

#### Skill damage

Neutral smash and Spinning Slash each have stagger protection for one nonfatal hit during windup or contact. The hit still costs HP and Momentum. Recovery can be interrupted. Cross Stitch anchors each mark to the first target's hurtbox, including targets above the ground.

| Weave | Rarity | First rank | Additional ranks |
| --- | --- | --- | --- |
| Charged Thread | Common | +10% skill damage. | +10 percentage points per rank. |
| Wide Weave | Rare | +25% skill damage to each enemy after the first target hit by the cast. | +10 percentage points per rank. |
| Overrun | Epic | Once per cast, excess damage from a killing skill hit jumps to a nearby enemy within 180 px, up to 50% of the killing hit. | +10 percentage points to the transfer cap per rank, through rank VI. |
| Cross Stitch | Legendary | The first hit of a skill marks its location for 5 seconds. Land another skill to snap a thread between the two marks for 60% of the new hit's damage. | Rank I is the maximum. |

The neutral smash and forward Spinning Slash use these Weaves. Inventory shows the Charged Thread bonus in Skill Damage. The Overrun and Cross Stitch hits are secondary damage.

#### AP

| Weave | Rarity | Effect |
| --- | --- | --- |
| Steady Current | Common | +10% AP recharge rate per rank. |
| Deep Reserve | Rare | +1 maximum AP per rank. Reserve AP starts charged, is spent first, and appears next to the AP pips. |
| Efficient Stitch | Epic | Refunds 0.25 AP per rank on a paid action, up to the amount spent. Fractions carry forward. |
| Open Spool | Legendary | The first action you cannot afford starts three seconds of free AP actions. A 45-second cooldown starts on activation. Rank I is the maximum. |

#### Momentum and Flow

| Weave | Rarity | Effect |
| --- | --- | --- |
| Rising Thread | Common | +10% Momentum gain per rank. |
| Steadfast | Rare | Lose 25% less Momentum on a hit. +10 percentage points per rank, through rank V. |
| Second Wind | Epic | After taking a hit in Flow, land an attack within 2 seconds to recover 50% of the Momentum the hit took, in addition to the attack's normal gain. Successful recovery starts a 3-second cooldown. +10 percentage points through rank IV (80%). |
| Overflow | Legendary | Entering Flow grants 25 extra Momentum and raises capacity to 125 for that Flow. Above 100, Flow bonuses are 50% stronger. |

Hits cost less Momentum while the meter is low and more when it is nearly full. A 25 HP hit costs about 2 at 10 Momentum and 50 at 100 before Steadfast. The run panel shows the pending Second Wind refund and displays excess Momentum while Overflow is active.

#### Critical hits

| Weave | Rarity | First rank | Additional ranks |
| --- | --- | --- | --- |
| Keen Stitch | Common | +5 percentage points of crit chance. | +5 percentage points per rank. |
| Severing Edge | Rare | +0.10× critical damage multiplier. | +0.10× per rank, up to 2.50× total normal crit damage. |
| Certain Cut | Epic | A non-crit closes 20% of your remaining gap to 100% crit chance. A crit clears the temporary bonus. | +5 percentage points through rank V. |
| Perfect Severance | Legendary | +25 percentage points of crit chance. Chance above 100% becomes a chance to overcrit. An overcrit adds 1.00× of the original damage and displays orange. | Rank I is the maximum. Overcrits reach 100% frequency at 200% total crit chance. |
| Unraveling | Legendary | Crits have a 50% chance to hit the original target and nearby enemies for 75% of the pre-crit damage within 192 px. | Rank II gives 75% chance, 100% damage, and 224 px. Rank III gives 100% chance, 125% damage, and 256 px, and is the maximum. |

#### Bleed

| Weave | Rarity | First rank | Additional ranks |
| --- | --- | --- | --- |
| Draw Blood | Common | A direct hit rolls once per swing per enemy for a 10% chance to apply a Bleed stack. Each stack deals 1% of the target's maximum HP over four seconds at base, with a minimum of 1 damage. | +10 percentage points through rank X (100%). |
| Lingering Cut | Rare | Each new stack gets one extra tick worth 0.25% max HP, with a 0.25 HP minimum. | +1 tick per rank. |
| Open Wound | Epic | Every five active stacks add one step of base tick speed on that enemy. Five stacks tick at 2×, ten at 3×, and so on. | Each rank adds another step per group of five. The total damage per stack stays the same. |
| Blood Debt | Legendary | When the remaining Bleed can kill its target, it resolves immediately as an execute. | One rank. |

All four appear in **Dev Weaves**. For a quick test, stack Draw Blood to ×10 and take Lingering Cut and Blood Debt. Leave an enemy at low health after a direct hit and watch for the rose-red execute number. Bleed stacks expire individually and can accumulate without a cap. Bleed ticks use smaller rose-red numbers and cannot crit, stagger enemies, or reset hit invulnerability. Normal offers add the three follow-ups after Draw Blood is owned.

#### Poison

| Weave | Rarity | First rank | Additional ranks |
| --- | --- | --- | --- |
| Venom Thread | Common | Direct weapon and skill hits have a 20% chance to apply a stack. Each stack does 1 damage per second for 4 seconds. | +20 percentage points per rank through rank V (100%). |
| Potent Stitch | Rare | +1 damage per stack per tick. | +1 damage per rank. |
| Creeping Venom | Epic | A Poison tick has a 25% chance to copy one stack to an enemy within 180 px, favoring the nearest unpoisoned target. Rolls at most once per poisoned enemy per second. | +5 percentage points per rank through rank VI (50%). |
| Violet Wake | Legendary | A poisoned enemy's death transfers its remaining ticks into a cloud with a 144 px radius, including when a weapon, skill, or Bleed lands the killing blow. Each enemy inside receives half the scheduled damage. A kill on the final Poison tick leaves one half-strength pulse. | One rank. |

Poison stacks expire individually and have no stack cap. A stack copied by Creeping Venom keeps its remaining tick schedule and can spread again. A cloud can start another wake when it kills an enemy that still has Poison stacks. Violet damage numbers show Poison ticks and cloud damage. Inventory shows application chance, damage per stack per tick, and spread chance. Normal offers add the three follow-ups after Venom Thread is owned.

To see the chain reaction, open **Dev Weaves**, take Venom Thread ×5 and all three follow-ups, then kill a poisoned enemy in a pack. A killing blow that applies Poison can also start a wake.

### Playtest rules

Offers use the cascading rarity rolls across the available tiers. **Y** is repeatable and uses the same pool as earned rewards.

Blue Shore starts at 5% crit chance and 1.50× crit damage. Normal damage numbers are white and critical hits are gold. Inventory shows crit totals and distinguishes the general attack speed cap from the bonuses feeding into it. Accelerando multiplies the requested Quick Stitch and Momentum speed for each eligible ground swing. Swift Form shortens just the time before and after contact. With these Weaves, the swing uses its own animation cap, preserving at least 250 ms for each full ground swing and at least 50 ms of active hit time. A buffered Unbroken Chain follow-up can skip the rest of the finisher's recovery once contact ends, with at least 170 ms to queue it from the start of the finisher.

Unraveling adds the original target's burst damage to the crit number. Nearby enemies hit by the burst show white numbers. Those burst hits cannot trigger crit effects.

Inventory shows effective Resistance and damage reduction, Guarded Step's remaining buff time, and Mending Stitch's heal and hit count or cooldown. Blue Shore adds run bonuses to the shared Demo 2.0 Resistance stat. At 100 Resistance a 100-damage hit deals 50, or 25 while Iron Weave applies Resistance twice. A swing that hits several enemies adds one Mending Stitch count. Unraveling damage adds none.

Inventory shows Regrowth's healing rate and time until it starts, plus readiness or cooldown for Second Breath and The Last Thread. Regrowth accumulates fractional healing until it can restore whole HP. The Last Thread protects against fatal enemy hits. Falls and scripted resets follow the usual retry path.

## Route

Start on the west landing. Follow the lower pier, take the upper gantries for an aerial approach, or dive through the pier gap for a cache that restores health and AP. Swim east from the cache to reach a dry pocket and a ramp back to the dock approach.

Escalating spawns start on the landing and continue through the eastern dock. Each shuffled group of twelve spawn choices has six Threadlings, three Loomkin, two Snagbacks, and one Tensioner. Arrivals get more frequent, and the roaming cap grows by one every two minutes from three to fourteen. When the roster fills, a new arrival takes the place of an enemy farther away. Health and damage scale with the clock and the new enemy's elite tier. Some spawns are 9% smaller or larger, with matching collision shapes and enough body spacing to keep enemies from piling into each other.

Outline tiers are green, blue, yellow, and red. Each spawn rolls from the highest unlocked tier down. If every roll misses, the enemy spawns without an outline. Each tier starts at zero two minutes before its midpoint and ramps over four minutes. Green Loomkin reach a 30% roll at five minutes and 60% at seven, before the first blue Loomkin can appear.

| Enemy | Green midpoint | Blue midpoint | Yellow midpoint | Red midpoint |
| --- | --- | --- | --- | --- |
| Threadling | 3:00 | 6:00 | 9:00 | 12:00 |
| Loomkin | 5:00 | 10:00 | 15:00 | 20:00 |
| Snagback | 6:00 | 12:00 | 18:00 | 24:00 |
| Tensioner | 7:00 | 14:00 | 21:00 | 28:00 |

Green caps at 60%, blue at 45%, yellow at 30%, and red at 20%. Those are conditional roll chances. Once all tiers are at their caps, the mix still includes all four colors and about 12% unoutlined enemies. The clock keeps raising HP and damage for every enemy, and an outline adds a tier bonus to those stats. Enemies keep the tier they rolled when they spawned.

The clock adds 3.5% of base enemy HP per minute through 20:00, then 5% per minute for each minute after 20:00. Elite tiers multiply that total. At 50:00, a normal Tensioner has 640 HP and a red Tensioner has 1,331 HP. [Blue Shore EXP pacing model](../../../docs/design/roguelite_run_rewards_draft.md#blue-shore-pacing-baseline)

Bamboo Battle 1 plays across the shore. The soundtrack crossfades to Bamboo Battle 2 at the dock and returns to the first track when you restart.

**Options → Gameplay → Enemy HP Bars** offers **Off**, **On Hit**, and **Always**. The default briefly shows a bar above an enemy after damaging it. The player's red health bar holds the first 100 HP. Extra health appears in colored layers in the same frame, and damage drains the upper layers before reaching the red bar.

| Enemy | Cue and attack |
| --- | --- |
| Threadling | A floating skirmisher that stops to aim, then fires an ivory eye bolt. It locks the shot during the windup, giving the player time to dodge. |
| Loomkin | A grounded sword enemy with a readable windup and a short thrust. |
| Snagback | A grounded charger that braces, commits to a straight sprint, and recoils into a vulnerable crouch when it hits a wall. |
| Tensioner | A heavy roaming enemy that launches ivory missiles. |

Blue Shore attack sounds play 5 dB quieter with up to 12% pitch variation per attack. Snagback uses its sixteen-frame dash for movement and the committed charge. The Threadling telegraphs its bolt with a brief eye glow, then returns through its windup poses during recovery.

## Snagback review

Snagback sits between Loomkin and Tensioner with 160 base HP, 30 charge damage, 25 contact damage, and 4 base EXP. Its brace lasts 0.6 seconds, followed by a committed 480 px/s charge lasting up to 1.15 seconds. Crossing behind it does not redirect the charge. A wall impact disables its attack and body-contact damage for a one-second stun. A missed charge has a shorter recovery. Hurt or death interrupts the attack.

The approved charge and provisional walk/collision sheets are installed as separate eight-frame animations. Walk and impact quality remain open for hands-on review. Press **B** and enter the shore to compare all four placed enemy roles.

Run `tools/environment/verify_snagback.gd` with Godot's `--script` option for focused direction, damage, wall-stun, recovery, reset and interruption checks. Pass a capture directory after `--` when using a renderer to save charge and impact images.

Validation passed 20 focused Snagback checks and 159 accepted Blue Shore roster checks with Snagback added. Rendered captures confirmed sprite placement, charge and wall impact in the level, using a temporary 1.4 camera zoom for review. The complete current suite ran 174 checks with four Woven Momentum assertion failures. A comparison against the committed three-enemy roster ran 163 checks and reproduced the same four failures. Their cause remains unresolved. Both runs also report existing shutdown resource warnings. The arrival check now observes elapsed game time under hit pause, and the inventory test restores its prior spawn setting.

## Chamber Art and Foliage

The scene has named collision shapes under `Geometry` and aligned art under `Paint`. The grounded player and walking enemies render seven world pixels lower. The paint covers their feet where they overlap the ledge and covers the cistern tint and ripples. The painted brass ledges are one-way platforms. `RogueliteTestParallax` contains the far cavern, middle pillars, and near ceiling at different scroll speeds.

In the **Foliage Painter**, choose **Front of Player** for blades that overlap the character but clip against the painted shore, or **Behind Player** to tuck the whole layer behind the terrain. The brush preview uses the selected layer, so you can drag with the stamp roots tucked into the paint. **Send Selection to Layer** moves existing stamps at their current positions. Grass reacts to passing feet, rolls, landings, and nearby swings.

In **Room Greybox**, select `Volumes/CisternWater` or `Volumes/CisternExitAir` and choose **Edit Water / Air Points** to shape the polygon. **Add Water** uses the cistern's presentation and **Add Air Pocket** starts a dry polygon inside it. **Move Water** positions either volume in the 2D editor.

The [chamber terrain export](../../../Assets/BlueBiome/Art/Roguelite/chamber_terrain.png) is 6,390 × 2,300 pixels with its top-left at `(-240, -330)` and **Centered** off. `BlockoutBackdrop` and the terrain outlines are available for layout review. The earlier [Blue Shore Krita drawing](../../../ArtSource/BlueBiome/Krita/Blue_Shore_Roguelite.kra) is available for reference.

## Verification

Run `tools/environment/verify_roguelite_playtest.gd` with Godot's `--script` option to check encounter modes, Weave offers and stacking, retries, enemy attacks and spacing, and the dock transition. Run it with a renderer and pass an output directory after `--` to capture the playtest and regenerate the Krita reference.

## Playtest Feedback

December 9 playtest. Chase reported that spawning stopped at about 42 seconds and the current moveset felt weak under sustained pressure. Use the speed control to compare how the same kit feels at different rates in the next playtest. Moveset changes are a separate design decision.

December 10 combat target. Chase wants quick basic hits, room to steer during a jump, and larger abilities that earn their spectacle by handling crowds. The first timing pass uses 2.5× ground combo playback and 1.5× air attack playback in Blue Shore. Compare first-contact timing and recovery during the next hands-on pass. [Roguelite combat and loadout draft](../../../docs/design/roguelite_run_rewards_draft.md#combat-tempo-and-loadout-upgrades)
