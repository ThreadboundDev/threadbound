# Threadbound Roguelite Runs and Boss Rewards

*What-if design draft · December 8, 2026*

The Threadborne starts in the **Chamber of the First Weave**, takes a starting kit into one biome, and builds temporary power while exploring. A handcrafted boss encounter leads to an **Absorb or Spare** decision and a return to the Chamber. The reward is usable as soon as you earn it and becomes an optional part of your starting kit for future runs. The weapon, gear, and Pattern give the same Threadborne different ways to play.

## From Chamber to Boss and Back

1. **Chamber.** Pick a weapon, gear, and an optional Mask + Pattern from the pieces you own. Choose a biome door. The base kit can complete the route.
2. **Biome.** Use traversal and combat to decide how far to explore before heading to the boss. A milestone can offer one of three temporary upgrades that change how you use the kit you brought.
3. **Boss.** Enter a handcrafted room. Roaming spawns end at its threshold. The boss has its own encounter, followed by a quiet moment to choose Absorb or Spare.
4. **Return.** Keep the boss decision, story consequences, and earned equipment or Pattern. The temporary upgrades end with the run. If you fall before resolving the encounter, return to the Chamber and choose a loadout for another attempt.

## The Blue Reward

| Decision | At the Hermit | In future runs |
| --- | --- | --- |
| **Absorb** | Gain one Blue Thread. Spend it immediately to claim one piece of Blue gear, such as the spear or grapple gloves. Equip it at once, or hold the Thread and make the same choice in the Chamber. | The piece you claim joins your starting-kit options. The Thread pays for one item. You can equip that item repeatedly. |
| **Spare** | The Hermit offers his one Mask + Pattern. You receive it and can equip it immediately. Give it a useful effect with the base kit, such as earning Momentum when you carry a clean grapple release into an aerial hit. | The Pattern joins your starting-kit options. A later encounter with the Hermit can acknowledge the decision. |

My starting recommendation is to award **the Blue Thread on Absorb**. A Thread on every boss defeat would let the player Spare the Hermit and still buy one of his gear pieces. That could work if both routes are meant to share the equipment pool. Starting with a distinct reward for each decision gives both choices a reason to exist and lets us see whether the Pattern actually competes with a new weapon. If clears need a shared payoff, try a separate Chamber reward that both routes can earn.

Let the player preview what both rewards do before choosing. A Blue spear should offer a distinct way to fight at reach. The Hermit Pattern should offer a distinct way to play with a kit you already like. The Pattern's effect is a draft for this reward. The current Hermit mask concept scales with Blue armor, so its Base-kit behavior needs a decision before it can serve a Spare route. [Mask + Pattern](pattern_system.md)

## Temporary Power and Starting Gear

Take the Blue spear into a run for its reach. Draft an upgrade mid-run so a grapple release makes its next aerial attack sweep a wider arc. When you return, you can choose the spear again from your starting kit. You can draft into that aerial build again if the upgrade comes up. The combination is the point of the run. Owning the spear gives you a reliable place to start.

Keep that distinction clear in the reward screen. A **piece of gear or a Pattern** can be equipped now and selected again in the Chamber. A **drafted upgrade** changes the current run. Card discoveries could expand the future draft pool if that turns out to be worth tracking. Start with a small shared pool so we can judge the choices themselves.

## Combat Tempo and Loadout Upgrades

Give basic attacks a quick contact and a short recovery. Preserve horizontal steering so the player can jump past one enemy, hit another, and choose where to land. Reserve larger effects and committed movement for abilities with a clear job against a crowd. The December 10 Blue Shore playtest uses faster existing ground and air animations to test input response before choosing a shorter basic attack kit.

The starting loadout defines the playstyle. The weapon supplies basic attacks and weapon-specific upgrades. Equipment retains its traversal and utility abilities, and the Mask + Pattern can reward a behavior or combination. Spells can supply a separate source of crowd control. Which slot grants them remains open.

- A sword draft could add a traveling sword wave. Its reach and speed can change how you use the sword against a row of enemies.
- A staff draft could add a spin that covers both sides or augments an existing spin. Its radius and active time can change when you use it to make space.
- Spinning Slash needs separate knobs for damage, cooldown, movement speed, maximum travel distance, and the hitbox's radius or width. Travel distance determines where the Threadborne ends up. Hitbox range determines what the swing reaches during that movement. Test windup and recovery separately to preserve the timing of the input.

## Cascading Rarity Rolls

Generate each of the three run upgrade offers with a cascading roll. Check the highest rarity first. On a miss, roll the next tier, and continue down to the common pool if needed. Once a tier hits, draw one eligible upgrade from that tier. Adding a common upgrade changes which common upgrade appears while preserving the configured chance of a higher tier. [Making an RPG with Loot? Let me save you some time.](https://www.youtube.com/watch?v=HEsdTuOt-Vk&t=124s)

For the first Blue Shore test, filter the pool to upgrades the current loadout can use and exclude upgrades already offered on that screen. A tier with no eligible choices passes the offer to the next tier. Keep enough shared upgrades in the first test pool to fill all three slots. Set the rarity odds when the first batch of effects is ready. The first test should check whether all three offers are usable, whether the choices lead to different ways of fighting, and whether adding a common upgrade leaves the higher-tier roll rates steady.

## Replays and Open Decisions

- **One story decision per Master per journey.** Record Absorb or Spare when the player makes the choice. Rematches can award challenge rewards and let you try a different build. Save the other story outcome for another journey.
- **How much of the Blue set should one journey earn?** Start with two useful gear choices for the first Thread. If players want more, try a one-time Blue challenge after Absorb before paying out another Thread on repeat kills. Repeated boss payouts could make it feel mandatory to clear the same fight several times just to finish a loadout.
- **Where should later journeys pick up?** Start by treating the starting-kit collection as part of the current journey. Decide separately whether a fresh story journey can bring gear or Patterns earned on a previous route.

For the first playtest, use one placeholder boss and enough space after the encounter to try the reward. Let the player pick between a weapon and gloves on the Absorb route or take one Pattern on the Spare route. Return to a mock Chamber, start again, and check whether the player can explain what they kept and why they would choose it. The finding that matters is whether **both rewards make you want to try a different build**.

The draft uses the existing [progression and choices](progression_and_choices.md) and [equipment slots](../gameplay/equipment_slots.md) as its starting point. The new reward rules are for a scoped playtest proposal.
