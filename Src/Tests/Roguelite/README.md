# Blue Shore Roguelite Playtest

Open `blue_roguelite_playtest.tscn` in Godot and press **F6**. Blue Shore uses faster ground combo and air attack playback with stronger horizontal steering in the air.

- **+ / −** adjust spawn speed from **0.5× to 3×** during an attempt. The HUD shows the current rate.
- **P** pauses or resumes spawning and its timer while play continues. The normal game pause also freezes spawning.
- **T** advances the difficulty clock by **5 minutes**. New arrivals reflect the new difficulty so you can jump straight to later tiers.
- **Y** opens a Weave offer on demand. Choose with **1–3**, by clicking a card, or by moving focus and confirming.
- **I** or **D-pad Up** opens Inventory. Hover or focus an equipped item or Weave to inspect it. Increase a Weave's rank and reopen the menu to see the new total and stack count.
- **R** restarts the attempt at the selected speed. **B** switches between escalating spawns and the placed-enemy comparison.

## Weaves

The first earned reward costs 8 EXP. Each earned pick adds 2 EXP to the next cost, so the first five costs are 8, 10, 12, 14 and 16. The scene pauses while you choose one of three distinct Weaves. Taking the same Weave again increases its rank, and its card previews the current and next values. The HUD lists your ranks and shows when Woven Momentum is ready. Retry or defeat resets the cost and ranks.

Inventory shows the current loadout, run stats, and Weaves in three columns. Attack rating is the stat that scales individual attacks. Attack speed shows the current multiplier, including Quick Stitch and Momentum. Conditional boosts have their own rows. Each owned Weave uses the same icon and rarity color as its offer card, with the count and cumulative effect for this attempt.

Threadlings grant 2 EXP, Loomkin grant 3, Snagbacks grant 4, and Tensioners grant 5. Green, blue, yellow, and red outlines add 1, 2, 3, and 4 EXP respectively. Enemies spawned at or after 10, 20, and 30 minutes grant a clock bonus of +1, +2, and +3 EXP, capped at +3. The crescent between the Pattern and AP orbs shows progress. Extra EXP carries into the next reward, and the **Y** offer leaves earned EXP and future costs alone.

| Weave | First rank | Each additional rank |
| --- | --- | --- |
| Reinforced Thread | +5% attack damage. | +5 percentage points. |
| Quick Stitch | +8% attack speed. | +8 percentage points. |
| Vital Thread | +10% maximum health. Your current health percentage stays the same. | +10 percentage points. |
| Weightless Edge | +15% attack damage while airborne. | +10 percentage points. |
| Woven Momentum | Grapple, dash, or pogo for +60% damage on your next landed enemy hit. The effect lasts up to 4 seconds and recharges 3 seconds after that hit. | +30 percentage points. |

Offers use the cascading rarity rolls across the available tiers. **Y** is repeatable and uses the same pool as earned rewards.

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

Bamboo Battle 1 plays across the shore. The soundtrack crossfades to Bamboo Battle 2 at the dock and returns to the first track when you restart.

**Options → Gameplay → Enemy HP Bars** offers **Off**, **On Hit**, and **Always**. The default briefly shows a bar above an enemy after damaging it. The player's red health bar holds the first 100 HP. Extra health appears in colored layers in the same frame, and damage drains the upper layers before reaching the red bar.

| Enemy | Cue and attack |
| --- | --- |
| Threadling | A floating skirmisher with a longer eye beam that tapers at the tip. |
| Loomkin | A grounded sword enemy with a readable windup and a short thrust. |
| Snagback | A grounded charger that braces, commits to a straight sprint, and recoils into a vulnerable crouch when it hits a wall. |
| Tensioner | A heavy roaming enemy that launches ivory missiles. |

## Snagback review

Snagback sits between Loomkin and Tensioner with 160 base HP, 30 charge damage, 25 contact damage, and 4 base EXP. Its 0.6-second brace and committed 650 px/s sprint resist stagger, knockback and incoming-hit pause. Accepted hits reduce HP, and lethal damage ends the attack. The sprint lasts up to one second and keeps its initial direction.

A wall impact triggers physical recoil, a short impact pause, heavy stomp audio, camera feedback and a fading puff burst. The one-second wall stun disables attack and contact damage. Taking a hit during that stun preserves the remaining punish window. Walk, missed-charge recovery and wall-stun hits use the normal hurt response.

All movement now uses the sixteen-pose dash sheet with per-frame torso registration. Ordinary movement playback follows movement speed, starting at thirty-two poses per second for patrol. The committed charge also plays at thirty-two poses per second. Chase rejected the walk, which is no longer loaded by the scene. The twelve-pose collision ends in a held crouch. The source sheets, exact imagegen prompts, registration metadata and previews are under `ArtSource/Enemies/Snagback/AnimationPolishV2`. Animation feel and foot contact remain open for Chase's review. Press **B** and enter the shore to compare all four enemy roles.

Run `tools/environment/verify_snagback.gd` with Godot's `--script` option for focused armor, damage, recoil, reset, death and actual-player counterplay checks. It verifies that Jump and Dash clear the charge without damage and that standing in its path receives damage. Pass a capture directory after `--` when using a renderer to save review images.

The final focused run passed 32 checks. The complete Blue Shore suite passed all 174 checks at normal timing. Earlier accelerated runs reported four Momentum failures, which were absent in this normal-timing run. Godot still emits shutdown resource warnings. A five-second silent in-game recording at 1.4 camera zoom is saved under `LocalOnly/Snagback/PolishV2`, alongside screenshots and logs.

## Chamber art and foliage

Open the test scene in Godot's 2D editor and choose **Foliage Painter** in the bottom panel. Select **Red Ash Grass** or **Blue Grass**, choose a brush and a front or back layer, and turn on **Paint**. Click or drag along the top of the brass. **Random Flip** and **Variation** vary each stamp. Right-click to erase or turn off **Paint** to move a stamp. The layers under `FoliageStamps` save with the scene. The grass sways and bends as the player passes. Front grass overlaps the player's feet and clips against the chamber artwork.

Open **Room Greybox** in Godot's 2D editor. Select **Volumes → CisternWater** and choose **Edit Water / Air Points**, then use **Edit Points** in the 2D toolbar to drag the vertices. The waterline, collision, and reflection follow the edited polygon. **Add Water** creates another editable water volume with the cistern's settings.

Choose **Add Air Pocket** to start a dry polygon inside the cistern. With the pocket selected, use **Move Water** to position it and **Edit Water / Air Points** to shape it. The dry pocket cuts out the water effect and lets the player leave swimming inside its outline. **CisternExitAir** is the existing dry pocket by the east ramp. Each water or air instance exposes its points and presentation settings in the Inspector.

The foreground [chamber PNG](../../../Assets/BlueBiome/Art/Roguelite/chamber_terrain.png) is 6,390 × 2,300 pixels at `(-240, -330)` with **Centered** off. The brass ledges fit the existing one-way surfaces under `Geometry`. **RogueliteTestParallax** contains the far cavern, middle pillars, and near ceiling at different scroll speeds. The previous [Blue Shore drawing](../../../ArtSource/BlueBiome/Krita/Blue_Shore_Roguelite.kra) and [PNG](../../../Assets/BlueBiome/Art/Roguelite/blue_shore_paint.png) are still available for reference.

## Verification

Run `tools/environment/verify_roguelite_playtest.gd` with Godot's `--script` option to check encounter modes, Weave offers and stacking, retries, enemy attacks and spacing, and the dock transition. Run it with a renderer and pass an output directory after `--` to capture the playtest and regenerate the Krita reference.

## Playtest Feedback

December 9 playtest. Chase reported that spawning stopped at about 42 seconds and the current moveset felt weak under sustained pressure. Use the speed control to compare how the same kit feels at different rates in the next playtest. Moveset changes are a separate design decision.

December 10 combat target. Chase wants quick basic hits, room to steer during a jump, and larger abilities that earn their spectacle by handling crowds. The first timing pass uses 2.5× ground combo playback and 1.5× air attack playback in Blue Shore. Compare first-contact timing and recovery during the next hands-on pass. [Roguelite combat and loadout draft](../../../docs/design/roguelite_run_rewards_draft.md#combat-tempo-and-loadout-upgrades)
